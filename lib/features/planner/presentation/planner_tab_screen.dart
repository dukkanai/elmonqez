import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../../foundation/domain/foundation_registry.dart';
import '../domain/planner_models.dart';

class PlannerTabScreen extends ConsumerStatefulWidget {
  const PlannerTabScreen({super.key});

  @override
  ConsumerState<PlannerTabScreen> createState() => _PlannerTabScreenState();
}

class _PlannerTabScreenState extends ConsumerState<PlannerTabScreen> {
  bool _loading = true;
  String? _error;
  PlanLite? _plan;
  CompletedPlanLite? _latestCompletedPlan;
  PlanProgressLite? _progress;
  PlanWeeklyInsightsLite? _insights;
  PlanWeeklyGoalLite? _goal;
  PlanCompletionStatusLite? _completionStatus;
  int _todayBlocks = 0;
  List<BlockLite> _todayBlocksList = const <BlockLite>[];
  BlockLite? _todayPrimaryBlock;
  QayemniFocusPreviewLite? _qayemniFocusPreview;
  QayemniFocusSyncStatusLite? _qayemniFocusSyncStatus;
  Map<String, String> _axisLabelsByKey = const <String, String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      if (!db.isOpen) await db.open();

      final service = ref.read(plannerServiceProvider);
      final qayemniService = ref.read(qayemniServiceProvider);
      final plan = await service.getActivePlan();
      final latestCompletedPlan = await service.getLatestCompletedPlan();
      final axisLabelsByKey = await qayemniService.getAxisDisplayNames();
      final qayemniFocusPreview = await service.getQayemniFocusPreview(
        limit: 3,
      );
      final qayemniFocusSyncStatus = await service.getQayemniFocusSyncStatus();
      PlanProgressLite? progress;
      PlanWeeklyInsightsLite? insights;
      PlanWeeklyGoalLite? goal;
      PlanCompletionStatusLite? completionStatus;
      var todayBlocks = 0;
      var todayBlocksList = const <BlockLite>[];
      if (plan != null) {
        final now = DateTime.now();
        final y = now.year.toString().padLeft(4, '0');
        final m = now.month.toString().padLeft(2, '0');
        final d = now.day.toString().padLeft(2, '0');
        final today = '$y-$m-$d';
        final results = await Future.wait<Object?>([
          service.getPlanProgress(plan.planId),
          service.getWeeklyInsights(planId: plan.planId, todayYmd: today),
          service.getWeeklyGoal(planId: plan.planId, todayYmd: today),
          service.getTodayWindow(planId: plan.planId, today: today),
          service.getPlanCompletionStatus(plan.planId),
        ]);
        progress = results[0] as PlanProgressLite;
        insights = results[1] as PlanWeeklyInsightsLite;
        goal = results[2] as PlanWeeklyGoalLite;
        final todayRows = results[3] as List<BlockLite>;
        completionStatus = results[4] as PlanCompletionStatusLite;
        todayBlocks = todayRows.length;
        todayBlocksList = todayRows;
        _todayPrimaryBlock = _pickPrimaryTodayBlock(todayRows);
      } else {
        _todayPrimaryBlock = null;
        completionStatus = null;
      }

      if (!mounted) return;
      setState(() {
        _plan = plan;
        _latestCompletedPlan = latestCompletedPlan;
        _progress = progress;
        _insights = insights;
        _goal = goal;
        _completionStatus = completionStatus;
        _todayBlocks = todayBlocks;
        _todayBlocksList = todayBlocksList;
        _qayemniFocusPreview = qayemniFocusPreview;
        _qayemniFocusSyncStatus = qayemniFocusSyncStatus;
        _axisLabelsByKey = axisLabelsByKey;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _startOrFinishTodayTask() async {
    final block = _todayPrimaryBlock;
    if (block == null) return;
    setState(() => _loading = true);
    var message = 'تعذر تنفيذ المهمة';
    try {
      final service = ref.read(plannerServiceProvider);
      if (block.status == 'planned') {
        await service.startBlock(block.blockId);
        message = 'تم بدء المهمة';
      } else if (block.status == 'in_progress') {
        await service.completeBlock(block.blockId);
        message = 'تم إنهاء المهمة';
      } else {
        message = 'هذه المهمة مكتملة بالفعل';
      }
    } catch (_) {
      // Keep UI resilient in case persisted data is stale.
    }
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startCreatePlan(String planMode) async {
    final draft = await _showCreatePlanDialog(planMode);
    if (draft == null) return;
    await _createPlanFromDraft(
      draft,
      successMessage: _planCreatedSuccessMessage(draft.planMode),
    );
  }

  Future<void> _startQuickCreatePlan(String planMode) async {
    final draft = _buildQuickPlanDraft(planMode);
    if (draft == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تعذر إنشاء خطة سريعة الآن. استخدم خيار التخصيص لإنشاء الخطة يدويًا.',
          ),
        ),
      );
      return;
    }
    await _createPlanFromDraft(
      draft,
      successMessage: _planCreatedSuccessMessage(draft.planMode),
    );
  }

  String _planCreatedSuccessMessage(String planMode) {
    if (planMode == 'axis_learning') {
      return 'تم إنشاء خطة المحاور بنجاح.';
    }
    if (planMode == 'bank_training') {
      return 'تم إنشاء الخطة البنكية بنجاح.';
    }
    return 'تم إنشاء الخطة بنجاح.';
  }

  Future<void> _createPlanFromDraft(
    _PlanDraft draft, {
    required String successMessage,
  }) async {
    setState(() => _loading = true);
    try {
      final service = ref.read(plannerServiceProvider);
      await service.createPlan(
        title: draft.title,
        planMode: draft.planMode,
        durationWeeks: draft.durationWeeks,
        studyDays: draft.studyDays,
        config: draft.config,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  _PlanDraft? _buildQuickPlanDraft(String planMode) {
    const durationWeeks = 4;
    final studyDays = <int>[0, 1, 2, 3, 4];
    if (planMode == 'axis_learning') {
      final engines = getAllFoundationEngines();
      if (engines.isEmpty) return null;
      final engineId = engines.first.engineId;
      final axes = getFoundationAxes(
        engineId,
      ).map((axis) => axis.axisId).take(3).toList(growable: false);
      if (axes.isEmpty) return null;
      return _PlanDraft(
        title: 'خطة محاور سريعة',
        planMode: 'axis_learning',
        durationWeeks: durationWeeks,
        studyDays: studyDays,
        config: <String, Object?>{
          'duration_weeks': durationWeeks,
          'study_days': studyDays,
          'engine_id': engineId,
          'axis_ids': axes,
        },
      );
    }
    if (planMode == 'bank_training') {
      return _PlanDraft(
        title: 'خطة بنكية سريعة',
        planMode: 'bank_training',
        durationWeeks: durationWeeks,
        studyDays: studyDays,
        config: <String, Object?>{
          'duration_weeks': durationWeeks,
          'study_days': studyDays,
          'bank_source': 'skills',
          'skills_csv': '',
        },
      );
    }
    return null;
  }

  Future<void> _rebalanceWeek() async {
    setState(() => _loading = true);
    var updated = false;
    try {
      final service = ref.read(plannerServiceProvider);
      updated = await service.rebalanceActivePlan();
    } catch (_) {
      // Keep UI resilient.
    }
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated
              ? 'تمت إعادة توازن خطة الأسبوع'
              : 'لا توجد تغييرات لإعادة التوازن',
        ),
      ),
    );
  }

  Future<void> _applyQayemniFocus() async {
    final sync = _qayemniFocusSyncStatus;
    if (sync != null &&
        sync.hasAppliedBefore &&
        sync.hasNewerReportThanApplied) {
      final shouldUpdate = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('يوجد تحديث جديد من قيّمني'),
            content: const Text(
              'ظهرت نتائج أحدث من آخر تحديث للخطة. هل تريد تحديث التركيز الآن؟',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('الإبقاء على الخطة الحالية'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('تحديث التركيز'),
              ),
            ],
          );
        },
      );
      if (!mounted) return;
      if (shouldUpdate != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم الإبقاء على الخطة الحالية.')),
        );
        return;
      }
    }

    setState(() => _loading = true);
    QayemniFocusApplyResult? result;
    try {
      final service = ref.read(plannerServiceProvider);
      result = await service.applyQayemniFocus(maxAxes: 3);
    } catch (_) {
      // Keep UI resilient.
    }
    await _load();
    if (!mounted) return;

    final message = switch (result?.reason) {
      'applied' => 'تم تحويل نتائج قيّمني إلى مهام تركيز للأسبوع الحالي.',
      'no_active_plan' => 'لا توجد خطة نشطة. أنشئ خطة أولًا.',
      'plan_mode_not_axis_learning' =>
        'التركيز من قيّمني يعمل مع خطة المحاور فقط.',
      'no_qayemni_report' => 'لا يوجد تقييم قيّمني حديث. شغّل قيّمني أولًا.',
      'no_upcoming_blocks' =>
        'لا توجد مهام قادمة هذا الأسبوع لتطبيق التركيز عليها.',
      'no_pending_blocks' => 'كل مهام الأسبوع مكتملة بالفعل.',
      _ => 'تعذر تطبيق تركيز قيّمني الآن.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<_PlanDraft?> _showCreatePlanDialog(String planMode) {
    final titleCtrl = TextEditingController(
      text: planMode == 'axis_learning' ? 'خطة محاور' : 'خطة بنكية',
    );
    var durationWeeks = 4;
    final selectedDays = <int>{0, 1, 2, 3, 4};

    final engines = getAllFoundationEngines();
    var selectedEngineId = engines.isNotEmpty ? engines.first.engineId : '';
    var selectedAxes = <String>{};

    var bankSource = 'skills';
    final bankSkillsCtrl = TextEditingController();

    return showDialog<_PlanDraft>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            final axes = selectedEngineId.isEmpty
                ? const <FoundationAxisMeta>[]
                : getFoundationAxes(selectedEngineId);
            if (planMode == 'axis_learning' &&
                selectedAxes.isEmpty &&
                axes.isNotEmpty) {
              selectedAxes = {axes.first.axisId};
            }
            return AlertDialog(
              title: Text(
                planMode == 'axis_learning'
                    ? 'إنشاء خطة محاور'
                    : 'إنشاء خطة بنكية',
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'عنوان الخطة',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('المدة (أسابيع)'),
                    Wrap(
                      spacing: 8,
                      children: [2, 4, 8]
                          .map(
                            (w) => ChoiceChip(
                              label: Text('$w'),
                              selected: durationWeeks == w,
                              onSelected: (_) {
                                setLocalState(() {
                                  durationWeeks = w;
                                });
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 10),
                    Text('أيام الدراسة'),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(7, (day) {
                        return FilterChip(
                          label: Text(_weekdayLabel(day)),
                          selected: selectedDays.contains(day),
                          onSelected: (selected) {
                            setLocalState(() {
                              if (selected) {
                                selectedDays.add(day);
                              } else {
                                selectedDays.remove(day);
                              }
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    if (planMode == 'axis_learning') ...[
                      Text('المحرك'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedEngineId.isEmpty
                            ? null
                            : selectedEngineId,
                        items: engines
                            .map(
                              (e) => DropdownMenuItem<String>(
                                value: e.engineId,
                                child: Text(e.titleAr),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          setLocalState(() {
                            selectedEngineId = value ?? '';
                            selectedAxes = <String>{};
                          });
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('المحاور'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: axes
                            .map((axis) {
                              return FilterChip(
                                label: Text(axis.titleAr),
                                selected: selectedAxes.contains(axis.axisId),
                                onSelected: (selected) {
                                  setLocalState(() {
                                    if (selected) {
                                      selectedAxes.add(axis.axisId);
                                    } else {
                                      selectedAxes.remove(axis.axisId);
                                    }
                                  });
                                },
                              );
                            })
                            .toList(growable: false),
                      ),
                    ],
                    if (planMode == 'bank_training') ...[
                      Text('نطاق التدريب البنكي'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: bankSource,
                        items: const [
                          DropdownMenuItem(
                            value: 'skills',
                            child: Text('مهارات محددة'),
                          ),
                          DropdownMenuItem(
                            value: 'leaks',
                            child: Text('التسريبات'),
                          ),
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('البنك الكامل'),
                          ),
                        ],
                        onChanged: (value) {
                          setLocalState(() {
                            bankSource = value ?? 'skills';
                          });
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: bankSkillsCtrl,
                        decoration: const InputDecoration(
                          labelText: 'مهارات (مفصولة بفاصلة)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    if (selectedDays.isEmpty) return;
                    if (planMode == 'axis_learning' && selectedAxes.isEmpty) {
                      return;
                    }
                    final config = <String, Object?>{
                      'duration_weeks': durationWeeks,
                      'study_days': selectedDays.toList()..sort(),
                    };
                    if (planMode == 'axis_learning') {
                      config['engine_id'] = selectedEngineId;
                      config['axis_ids'] = selectedAxes.toList()..sort();
                    } else {
                      config['bank_source'] = bankSource;
                      config['skills_csv'] = bankSkillsCtrl.text.trim();
                    }
                    Navigator.of(context).pop(
                      _PlanDraft(
                        title: titleCtrl.text.trim(),
                        planMode: planMode,
                        durationWeeks: durationWeeks,
                        studyDays: selectedDays.toList()..sort(),
                        config: config,
                      ),
                    );
                  },
                  child: const Text('إنشاء'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _weekdayLabel(int day) {
    const labels = [
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
    ];
    return labels[day.clamp(0, 6)];
  }

  String _planModeLabel(String mode) {
    switch (mode) {
      case 'axis_learning':
        return 'تعلم المحاور';
      case 'bank_training':
        return 'تدريب بنكي';
      default:
        return mode;
    }
  }

  String _todayActionLabel(BlockLite? block) {
    if (block == null) return 'بدء المهمة';
    if (block.status == 'planned') return 'بدء المهمة';
    if (block.status == 'in_progress') return 'إنهاء المهمة';
    return 'كل مهام اليوم مكتملة';
  }

  BlockLite? _pickPrimaryTodayBlock(List<BlockLite> blocks) {
    if (blocks.isEmpty) return null;
    for (final block in blocks) {
      if (block.status == 'in_progress') return block;
    }
    for (final block in blocks) {
      if (block.status == 'planned') return block;
    }
    return blocks.first;
  }

  String _blockStatusLabel(String status) {
    switch (status) {
      case 'planned':
        return 'جاهزة';
      case 'in_progress':
        return 'جارية الآن';
      case 'done':
        return 'مكتملة';
      default:
        return status;
    }
  }

  String _taskSummary(BlockLite block) {
    if (block.type == 'foundation') {
      final engineId = block.engineId;
      final axisId = block.currentQuestionId;
      if (engineId != null &&
          engineId.isNotEmpty &&
          axisId != null &&
          axisId.isNotEmpty) {
        final axisLabel = _axisLabelFromKey('$engineId::$axisId');
        return 'مراجعة محور: $axisLabel';
      }
      return 'مراجعة محور تأسيسي';
    }
    if (block.type == 'bank') {
      final kind = block.taskKind.trim().isEmpty ? 'عام' : block.taskKind;
      return 'تدريب بنكي ($kind)';
    }
    final kind = block.taskKind.trim().isEmpty ? 'عام' : block.taskKind;
    return '${block.type} ($kind)';
  }

  String _axisLabelFromKey(String key) {
    final label = _axisLabelsByKey[key];
    if (label != null && label.trim().isNotEmpty) return label;
    final parts = key.split('::');
    if (parts.length != 2) return key;
    return '${parts[0]} / ${parts[1]}';
  }

  Widget _axisChips(List<String> axes) {
    if (axes.isEmpty) return const Text('لا توجد محاور.');
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: axes
          .map(
            (axisKey) => Chip(
              label: Text(_axisLabelFromKey(axisKey)),
              visualDensity: VisualDensity.compact,
            ),
          )
          .toList(growable: false),
    );
  }

  String _formatDateTimeLabel(String? iso) {
    final raw = (iso ?? '').trim();
    if (raw.isEmpty) return 'غير متاح';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final local = parsed.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _qayemniSyncLabel() {
    final status = _qayemniFocusSyncStatus;
    if (status == null) return 'حالة التحديث غير متاحة الآن.';
    if (!status.hasActivePlan) {
      return 'أنشئ خطة أولًا ليتم ربطها بنتائج قيّمني.';
    }
    if (status.planMode != 'axis_learning') {
      return 'تحديث التركيز من قيّمني يعمل مع خطة المحاور فقط.';
    }
    final latestAt = status.latestReportCreatedAt;
    if (latestAt == null || latestAt.trim().isEmpty) {
      return 'لا يوجد تقرير قيّمني بعد.';
    }
    final latestLabel = _formatDateTimeLabel(latestAt);
    if (status.hasNewerReportThanApplied) {
      if (status.hasAppliedBefore) {
        return 'آخر تحديث من قيّمني: $latestLabel (يوجد تحديث جديد).';
      }
      return 'آخر تقرير من قيّمني: $latestLabel (لم يُطبّق على الخطة بعد).';
    }
    return 'آخر تحديث من قيّمني: $latestLabel (محدّث).';
  }

  Color _qayemniSyncColor(ElmonqezTokens tokens) {
    final status = _qayemniFocusSyncStatus;
    if (status == null) return tokens.muted;
    if (!status.hasActivePlan || status.planMode != 'axis_learning') {
      return tokens.muted;
    }
    if (status.hasNewerReportThanApplied) return tokens.stateWrongFg;
    if ((status.latestReportId ?? '').isEmpty) return tokens.muted;
    return tokens.stateCorrectFg;
  }

  bool _isPlanCompleted() {
    final completion = _completionStatus;
    return completion != null && completion.isCompleted;
  }

  String _planCompletionSummary() {
    final completion = _completionStatus;
    if (completion == null) return 'غير متاح';
    return '${completion.doneBlocks}/${completion.totalBlocks} مهمة مكتملة';
  }

  String _latestCompletedPlanSummary() {
    final completed = _latestCompletedPlan;
    if (completed == null) return '';
    final when = _formatDateTimeLabel(completed.completedAt);
    return '${completed.title} (${_planModeLabel(completed.planMode)}) - $when';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final attempts = _progress?.attempts ?? 0;
    final accuracy = (_progress?.accuracyPct ?? 0).clamp(0, 100);
    final compliance = (_insights?.compliancePct ?? 0).clamp(0, 100);
    final weeklyGoal = (_goal?.progressPct ?? 0).clamp(0, 100);
    final hasPendingQayemniUpdate =
        _qayemniFocusSyncStatus?.hasNewerReportThanApplied ?? false;
    final canApplyQayemniFocus =
        _plan != null &&
        _plan!.planMode == 'axis_learning' &&
        (_qayemniFocusPreview?.recommendedAxes.isNotEmpty ?? false);
    final isPlanCompleted = _isPlanCompleted();

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const AppGradientHero(
          title: 'الخطة',
          subtitle: 'تنظيم الدراسة الأسبوعية مع تتبّع يومي واضح.',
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
                  child: _plan == null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'لا توجد خطة نشطة الآن.',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (_latestCompletedPlan != null) ...<Widget>[
                              SizedBox(height: tokens.space2),
                              Text(
                                'آخر خطة مكتملة: ${_latestCompletedPlanSummary()}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: tokens.stateCorrectFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                            SizedBox(height: tokens.space2),
                            Text(
                              'للبدء السريع الآن: اختر نوع الخطة وسيتم إنشاؤها بإعدادات جاهزة.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            SizedBox(height: tokens.space3),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                FilledButton(
                                  onPressed: _loading
                                      ? null
                                      : () => _startQuickCreatePlan(
                                          'axis_learning',
                                        ),
                                  child: const Text('خطة محاور'),
                                ),
                                FilledButton.tonal(
                                  onPressed: _loading
                                      ? null
                                      : () => _startQuickCreatePlan(
                                          'bank_training',
                                        ),
                                  child: const Text('خطة بنكية'),
                                ),
                              ],
                            ),
                            SizedBox(height: tokens.space2),
                            Text(
                              'إذا أردت تخصيصًا أدق قبل الإنشاء:',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: tokens.muted),
                            ),
                            SizedBox(height: tokens.space2),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                OutlinedButton(
                                  onPressed: _loading
                                      ? null
                                      : () => _startCreatePlan('axis_learning'),
                                  child: const Text('تخصيص خطة محاور'),
                                ),
                                OutlinedButton(
                                  onPressed: _loading
                                      ? null
                                      : () => _startCreatePlan('bank_training'),
                                  child: const Text('تخصيص خطة بنكية'),
                                ),
                              ],
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'الخطة الحالية: ${_plan!.title}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            SizedBox(height: tokens.space2),
                            Text(
                              'نوع الخطة: ${_planModeLabel(_plan!.planMode)}',
                            ),
                            if (isPlanCompleted) ...<Widget>[
                              Text(
                                'اكتملت الخطة بالكامل: ${_planCompletionSummary()}',
                                style: TextStyle(
                                  color: tokens.stateCorrectFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: tokens.space2),
                              const Text(
                                'أحسنت. يمكنك بدء خطة جديدة الآن حسب مستواك الحالي.',
                              ),
                              SizedBox(height: tokens.space2),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  FilledButton(
                                    onPressed: _loading
                                        ? null
                                        : () => _startQuickCreatePlan(
                                            'axis_learning',
                                          ),
                                    child: const Text('خطة محاور جديدة'),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: _loading
                                        ? null
                                        : () => _startQuickCreatePlan(
                                            'bank_training',
                                          ),
                                    child: const Text('خطة بنكية جديدة'),
                                  ),
                                ],
                              ),
                            ] else ...<Widget>[
                              Text('عدد مهام اليوم: $_todayBlocks'),
                              if (_todayPrimaryBlock != null)
                                Text(
                                  'المهمة الحالية: ${_taskSummary(_todayPrimaryBlock!)}',
                                ),
                              if (_todayPrimaryBlock != null)
                                Text(
                                  'حالة المهمة الحالية: ${_blockStatusLabel(_todayPrimaryBlock!.status)}',
                                ),
                              if (_todayPrimaryBlock != null)
                                Text(
                                  'المطلوب في المهمة الحالية: ${_todayPrimaryBlock!.targetQuestions} سؤال',
                                ),
                            ],
                          ],
                        ),
                ),
                if (_todayBlocksList.isNotEmpty) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'مهام اليوم بشكل واضح',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SizedBox(height: tokens.space2),
                        for (final block in _todayBlocksList)
                          Padding(
                            padding: EdgeInsets.only(bottom: tokens.space2),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  block.status == 'done'
                                      ? Icons.check_circle
                                      : block.status == 'in_progress'
                                      ? Icons.play_circle_fill
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: block.status == 'done'
                                      ? tokens.stateCorrectFg
                                      : block.status == 'in_progress'
                                      ? tokens.primaryStrong
                                      : tokens.muted,
                                ),
                                SizedBox(width: tokens.space2),
                                Expanded(
                                  child: Text(
                                    '${_taskSummary(block)} - ${_blockStatusLabel(block.status)}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'ملخص تقدّمك (بسيط وواضح)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Text('المحاولات: $attempts سؤال محلول حتى الآن.'),
                      SizedBox(height: tokens.space2),
                      Text(
                        'الدقة: $accuracy% (تعني نسبة إجاباتك الصحيحة من كل المحاولات).',
                      ),
                      AppProgressBar(value: accuracy),
                      SizedBox(height: tokens.space2),
                      Text(
                        'التزام الأسبوع: $compliance% (كم أنجزت من مهام هذا الأسبوع).',
                      ),
                      AppProgressBar(value: compliance),
                      SizedBox(height: tokens.space2),
                      Text(
                        'تقدّم هدف الأسبوع: $weeklyGoal% (نسبة ما تم إنجازه من الهدف).',
                      ),
                      AppProgressBar(value: weeklyGoal),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'تركيز مقترح من قيّمني',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Text(
                        _qayemniSyncLabel(),
                        style: TextStyle(
                          color: _qayemniSyncColor(tokens),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: tokens.space2),
                      if (_qayemniFocusPreview == null) ...<Widget>[
                        const Text(
                          'لا يوجد تقرير قيّمني حديث بعد. شغّل تبويب قيّمني أولًا ثم عد هنا.',
                        ),
                      ] else ...<Widget>[
                        const Text(
                          'هذه المحاور ظهرت كأولوية لك حاليًا. اضغط الزر ليتم تحويلها إلى مهام أسبوعية مباشرة.',
                        ),
                        SizedBox(height: tokens.space2),
                        Text(
                          'محاور ضعيفة:',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        SizedBox(height: tokens.space1),
                        _axisChips(
                          _qayemniFocusPreview!.weakAxes.take(3).toList(),
                        ),
                        SizedBox(height: tokens.space2),
                        Text(
                          'محاور صعبة:',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        SizedBox(height: tokens.space1),
                        _axisChips(
                          _qayemniFocusPreview!.hardAxes.take(3).toList(),
                        ),
                      ],
                      SizedBox(height: tokens.space3),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading || !canApplyQayemniFocus
                              ? null
                              : _applyQayemniFocus,
                          child: Text(
                            hasPendingQayemniUpdate
                                ? 'تحديث التركيز من قيّمني'
                                : 'ابدأ مراجعة مركزة من قيّمني',
                          ),
                        ),
                      ),
                      if (_plan != null && _plan!.planMode != 'axis_learning')
                        Padding(
                          padding: EdgeInsets.only(top: tokens.space2),
                          child: const Text(
                            'ملاحظة: هذا الإجراء يعمل مع خطة المحاور فقط.',
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: _loading ? null : _load,
                        child: const Text('تحديث'),
                      ),
                      FilledButton(
                        onPressed:
                            _loading ||
                                _todayPrimaryBlock == null ||
                                _todayPrimaryBlock!.status == 'done'
                            ? null
                            : _startOrFinishTodayTask,
                        child: Text(_todayActionLabel(_todayPrimaryBlock)),
                      ),
                      OutlinedButton(
                        onPressed: _loading || _plan == null
                            ? null
                            : _rebalanceWeek,
                        child: const Text('تحسين توزيع الأسبوع تلقائيًا'),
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

class _PlanDraft {
  _PlanDraft({
    required this.title,
    required this.planMode,
    required this.durationWeeks,
    required this.studyDays,
    required this.config,
  });

  final String title;
  final String planMode;
  final int durationWeeks;
  final List<int> studyDays;
  final Map<String, Object?> config;
}
