import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/logging/app_logger.dart';
import '../../../data/contracts/app_tables.dart';
import '../../../data/local/dao/updates_dao.dart';
import '../../backup/application/backup_service.dart';
import '../domain/update_models.dart';
import 'data_update_remote_source.dart';
import 'data_update_payload_validator.dart';

class UpdateService {
  static const String defaultManifestSignatureKey =
      'elmonqez-updates-signature-key-v1-2026';

  UpdateService(
    this._dao, {
    DataUpdateRemoteSource? remoteSource,
    DataUpdatePayloadValidator payloadValidator =
        const DataUpdatePayloadValidator(),
    String appVersion = '1.0.0',
    String manifestSignatureKey = defaultManifestSignatureKey,
  }) : _remoteSource = remoteSource ?? DataUpdateRemoteSource(),
       _payloadValidator = payloadValidator,
       _appVersion = appVersion,
       _manifestSignatureKey = manifestSignatureKey;

  final UpdatesDao _dao;
  final DataUpdateRemoteSource _remoteSource;
  final DataUpdatePayloadValidator _payloadValidator;
  final String _appVersion;
  final String _manifestSignatureKey;
  int _uidCounter = 0;

  Future<UpdatesMetaLite> ensureDefaults() async {
    final existing = await _dao.getMeta();
    if (existing == null) {
      final row = {
        'id': 'singleton',
        'enabled': 1,
        'url': 'https://elmonqez.online/updates/manifest.json',
        'last_checked_at': null,
        'current_version': null,
        'fail_count': 0,
        'backoff_until': null,
        'last_data_version': null,
        'last_data_check_at': null,
        'last_data_error': null,
      };
      await _dao.upsertMeta(row);
      return _mapMeta(row);
    }

    final patch = <String, Object?>{};
    if ((existing['url'] as String?)?.trim().isEmpty ?? true) {
      patch['url'] = 'https://elmonqez.online/updates/manifest.json';
    }
    if (existing['enabled'] == null) patch['enabled'] = 1;
    if (existing['fail_count'] == null) patch['fail_count'] = 0;
    if (!existing.containsKey('last_data_version')) {
      patch['last_data_version'] = null;
    }
    if (!existing.containsKey('last_data_check_at')) {
      patch['last_data_check_at'] = null;
    }
    if (!existing.containsKey('last_data_error')) {
      patch['last_data_error'] = null;
    }
    if (patch.isNotEmpty) {
      await _dao.updateMeta(patch);
    }
    final merged = {...existing, ...patch};
    return _mapMeta(merged);
  }

  Future<UpdateCheckDecision> shouldCheck({
    required bool force,
    DateTime? now,
  }) async {
    final meta = await ensureDefaults();
    if (!meta.enabled) {
      return UpdateCheckDecision(allowed: false, reason: 'disabled');
    }
    if (meta.url.trim().isEmpty) {
      return UpdateCheckDecision(allowed: false, reason: 'no_url');
    }
    if (force) return UpdateCheckDecision(allowed: true, reason: 'force');

    final current = (now ?? DateTime.now()).toUtc();
    if (meta.backoffUntil != null) {
      final backoff = DateTime.tryParse(meta.backoffUntil!);
      if (backoff != null && current.isBefore(backoff)) {
        return UpdateCheckDecision(allowed: false, reason: 'backoff');
      }
    }

    if (meta.lastCheckedAt != null) {
      final last = DateTime.tryParse(meta.lastCheckedAt!);
      if (last != null) {
        final diff = current.difference(last);
        if (diff.inHours < 72) {
          return UpdateCheckDecision(allowed: false, reason: 'interval_72h');
        }
      }
    }

    return UpdateCheckDecision(allowed: true, reason: 'ok');
  }

  Future<DataUpdateRunResult> tryApplyRemoteDataUpdate({
    required bool force,
    required Future<void> Function(
      String payload,
      BackupRestoreStrategy strategy,
    )
    applyPayload,
    Future<Set<String>> Function(Set<String> questionIds)?
    findExistingAxisLinkedQuestionIds,
    DateTime? now,
  }) async {
    final checkDecision = await shouldCheck(force: force, now: now);
    if (!checkDecision.allowed) {
      return DataUpdateRunResult(applied: false, reason: checkDecision.reason);
    }

    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    try {
      final meta = await ensureDefaults();
      final manifest = await _remoteSource.fetchManifest(meta.url);
      if (!_isManifestSignatureValid(manifest)) {
        throw const FormatException('Manifest signature mismatch');
      }

      if (!manifest.enabled) {
        await _markDataCheckSkipped(ts: ts, reason: 'remote_disabled');
        return DataUpdateRunResult(applied: false, reason: 'remote_disabled');
      }
      if (manifest.rolloutPercent < 100) {
        await _markDataCheckSkipped(ts: ts, reason: 'rollout');
        return DataUpdateRunResult(applied: false, reason: 'rollout');
      }
      if (compareVersions(_appVersion, manifest.minAppVersion) < 0) {
        await _markDataCheckSkipped(ts: ts, reason: 'min_app_version');
        return DataUpdateRunResult(applied: false, reason: 'min_app_version');
      }
      if (!shouldApplyVersion(
        incomingVersion: manifest.dataVersion,
        currentVersion: meta.lastDataVersion,
      )) {
        await _markDataCheckSkipped(ts: ts, reason: 'already_latest');
        return DataUpdateRunResult(applied: false, reason: 'already_latest');
      }

      final packageRef = manifest.packages.first;
      final payload = await _remoteSource.fetchPackagePayload(
        manifestUrl: meta.url,
        packageUrl: packageRef.url,
      );
      final payloadBytes = utf8.encode(payload);
      if (payloadBytes.length != packageRef.bytes) {
        throw const FormatException('Package bytes mismatch');
      }
      final computedHash = sha256.convert(payloadBytes).toString();
      if (computedHash != packageRef.sha256) {
        throw const FormatException('Package hash mismatch');
      }
      if (manifest.restoreStrategy == 'replace' &&
          packageRef.tables.contains(AppTables.questions) &&
          !packageRef.tables.contains(AppTables.bankQuestionAxis)) {
        throw const FormatException('replace_requires_bank_question_axis');
      }
      final allowExistingAxisLinks =
          manifest.restoreStrategy != 'replace' ||
          !packageRef.tables.contains(AppTables.bankQuestionAxis);
      await _payloadValidator.validateOrThrow(
        payload: payload,
        packageRef: packageRef,
        findExistingAxisLinkedQuestionIds: allowExistingAxisLinks
            ? findExistingAxisLinkedQuestionIds
            : null,
      );

      final restoreStrategy = manifest.restoreStrategy == 'replace'
          ? BackupRestoreStrategy.replace
          : BackupRestoreStrategy.merge;
      await applyPayload(payload, restoreStrategy);

      await _dao.updateMeta({
        'last_checked_at': ts,
        'fail_count': 0,
        'backoff_until': null,
        'last_data_version': manifest.dataVersion,
        'last_data_check_at': ts,
        'last_data_error': null,
      });
      await _dao.addAudit({
        'audit_id': _uid('aud'),
        'timestamp': ts,
        'event': 'data_success',
        'url': meta.url,
        'version': manifest.dataVersion,
        'inserted': packageRef.bytes,
        'rejected': 0,
        'reason': null,
      });
      AppLogger.info(
        'updates.data applied version=${manifest.dataVersion} package=${packageRef.name} strategy=${manifest.restoreStrategy}',
      );
      return DataUpdateRunResult(
        applied: true,
        reason: 'applied',
        version: manifest.dataVersion,
      );
    } catch (e, st) {
      final failureReason = _toFailureReason(e);
      await markCheckFail(reason: failureReason, now: now);
      await _dao.updateMeta({
        'last_data_check_at': ts,
        'last_data_error': failureReason,
      });
      await _dao.addAudit({
        'audit_id': _uid('aud'),
        'timestamp': ts,
        'event': 'data_fail',
        'url': null,
        'version': null,
        'inserted': 0,
        'rejected': 0,
        'reason': failureReason,
      });
      AppLogger.error('updates.data failed', e, st);
      return DataUpdateRunResult(applied: false, reason: 'failed');
    }
  }

  Future<void> markCheckSuccess({
    required String newVersion,
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    await _dao.updateMeta({
      'last_checked_at': ts,
      'current_version': newVersion,
      'fail_count': 0,
      'backoff_until': null,
    });
    await _dao.addAudit({
      'audit_id': _uid('aud'),
      'timestamp': ts,
      'event': 'success',
      'url': null,
      'version': newVersion,
      'inserted': 0,
      'rejected': 0,
      'reason': null,
    });
  }

  Future<void> markCheckFail({required String reason, DateTime? now}) async {
    final meta = await ensureDefaults();
    final fail = meta.failCount + 1;
    final backoffMinutes = _computeBackoffMinutes(fail);
    final ts = (now ?? DateTime.now()).toUtc();
    final until = ts.add(Duration(minutes: backoffMinutes)).toIso8601String();

    await _dao.updateMeta({
      'last_checked_at': ts.toIso8601String(),
      'fail_count': fail,
      'backoff_until': until,
    });
    await _dao.addAudit({
      'audit_id': _uid('aud'),
      'timestamp': ts.toIso8601String(),
      'event': 'fail',
      'url': null,
      'version': null,
      'inserted': 0,
      'rejected': 0,
      'reason': reason,
    });
  }

  bool shouldApplyVersion({
    required String incomingVersion,
    required String? currentVersion,
  }) {
    return compareVersions(incomingVersion, currentVersion) > 0;
  }

  int compareVersions(String? incoming, String? current) {
    if ((incoming == null || incoming.isEmpty) &&
        (current == null || current.isEmpty)) {
      return 0;
    }
    if (incoming != null &&
        incoming.isNotEmpty &&
        (current == null || current.isEmpty)) {
      return 1;
    }
    if ((incoming == null || incoming.isEmpty) &&
        current != null &&
        current.isNotEmpty) {
      return -1;
    }

    final a = incoming!;
    final b = current!;
    final aSemver = _isSemverLike(a);
    final bSemver = _isSemverLike(b);

    if (aSemver && bSemver) {
      final aa = a.split('.').map(int.parse).toList(growable: false);
      final bb = b.split('.').map(int.parse).toList(growable: false);
      final n = aa.length > bb.length ? aa.length : bb.length;
      for (var i = 0; i < n; i++) {
        final da = i < aa.length ? aa[i] : 0;
        final db = i < bb.length ? bb[i] : 0;
        if (da > db) return 1;
        if (da < db) return -1;
      }
      return 0;
    }

    if (aSemver && !bSemver) return 1;
    if (!aSemver && bSemver) return -1;

    final ta = DateTime.tryParse(a);
    final tb = DateTime.tryParse(b);
    if (ta != null && tb != null) {
      if (ta.isAfter(tb)) return 1;
      if (ta.isBefore(tb)) return -1;
      return 0;
    }

    return a.compareTo(b);
  }

  Future<void> _markDataCheckSkipped({
    required String ts,
    required String reason,
  }) async {
    await _dao.updateMeta({
      'last_checked_at': ts,
      'last_data_check_at': ts,
      'last_data_error': null,
    });
    await _dao.addAudit({
      'audit_id': _uid('aud'),
      'timestamp': ts,
      'event': 'data_skip',
      'url': null,
      'version': null,
      'inserted': 0,
      'rejected': 0,
      'reason': reason,
    });
  }

  int _computeBackoffMinutes(int failCount) {
    final base = 10;
    final raw = base * (1 << (failCount - 1));
    return raw > (24 * 60) ? 24 * 60 : raw;
  }

  UpdatesMetaLite _mapMeta(Map<String, Object?> row) {
    return UpdatesMetaLite(
      enabled: _asInt(row['enabled']) == 1,
      url:
          (row['url'] as String?) ??
          'https://elmonqez.online/updates/manifest.json',
      lastCheckedAt: row['last_checked_at'] as String?,
      currentVersion: row['current_version'] as String?,
      failCount: _asInt(row['fail_count']),
      backoffUntil: row['backoff_until'] as String?,
      lastDataVersion: row['last_data_version'] as String?,
      lastDataCheckAt: row['last_data_check_at'] as String?,
      lastDataError: row['last_data_error'] as String?,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  String _uid(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final sequence = _uidCounter++;
    return '$prefix-$micros-$sequence';
  }

  bool _isSemverLike(String v) {
    final re = RegExp(r'^\d+(\.\d+)*$');
    return re.hasMatch(v);
  }

  bool _isManifestSignatureValid(DataUpdateManifest manifest) {
    final hmac = Hmac(sha256, utf8.encode(_manifestSignatureKey));
    final payload = manifest.canonicalSigningPayload();
    final digest = hmac.convert(utf8.encode(payload)).toString();
    return digest == manifest.signature;
  }

  static String computeManifestSignature({
    required DataUpdateManifest manifest,
    String key = defaultManifestSignatureKey,
  }) {
    final hmac = Hmac(sha256, utf8.encode(key));
    final payload = manifest.canonicalSigningPayload();
    return hmac.convert(utf8.encode(payload)).toString();
  }

  String _toFailureReason(Object error) {
    if (error is FormatException) {
      final msg = error.message.trim();
      if (msg.isNotEmpty) {
        return msg.trim();
      }
    }
    final text = '$error'.trim();
    if (text.isEmpty) return 'unknown_error';
    return text.length > 240 ? text.substring(0, 240) : text;
  }
}
