import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/updates_dao.dart';
import 'package:flutter_app/features/backup/application/backup_service.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';
import 'package:flutter_app/features/updates/application/data_update_remote_source.dart';
import 'package:flutter_app/features/updates/application/update_service.dart';
import 'package:flutter_app/features/updates/domain/update_models.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late UpdateService service;
  late BackupService backupService;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();
    service = UpdateService(UpdatesDao(db));
    backupService = BackupService(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('defaults + check policy + fail/success bookkeeping', () async {
    final defaults = await service.ensureDefaults();
    expect(defaults.enabled, isTrue);
    expect(defaults.url, 'https://elmonqez.online/updates/manifest.json');

    var decision = await service.shouldCheck(
      force: false,
      now: DateTime.utc(2026, 2, 22, 10),
    );
    expect(decision.allowed, isTrue);

    await service.markCheckFail(
      reason: 'network',
      now: DateTime.utc(2026, 2, 22, 10),
    );
    decision = await service.shouldCheck(
      force: false,
      now: DateTime.utc(2026, 2, 22, 10, 5),
    );
    expect(decision.allowed, isFalse);
    expect(decision.reason, 'backoff');

    await service.markCheckSuccess(
      newVersion: '1.0.1',
      now: DateTime.utc(2026, 2, 22, 11),
    );
    decision = await service.shouldCheck(
      force: false,
      now: DateTime.utc(2026, 2, 22, 12),
    );
    expect(decision.allowed, isFalse);
    expect(decision.reason, 'interval_72h');

    decision = await service.shouldCheck(
      force: true,
      now: DateTime.utc(2026, 2, 22, 12),
    );
    expect(decision.allowed, isTrue);
    expect(decision.reason, 'force');
  });

  test('version compare and apply policy', () async {
    expect(service.compareVersions('1.2.0', '1.1.9'), greaterThan(0));
    expect(service.compareVersions('1.0.0', '1.0.0'), 0);
    expect(service.compareVersions('1.0', '1.0.1'), lessThan(0));

    expect(
      service.compareVersions('2026-02-22T10:00:00Z', '2026-02-21T10:00:00Z'),
      greaterThan(0),
    );
    expect(service.compareVersions('zzz', 'aaa'), greaterThan(0));

    expect(
      service.shouldApplyVersion(
        incomingVersion: '2.0.0',
        currentVersion: '1.9.9',
      ),
      isTrue,
    );
    expect(
      service.shouldApplyVersion(
        incomingVersion: '1.0.0',
        currentVersion: '1.0.0',
      ),
      isFalse,
    );
  });

  test('applies remote data update when manifest has newer version', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'plans',
          'columns': [
            'plan_id',
            'strategy_id',
            'preset_id',
            'plan_type',
            'target_id',
            'title',
            'study_days_json',
            'daily_minutes',
            'start_date',
            'duration_days',
            'end_date',
            'weekly_goal_min',
            'target',
            'state',
            'created_at',
            'rebalance_policy',
          ],
          'rows': [
            {
              'plan_id': 'from-remote',
              'strategy_id': 'auto',
              'preset_id': 'auto',
              'plan_type': 'general',
              'target_id': null,
              'title': 'remote',
              'study_days_json': '[0,1,2]',
              'daily_minutes': 40,
              'start_date': '2026-02-22',
              'duration_days': 7,
              'end_date': null,
              'weekly_goal_min': null,
              'target': null,
              'state': 'active',
              'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              'rebalance_policy': 'balanced',
            },
          ],
        },
      ],
    });
    final hash = sha256.convert(utf8.encode(payload)).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.0',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'core',
            'url': '/updates/packages/core.json',
            'sha256': hash,
            'bytes': utf8.encode(payload).length,
            'tables': ['plans'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/core.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isTrue);
    expect(result.version, '1.0.0');
    final plans = await db.raw.query(
      'plans',
      where: 'plan_id = ?',
      whereArgs: ['from-remote'],
    );
    expect(plans, hasLength(1));
    final meta = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['singleton'],
    );
    expect(meta.first['last_data_version'], '1.0.0');
  });

  test('rejects remote package on hash mismatch', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [],
    });
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.1',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'core',
            'url': '/updates/packages/core.json',
            'sha256':
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            'bytes': utf8.encode(payload).length,
            'tables': ['plans'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/core.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
    final meta = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['singleton'],
    );
    expect(meta.first['last_data_error'], isNotNull);
  });

  test('handles malformed manifest payload safely', () async {
    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response('{"data_version":""}', 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
    final meta = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['singleton'],
    );
    expect(meta.first['last_data_error'], isNotNull);
  });

  test('rejects manifest on signature mismatch', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [],
    });
    final hash = sha256.convert(utf8.encode(payload)).toString();
    final signed = _signedManifest(
      dataVersion: '1.0.2',
      publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
      minAppVersion: '1.0.0',
      enabled: true,
      rolloutPercent: 100,
      restoreStrategy: 'merge',
      packages: [
        {
          'name': 'core',
          'url': '/updates/packages/core.json',
          'sha256': hash,
          'bytes': utf8.encode(payload).length,
          'tables': ['plans'],
        },
      ],
    );
    final tampered = Map<String, Object?>.from(signed)
      ..['signature'] =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    final manifest = jsonEncode(tampered);

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/core.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
  });

  test('retries and fails on manifest timeout', () async {
    final client = MockClient((request) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return http.Response('{}', 200);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(
        client: client,
        requestTimeout: const Duration(milliseconds: 5),
        maxRetries: 2,
      ),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
  });

  test('supports gzipped package payload', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'plans',
          'columns': [
            'plan_id',
            'strategy_id',
            'preset_id',
            'plan_type',
            'target_id',
            'title',
            'study_days_json',
            'daily_minutes',
            'start_date',
            'duration_days',
            'end_date',
            'weekly_goal_min',
            'target',
            'state',
            'created_at',
            'rebalance_policy',
          ],
          'rows': [
            {
              'plan_id': 'from-remote-gz',
              'strategy_id': 'auto',
              'preset_id': 'auto',
              'plan_type': 'general',
              'target_id': null,
              'title': 'remote-gz',
              'study_days_json': '[0,1,2]',
              'daily_minutes': 45,
              'start_date': '2026-02-22',
              'duration_days': 7,
              'end_date': null,
              'weekly_goal_min': null,
              'target': null,
              'state': 'active',
              'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              'rebalance_policy': 'balanced',
            },
          ],
        },
      ],
    });
    final payloadBytes = utf8.encode(payload);
    final hash = sha256.convert(payloadBytes).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.3',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'core',
            'url': '/updates/packages/core.json.gz',
            'sha256': hash,
            'bytes': payloadBytes.length,
            'tables': ['plans'],
          },
        ],
      ),
    });
    final gzBytes = gzip.encode(payloadBytes);

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/core.json.gz') {
        return http.Response.bytes(gzBytes, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isTrue);
    expect(result.version, '1.0.3');
    final plans = await db.raw.query(
      'plans',
      where: 'plan_id = ?',
      whereArgs: ['from-remote-gz'],
    );
    expect(plans, hasLength(1));
  });

  test('rejects invalid bank_questions rows before database apply', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'bank_questions',
          'columns': [
            'question_id',
            'skill_key',
            'difficulty_level',
            'image_asset_path',
            'choices_json',
            'correct_index',
            'is_leak',
            'is_high_frequency',
            'added_in_version',
            'exposure_count',
            'avg_time_ms',
            'is_active',
            'updated_at',
          ],
          'rows': [
            {
              'question_id': 'q-invalid',
              'skill_key': 'arith',
              'difficulty_level': 2,
              'image_asset_path': 'assets/bank/questions/q-invalid.png',
              'choices_json': '["1","2","3"]',
              'correct_index': 1,
              'is_leak': 0,
              'is_high_frequency': 0,
              'added_in_version': 'new',
              'exposure_count': 0,
              'avg_time_ms': 0,
              'is_active': 1,
              'updated_at': DateTime.utc(2026, 2, 22, 12).toIso8601String(),
            },
          ],
        },
      ],
    });
    final payloadBytes = utf8.encode(payload);
    final hash = sha256.convert(payloadBytes).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.31',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'bank-questions-only',
            'url': '/updates/packages/bank-questions-only.json',
            'sha256': hash,
            'bytes': payloadBytes.length,
            'tables': ['bank_questions'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/bank-questions-only.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    var applyCalled = false;
    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        applyCalled = true;
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
    expect(applyCalled, isFalse);
    final rows = await db.raw.query(
      'bank_questions',
      where: 'question_id = ?',
      whereArgs: ['q-invalid'],
    );
    expect(rows, isEmpty);
  });

  test(
    'rejects invalid axis_eval_question_links rows before database apply',
    () async {
      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
        'tables': [
          {
            'name': 'axis_eval_question_links',
            'columns': ['question_id', 'engine_id', 'axis_id', 'updated_at'],
            'rows': [
              {
                'question_id': 'q1',
                'engine_id': 'legacy_engine_x',
                'axis_id': 'axis:arith_numbers',
                'updated_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              },
            ],
          },
        ],
      });
      final payloadBytes = utf8.encode(payload);
      final hash = sha256.convert(payloadBytes).toString();
      final manifest = jsonEncode({
        ..._signedManifest(
          dataVersion: '1.0.32',
          publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
          minAppVersion: '1.0.0',
          enabled: true,
          rolloutPercent: 100,
          restoreStrategy: 'merge',
          packages: [
            {
              'name': 'axis-only',
              'url': '/updates/packages/axis-only.json',
              'sha256': hash,
              'bytes': payloadBytes.length,
              'tables': ['axis_eval_question_links'],
            },
          ],
        ),
      });

      final client = MockClient((request) async {
        if (request.url.toString() ==
            'https://elmonqez.online/updates/manifest.json') {
          return http.Response(manifest, 200);
        }
        if (request.url.toString() ==
            'https://elmonqez.online/updates/packages/axis-only.json') {
          return http.Response(payload, 200);
        }
        return http.Response('not-found', 404);
      });
      service = UpdateService(
        UpdatesDao(db),
        remoteSource: DataUpdateRemoteSource(client: client),
        appVersion: '1.0.0',
      );

      var applyCalled = false;
      final result = await service.tryApplyRemoteDataUpdate(
        force: true,
        applyPayload: (json, strategy) {
          applyCalled = true;
          return backupService.importJson(json, strategy: strategy);
        },
        now: DateTime.utc(2026, 2, 22, 12),
      );

      expect(result.applied, isFalse);
      expect(result.reason, 'failed');
      expect(applyCalled, isFalse);
    },
  );

  test('accepts valid bank package and applies payload', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'bank_questions',
          'columns': [
            'question_id',
            'skill_key',
            'difficulty_level',
            'image_asset_path',
            'choices_json',
            'correct_index',
            'is_leak',
            'is_high_frequency',
            'added_in_version',
            'exposure_count',
            'avg_time_ms',
            'is_active',
            'updated_at',
          ],
          'rows': [
            {
              'question_id': 'q-pass',
              'skill_key': 'arith',
              'difficulty_level': 2,
              'image_asset_path': 'assets/bank/questions/q-pass.png',
              'choices_json': '["1","2","3","4"]',
              'correct_index': 3,
              'is_leak': 1,
              'is_high_frequency': 1,
              'added_in_version': 'new',
              'exposure_count': 0,
              'avg_time_ms': 0,
              'is_active': 1,
              'updated_at': DateTime.utc(2026, 2, 22, 12).toIso8601String(),
            },
          ],
        },
        {
          'name': 'axis_eval_question_links',
          'columns': ['question_id', 'engine_id', 'axis_id', 'updated_at'],
          'rows': [
            {
              'question_id': 'q-pass',
              'engine_id': kPrimaryFoundationEngineId,
              'axis_id': 'axis:arith_numbers',
              'updated_at': DateTime.utc(2026, 2, 22).toIso8601String(),
            },
          ],
        },
      ],
    });
    final payloadBytes = utf8.encode(payload);
    final hash = sha256.convert(payloadBytes).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.33',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'bank-core',
            'url': '/updates/packages/bank-core.json',
            'sha256': hash,
            'bytes': payloadBytes.length,
            'tables': ['bank_questions', 'axis_eval_question_links'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/bank-core.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    var applyCalled = false;
    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        applyCalled = true;
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isTrue);
    expect(applyCalled, isTrue);
    final questionRows = await db.raw.query(
      'bank_questions',
      where: 'question_id = ?',
      whereArgs: ['q-pass'],
    );
    expect(questionRows, hasLength(1));
    final axisRows = await db.raw.query(
      'axis_eval_question_links',
      where: 'question_id = ?',
      whereArgs: ['q-pass'],
    );
    expect(axisRows, hasLength(1));
  });

  test('accepts bank_questions package without axis links', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'bank_questions',
          'columns': [
            'question_id',
            'skill_key',
            'difficulty_level',
            'image_asset_path',
            'choices_json',
            'correct_index',
            'is_leak',
            'is_high_frequency',
            'added_in_version',
            'exposure_count',
            'avg_time_ms',
            'is_active',
            'updated_at',
          ],
          'rows': [
            {
              'question_id': 'q-existing-link',
              'skill_key': 'arith',
              'difficulty_level': 1,
              'image_asset_path': 'assets/bank/questions/q-existing-link.png',
              'choices_json': '["1","2","3","4"]',
              'correct_index': 0,
              'is_leak': 0,
              'is_high_frequency': 0,
              'added_in_version': 'new',
              'exposure_count': 0,
              'avg_time_ms': 0,
              'is_active': 1,
              'updated_at': DateTime.utc(2026, 2, 22, 12).toIso8601String(),
            },
          ],
        },
      ],
    });
    final payloadBytes = utf8.encode(payload);
    final hash = sha256.convert(payloadBytes).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.341',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'questions-linked',
            'url': '/updates/packages/questions-linked.json',
            'sha256': hash,
            'bytes': payloadBytes.length,
            'tables': ['bank_questions'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/questions-linked.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isTrue);
    final rows = await db.raw.query(
      'bank_questions',
      where: 'question_id = ?',
      whereArgs: ['q-existing-link'],
    );
    expect(rows, hasLength(1));
  });

  test('records precise reason when bank question row is invalid', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'bank_questions',
          'columns': [
            'question_id',
            'skill_key',
            'difficulty_level',
            'image_asset_path',
            'choices_json',
            'correct_index',
            'is_leak',
            'is_high_frequency',
            'added_in_version',
            'exposure_count',
            'avg_time_ms',
            'is_active',
            'updated_at',
          ],
          'rows': [
            {
              'question_id': 'q-no-axis',
              'skill_key': 'arith',
              'difficulty_level': 2,
              'image_asset_path': 'assets/bank/questions/q-no-axis.jpg',
              'choices_json': '["1","2","3","4"]',
              'correct_index': 0,
              'is_leak': 0,
              'is_high_frequency': 0,
              'added_in_version': 'new',
              'exposure_count': 0,
              'avg_time_ms': 0,
              'is_active': 1,
              'updated_at': DateTime.utc(2026, 2, 22, 12).toIso8601String(),
            },
          ],
        },
      ],
    });
    final payloadBytes = utf8.encode(payload);
    final hash = sha256.convert(payloadBytes).toString();
    final manifest = jsonEncode({
      ..._signedManifest(
        dataVersion: '1.0.342',
        publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
        minAppVersion: '1.0.0',
        enabled: true,
        rolloutPercent: 100,
        restoreStrategy: 'merge',
        packages: [
          {
            'name': 'questions-no-axis',
            'url': '/updates/packages/questions-no-axis.json',
            'sha256': hash,
            'bytes': payloadBytes.length,
            'tables': ['bank_questions'],
          },
        ],
      ),
    });

    final client = MockClient((request) async {
      if (request.url.toString() ==
          'https://elmonqez.online/updates/manifest.json') {
        return http.Response(manifest, 200);
      }
      if (request.url.toString() ==
          'https://elmonqez.online/updates/packages/questions-no-axis.json') {
        return http.Response(payload, 200);
      }
      return http.Response('not-found', 404);
    });
    service = UpdateService(
      UpdatesDao(db),
      remoteSource: DataUpdateRemoteSource(client: client),
      appVersion: '1.0.0',
    );

    final result = await service.tryApplyRemoteDataUpdate(
      force: true,
      applyPayload: (json, strategy) {
        return backupService.importJson(json, strategy: strategy);
      },
      now: DateTime.utc(2026, 2, 22, 12),
    );

    expect(result.applied, isFalse);
    expect(result.reason, 'failed');
    final meta = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['singleton'],
      limit: 1,
    );
    expect(
      meta.first['last_data_error'],
      'bank_questions_row_invalid:q-no-axis',
    );
    final audit = await db.raw.query(
      'update_audit',
      where: 'event = ?',
      whereArgs: ['data_fail'],
      limit: 1,
    );
    expect(audit, hasLength(1));
    expect(audit.first['reason'], 'bank_questions_row_invalid:q-no-axis');
  });

  test(
    'rejects package when declared tables mismatch payload tables',
    () async {
      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
        'tables': [
          {
            'name': 'questions',
            'columns': [
              'question_id',
              'type',
              'skill_tags_json',
              'is_high_frequency',
              'prompt',
              'figure_url',
              'figure_alt',
              'choices_json',
              'correct_index',
              'is_leak',
              'added_in_version',
              'exposure_count',
              'avg_time_ms',
            ],
            'rows': [
              {
                'question_id': 'q-mismatch',
                'type': 'mcq',
                'skill_tags_json': '["arithmetic"]',
                'is_high_frequency': 0,
                'prompt': 'mismatch',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3","4"]',
                'correct_index': 0,
                'is_leak': 0,
                'added_in_version': 'new',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
            ],
          },
        ],
      });
      final payloadBytes = utf8.encode(payload);
      final hash = sha256.convert(payloadBytes).toString();
      final manifest = jsonEncode({
        ..._signedManifest(
          dataVersion: '1.0.34',
          publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
          minAppVersion: '1.0.0',
          enabled: true,
          rolloutPercent: 100,
          restoreStrategy: 'merge',
          packages: [
            {
              'name': 'mismatch',
              'url': '/updates/packages/mismatch.json',
              'sha256': hash,
              'bytes': payloadBytes.length,
              'tables': ['plans'],
            },
          ],
        ),
      });

      final client = MockClient((request) async {
        if (request.url.toString() ==
            'https://elmonqez.online/updates/manifest.json') {
          return http.Response(manifest, 200);
        }
        if (request.url.toString() ==
            'https://elmonqez.online/updates/packages/mismatch.json') {
          return http.Response(payload, 200);
        }
        return http.Response('not-found', 404);
      });
      service = UpdateService(
        UpdatesDao(db),
        remoteSource: DataUpdateRemoteSource(client: client),
        appVersion: '1.0.0',
      );

      var applyCalled = false;
      final result = await service.tryApplyRemoteDataUpdate(
        force: true,
        applyPayload: (json, strategy) {
          applyCalled = true;
          return backupService.importJson(json, strategy: strategy);
        },
        now: DateTime.utc(2026, 2, 22, 12),
      );

      expect(result.applied, isFalse);
      expect(result.reason, 'failed');
      expect(applyCalled, isFalse);
    },
  );

  test(
    'accepts replace package for questions without axis-link requirement',
    () async {
      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
        'tables': [
          {
            'name': 'questions',
            'columns': [
              'question_id',
              'type',
              'skill_tags_json',
              'is_high_frequency',
              'prompt',
              'figure_url',
              'figure_alt',
              'choices_json',
              'correct_index',
              'is_leak',
              'added_in_version',
              'exposure_count',
              'avg_time_ms',
            ],
            'rows': [
              {
                'question_id': 'q-replace-no-axis',
                'type': 'mcq',
                'skill_tags_json': '["arithmetic"]',
                'is_high_frequency': 0,
                'prompt': 'replace no axis',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3","4"]',
                'correct_index': 0,
                'is_leak': 0,
                'added_in_version': 'new',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
            ],
          },
        ],
      });
      final payloadBytes = utf8.encode(payload);
      final hash = sha256.convert(payloadBytes).toString();
      final manifest = jsonEncode({
        ..._signedManifest(
          dataVersion: '1.0.343',
          publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
          minAppVersion: '1.0.0',
          enabled: true,
          rolloutPercent: 100,
          restoreStrategy: 'replace',
          packages: [
            {
              'name': 'replace-questions-no-axis',
              'url': '/updates/packages/replace-questions-no-axis.json',
              'sha256': hash,
              'bytes': payloadBytes.length,
              'tables': ['questions'],
            },
          ],
        ),
      });

      final client = MockClient((request) async {
        if (request.url.toString() ==
            'https://elmonqez.online/updates/manifest.json') {
          return http.Response(manifest, 200);
        }
        if (request.url.toString() ==
            'https://elmonqez.online/updates/packages/replace-questions-no-axis.json') {
          return http.Response(payload, 200);
        }
        return http.Response('not-found', 404);
      });
      service = UpdateService(
        UpdatesDao(db),
        remoteSource: DataUpdateRemoteSource(client: client),
        appVersion: '1.0.0',
      );

      var applyCalled = false;
      final result = await service.tryApplyRemoteDataUpdate(
        force: true,
        applyPayload: (json, strategy) {
          applyCalled = true;
          return backupService.importJson(json, strategy: strategy);
        },
        now: DateTime.utc(2026, 2, 22, 12),
      );

      expect(result.applied, isTrue);
      expect(result.reason, 'applied');
      expect(applyCalled, isTrue);
      final meta = await db.raw.query(
        'updates_meta',
        where: 'id = ?',
        whereArgs: ['singleton'],
        limit: 1,
      );
      expect(meta.first['last_data_error'], isNull);
    },
  );

  test(
    'applies replace strategy from manifest for table-level deletes',
    () async {
      await db.raw.insert('questions', {
        'question_id': 'q-old',
        'type': 'mcq',
        'skill_tags_json': '["legacy"]',
        'is_high_frequency': 0,
        'prompt': 'old',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["1","2","3","4"]',
        'correct_index': 0,
        'is_leak': 0,
        'added_in_version': 'old',
        'exposure_count': 0,
        'avg_time_ms': 0,
      });

      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
        'tables': [
          {
            'name': 'questions',
            'columns': [
              'question_id',
              'type',
              'skill_tags_json',
              'is_high_frequency',
              'prompt',
              'figure_url',
              'figure_alt',
              'choices_json',
              'correct_index',
              'is_leak',
              'added_in_version',
              'exposure_count',
              'avg_time_ms',
            ],
            'rows': [
              {
                'question_id': 'q-new',
                'type': 'mcq',
                'skill_tags_json': '["arithmetic"]',
                'is_high_frequency': 0,
                'prompt': 'new',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3","4"]',
                'correct_index': 1,
                'is_leak': 0,
                'added_in_version': 'new',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
            ],
          },
          {
            'name': 'axis_eval_question_links',
            'columns': ['question_id', 'engine_id', 'axis_id', 'updated_at'],
            'rows': [
              {
                'question_id': 'q-new',
                'engine_id': kPrimaryFoundationEngineId,
                'axis_id': 'axis:arith_numbers',
                'updated_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              },
            ],
          },
        ],
      });
      final payloadBytes = utf8.encode(payload);
      final hash = sha256.convert(payloadBytes).toString();
      final manifest = jsonEncode({
        ..._signedManifest(
          dataVersion: '1.0.4',
          publishedAt: DateTime.utc(2026, 2, 22, 12).toIso8601String(),
          minAppVersion: '1.0.0',
          enabled: true,
          rolloutPercent: 100,
          restoreStrategy: 'replace',
          packages: [
            {
              'name': 'questions-only',
              'url': '/updates/packages/questions-only.json',
              'sha256': hash,
              'bytes': payloadBytes.length,
              'tables': ['questions', 'axis_eval_question_links'],
            },
          ],
        ),
      });

      final client = MockClient((request) async {
        if (request.url.toString() ==
            'https://elmonqez.online/updates/manifest.json') {
          return http.Response(manifest, 200);
        }
        if (request.url.toString() ==
            'https://elmonqez.online/updates/packages/questions-only.json') {
          return http.Response(payload, 200);
        }
        return http.Response('not-found', 404);
      });
      service = UpdateService(
        UpdatesDao(db),
        remoteSource: DataUpdateRemoteSource(client: client),
        appVersion: '1.0.0',
      );

      final result = await service.tryApplyRemoteDataUpdate(
        force: true,
        applyPayload: (json, strategy) {
          return backupService.importJson(json, strategy: strategy);
        },
        now: DateTime.utc(2026, 2, 22, 12),
      );

      expect(result.applied, isTrue);
      final oldRows = await db.raw.query(
        'questions',
        where: 'question_id = ?',
        whereArgs: ['q-old'],
      );
      final newRows = await db.raw.query(
        'questions',
        where: 'question_id = ?',
        whereArgs: ['q-new'],
      );
      expect(oldRows, isEmpty);
      expect(newRows, hasLength(1));
    },
  );
}

Map<String, Object?> _signedManifest({
  required String dataVersion,
  required String publishedAt,
  required String minAppVersion,
  required bool enabled,
  required int rolloutPercent,
  required String restoreStrategy,
  required List<Map<String, Object?>> packages,
}) {
  final parsedPackages = packages
      .map(
        (entry) =>
            DataUpdatePackageRef.fromJson(Map<String, dynamic>.from(entry)),
      )
      .toList(growable: false);
  final manifest = DataUpdateManifest(
    dataVersion: dataVersion,
    publishedAt: publishedAt,
    minAppVersion: minAppVersion,
    enabled: enabled,
    rolloutPercent: rolloutPercent,
    restoreStrategy: restoreStrategy,
    signature: 'placeholder',
    packages: parsedPackages,
  );
  final signature = UpdateService.computeManifestSignature(manifest: manifest);
  return {
    'data_version': dataVersion,
    'published_at': publishedAt,
    'min_app_version': minAppVersion,
    'enabled': enabled,
    'rollout_percent': rolloutPercent,
    'restore_strategy': restoreStrategy,
    'signature': signature,
    'packages': packages,
  };
}
