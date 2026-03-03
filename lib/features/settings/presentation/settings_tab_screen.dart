import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../../../data/contracts/app_tables.dart';
import '../../backup/application/backup_service.dart';

class SettingsTabScreen extends ConsumerStatefulWidget {
  const SettingsTabScreen({super.key});

  @override
  ConsumerState<SettingsTabScreen> createState() => _SettingsTabScreenState();
}

class _SettingsTabScreenState extends ConsumerState<SettingsTabScreen> {
  late final TextEditingController _nameCtrl;
  bool _loading = false;
  String? _error;
  String _backupJson = '';
  String _updateDecision = '-';
  String _updateVersion = '-';
  String _dataVersion = '-';
  String _dataLastCheck = '-';
  String _dataLastError = '-';

  @override
  void initState() {
    super.initState();
    final name = ref.read(profileNameProvider);
    _nameCtrl = TextEditingController(text: name);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final next = _nameCtrl.text.trim();
    if (next.isEmpty) return;
    ref.read(profileNameProvider.notifier).setName(next);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم تحديث الاسم')));
  }

  Future<void> _exportBackup() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(backupServiceProvider);
      final json = await service.exportJson();
      if (!mounted) return;
      setState(() {
        _backupJson = json;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تصدير النسخة الاحتياطية')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _importBackup() async {
    if (_backupJson.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(backupServiceProvider);
      final strategy = await _resolveRestoreStrategy();
      await service.importJson(_backupJson, strategy: strategy);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strategy == BackupRestoreStrategy.replace
                ? 'تم الاستيراد بوضع الاستبدال الكامل (القاعدة كانت فارغة)'
                : 'تم الاستيراد بوضع الدمج الآمن',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<BackupRestoreStrategy> _resolveRestoreStrategy() async {
    final db = ref.read(appDatabaseProvider);
    if (!db.isOpen) {
      await db.open();
    }
    const candidateTables = <String>[
      AppTables.plans,
      AppTables.blocks,
      AppTables.mockSessions,
      AppTables.placementSessions,
      AppTables.foundationAttempts,
      AppTables.updatesMeta,
    ];
    for (final table in candidateTables) {
      final rows = await db.raw.query(table, limit: 1);
      if (rows.isNotEmpty) {
        return BackupRestoreStrategy.merge;
      }
    }
    return BackupRestoreStrategy.replace;
  }

  Future<void> _runUpdateCheck() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(updateServiceProvider);
      final meta = await service.ensureDefaults();
      final decision = await service.shouldCheck(force: false);
      if (!mounted) return;
      setState(() {
        _updateDecision =
            '${decision.reason} (${decision.allowed ? 'allowed' : 'blocked'})';
        _updateVersion = meta.currentVersion ?? '-';
        _dataVersion = meta.lastDataVersion ?? '-';
        _dataLastCheck = meta.lastDataCheckAt ?? '-';
        _dataLastError = meta.lastDataError ?? '-';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم فحص سياسة التحديث')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _runRemoteDataUpdate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updateService = ref.read(updateServiceProvider);
      final backupService = ref.read(backupServiceProvider);
      final result = await updateService.tryApplyRemoteDataUpdate(
        force: true,
        applyPayload: (payload, strategy) {
          return backupService.importJson(payload, strategy: strategy);
        },
      );
      final meta = await updateService.ensureDefaults();
      if (!mounted) return;
      setState(() {
        _dataVersion = meta.lastDataVersion ?? '-';
        _dataLastCheck = meta.lastDataCheckAt ?? '-';
        _dataLastError = meta.lastDataError ?? '-';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.applied
                ? 'تم تطبيق تحديث البيانات: ${result.version}'
                : 'تم فحص تحديث البيانات: ${result.reason}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _markUpdateSuccess() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(updateServiceProvider);
      await service.markCheckSuccess(newVersion: '1.0.1');
      if (!mounted) return;
      setState(() => _updateVersion = '1.0.1');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تعليم التحديث كنجاح (1.0.1)')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final themeMode = ref.watch(appThemeModeProvider);
    final profileName = ref.watch(profileNameProvider);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const AppGradientHero(
          title: 'الإعدادات',
          subtitle: 'إدارة الملف الشخصي والمظهر والنسخ الاحتياطي والتحديثات.',
          assetPath: 'assets/illustrations/home_hero.png',
          height: 165,
        ),
        Transform.translate(
          offset: Offset(0, -tokens.firstCardLift),
          child: AppPageContent(
            padding: EdgeInsets.symmetric(horizontal: tokens.space4),
            child: Column(
              children: <Widget>[
                if (_error != null) ...<Widget>[
                  AppSurfaceCard(
                    backgroundColor: tokens.stateWrongBg,
                    borderColor: tokens.stateWrongFg.withValues(alpha: 0.35),
                    child: Text(
                      _error!,
                      style: TextStyle(color: tokens.stateWrongFg),
                    ),
                  ),
                  SizedBox(height: tokens.space3),
                ],
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'الملف الشخصي',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Text('الاسم الحالي: $profileName'),
                      SizedBox(height: tokens.space2),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'اسم الطالب',
                        ),
                      ),
                      SizedBox(height: tokens.space2),
                      FilledButton(
                        onPressed: _saveProfile,
                        child: const Text('حفظ الاسم'),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'المظهر',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              label: Text('فاتح'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              label: Text('داكن'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              label: Text('تلقائي'),
                              icon: Icon(Icons.brightness_auto_outlined),
                            ),
                          ],
                          selected: <ThemeMode>{themeMode},
                          onSelectionChanged: (selection) {
                            if (selection.isEmpty) return;
                            ref
                                .read(appThemeModeProvider.notifier)
                                .setMode(selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'النسخ الاحتياطي',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilledButton(
                            onPressed: _exportBackup,
                            child: const Text('تصدير JSON'),
                          ),
                          FilledButton.tonal(
                            onPressed: _backupJson.isEmpty
                                ? null
                                : _importBackup,
                            child: const Text('استيراد آخر تصدير'),
                          ),
                        ],
                      ),
                      SizedBox(height: tokens.space2),
                      Text('حجم النسخة الحالية: ${_backupJson.length} بايت'),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'التحديثات',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Text('قرار الفحص: $_updateDecision'),
                      Text('الإصدار الحالي: $_updateVersion'),
                      SizedBox(height: tokens.space2),
                      Text('نسخة بيانات الأسئلة: $_dataVersion'),
                      Text('آخر فحص بيانات: $_dataLastCheck'),
                      Text('آخر خطأ بيانات: $_dataLastError'),
                      SizedBox(height: tokens.space2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton(
                            onPressed: _runUpdateCheck,
                            child: const Text('فحص السياسة'),
                          ),
                          OutlinedButton(
                            onPressed: _markUpdateSuccess,
                            child: const Text('تسجيل نجاح'),
                          ),
                          OutlinedButton(
                            onPressed: _runRemoteDataUpdate,
                            child: const Text('فحص تحديث البيانات الآن'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: tokens.space4),
      ],
    );
  }
}
