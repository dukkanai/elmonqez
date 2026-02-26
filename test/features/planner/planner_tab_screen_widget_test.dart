import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/app/bootstrap/app_providers.dart';
import 'package:flutter_app/app/theme/app_theme.dart';
import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/attempts_dao.dart';
import 'package:flutter_app/data/local/dao/axis_eval_dao.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/data/local/dao/blocks_dao.dart';
import 'package:flutter_app/data/local/dao/plans_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/data/local/mock_query_support.dart';
import 'package:flutter_app/data/repositories/planner_repository.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';
import 'package:flutter_app/features/exam/application/qayemni_service.dart';
import 'package:flutter_app/features/planner/application/planner_service.dart';
import 'package:flutter_app/features/planner/domain/planner_models.dart';
import 'package:flutter_app/features/planner/presentation/planner_tab_screen.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('planner tab shows clear empty state when no active plan', (
    WidgetTester tester,
  ) async {
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: null,
        focusPreview: null,
        focusSyncStatus: QayemniFocusSyncStatusLite(
          hasActivePlan: false,
          planMode: null,
          latestReportId: null,
          latestReportCreatedAt: null,
          lastAppliedReportId: null,
          lastAppliedAt: null,
          hasAppliedBefore: false,
          hasNewerReportThanApplied: false,
        ),
        todayBlocks: const <BlockLite>[],
      ),
    );

    expect(find.textContaining('لا توجد خطة نشطة الآن'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'خطة محاور'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'خطة بنكية'), findsOneWidget);
    expect(find.text('تخصيص خطة محاور'), findsOneWidget);
    expect(find.text('تخصيص خطة بنكية'), findsOneWidget);
  });

  testWidgets('planner quick create activates axis plan with ready defaults', (
    WidgetTester tester,
  ) async {
    final quickService = _QuickCreatePlannerService();
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: null,
        focusPreview: null,
        focusSyncStatus: QayemniFocusSyncStatusLite(
          hasActivePlan: false,
          planMode: null,
          latestReportId: null,
          latestReportCreatedAt: null,
          lastAppliedReportId: null,
          lastAppliedAt: null,
          hasAppliedBefore: false,
          hasNewerReportThanApplied: false,
        ),
        todayBlocks: const <BlockLite>[],
      ),
      plannerServiceOverride: quickService,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'خطة محاور'));
    await _pumpUi(tester, frames: 30);

    expect(quickService.lastPlanMode, 'axis_learning');
    expect(quickService.lastPlanTitle, 'خطة محاور سريعة');
    final axisIds =
        quickService.lastConfig?['axis_ids'] as List<dynamic>? ?? <dynamic>[];
    expect(axisIds, isNotEmpty);
    expect(find.text('تم إنشاء خطة المحاور بنجاح.'), findsOneWidget);
    expect(
      find.textContaining('الخطة الحالية: خطة محاور سريعة'),
      findsOneWidget,
    );
  });

  testWidgets('planner shows completion card and new-plan actions', (
    WidgetTester tester,
  ) async {
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: PlanLite(
          planId: 'p1',
          title: 'خطة مكتملة',
          state: 'active',
          planMode: 'axis_learning',
          planConfigJson: '{}',
          startDate: '2026-02-01',
          endDate: '2026-02-28',
        ),
        completionStatus: PlanCompletionStatusLite(
          totalBlocks: 12,
          doneBlocks: 12,
          isCompleted: true,
        ),
        todayBlocks: const <BlockLite>[],
      ),
    );

    expect(find.textContaining('اكتملت الخطة بالكامل'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'خطة محاور جديدة'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilledButton, 'خطة بنكية جديدة'),
      findsOneWidget,
    );
  });

  testWidgets('planner empty state shows latest completed plan summary', (
    WidgetTester tester,
  ) async {
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: null,
        latestCompletedPlan: CompletedPlanLite(
          planId: 'p-old',
          title: 'خطة الشهر الماضي',
          planMode: 'axis_learning',
          completedAt: '2026-02-20T10:00:00.000Z',
        ),
        todayBlocks: const <BlockLite>[],
      ),
    );

    expect(find.textContaining('آخر خطة مكتملة:'), findsOneWidget);
    expect(find.textContaining('خطة الشهر الماضي'), findsOneWidget);
  });

  testWidgets('planner tab shows active task details and today list', (
    WidgetTester tester,
  ) async {
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: PlanLite(
          planId: 'p1',
          title: 'خطة محاور تجريبية',
          state: 'active',
          planMode: 'axis_learning',
          planConfigJson: '{}',
          startDate: '2026-02-25',
          endDate: '2026-03-03',
        ),
        todayBlocks: <BlockLite>[
          _block(
            blockId: 'b1',
            status: 'in_progress',
            currentQuestionId: 'axis:sop',
          ),
          _block(
            blockId: 'b2',
            status: 'planned',
            currentQuestionId: 'axis:big_mul_div',
          ),
        ],
        focusSyncStatus: QayemniFocusSyncStatusLite(
          hasActivePlan: true,
          planMode: 'axis_learning',
          latestReportId: 'rep-1',
          latestReportCreatedAt: '2026-02-25T10:00:00.000Z',
          lastAppliedReportId: 'rep-1',
          lastAppliedAt: '2026-02-25T10:30:00.000Z',
          hasAppliedBefore: true,
          hasNewerReportThanApplied: false,
        ),
      ),
      axisLabelsByKey: const <String, String>{
        'eng:foundation:quant:maaser_core::axis:sop':
            'عمليات أولية - ترتيب العمليات',
      },
    );

    expect(
      find.textContaining('الخطة الحالية: خطة محاور تجريبية'),
      findsOneWidget,
    );
    expect(find.text('مهام اليوم بشكل واضح'), findsOneWidget);
    expect(
      find.textContaining('حالة المهمة الحالية: جارية الآن'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'إنهاء المهمة'), findsOneWidget);
  });

  testWidgets('planner tab shows qayemni focus card with enabled action', (
    WidgetTester tester,
  ) async {
    await _pumpPlannerTab(
      tester,
      scenario: _PlannerScenario(
        plan: PlanLite(
          planId: 'p1',
          title: 'خطة محاور',
          state: 'active',
          planMode: 'axis_learning',
          planConfigJson: '{}',
          startDate: '2026-02-25',
          endDate: '2026-03-03',
        ),
        todayBlocks: <BlockLite>[_block(blockId: 'b1', status: 'planned')],
        focusPreview: QayemniFocusPreviewLite(
          reportId: 'rep-1',
          generatedAt: '2026-02-25T10:00:00.000Z',
          weakAxes: const <String>[
            'eng:foundation:quant:maaser_core::axis:sop',
          ],
          hardAxes: const <String>[
            'eng:foundation:quant:maaser_core::axis:big_mul_div',
          ],
          recommendedAxes: const <String>[
            'eng:foundation:quant:maaser_core::axis:sop',
          ],
        ),
        focusSyncStatus: QayemniFocusSyncStatusLite(
          hasActivePlan: true,
          planMode: 'axis_learning',
          latestReportId: 'rep-2',
          latestReportCreatedAt: '2026-02-26T12:00:00.000Z',
          lastAppliedReportId: 'rep-1',
          lastAppliedAt: '2026-02-25T10:30:00.000Z',
          hasAppliedBefore: true,
          hasNewerReportThanApplied: true,
        ),
      ),
      axisLabelsByKey: const <String, String>{
        'eng:foundation:quant:maaser_core::axis:sop':
            'عمليات أولية - ترتيب العمليات',
        'eng:foundation:quant:maaser_core::axis:big_mul_div':
            'عمليات أولية - الضرب والقسمة الكبيرة',
      },
    );

    expect(find.text('تركيز مقترح من قيّمني'), findsOneWidget);
    expect(find.textContaining('يوجد تحديث جديد'), findsOneWidget);
    expect(find.text('محاور ضعيفة:'), findsOneWidget);
    expect(find.text('محاور صعبة:'), findsOneWidget);

    final focusBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'تحديث التركيز من قيّمني'),
    );
    expect(focusBtn.onPressed, isNotNull);
  });

  testWidgets(
    'planner acceptance flow: keep current plan then apply newer qayemni update',
    (WidgetTester tester) async {
      final flowService = _FlowPlannerService();
      await _pumpPlannerTab(
        tester,
        scenario: _PlannerScenario(
          plan: PlanLite(
            planId: 'p1',
            title: 'خطة محاور',
            state: 'active',
            planMode: 'axis_learning',
            planConfigJson: '{}',
            startDate: '2026-02-25',
            endDate: '2026-03-03',
          ),
          todayBlocks: <BlockLite>[_block(blockId: 'b1', status: 'planned')],
        ),
        axisLabelsByKey: const <String, String>{
          'eng:foundation:quant:maaser_core::axis:sop':
              'عمليات أولية - ترتيب العمليات',
          'eng:foundation:quant:maaser_core::axis:big_mul_div':
              'عمليات أولية - الضرب والقسمة الكبيرة',
        },
        plannerServiceOverride: flowService,
      );

      expect(find.textContaining('يوجد تحديث جديد'), findsOneWidget);
      expect(find.text('تحديث التركيز من قيّمني'), findsOneWidget);

      final updateFocusBtn = find.widgetWithText(
        FilledButton,
        'تحديث التركيز من قيّمني',
      );
      final updateBtnWidget = tester.widget<FilledButton>(updateFocusBtn);
      expect(updateBtnWidget.onPressed, isNotNull);
      updateBtnWidget.onPressed!.call();
      await _pumpUi(tester, frames: 10);
      expect(find.text('يوجد تحديث جديد من قيّمني'), findsOneWidget);
      await tester.tap(find.text('الإبقاء على الخطة الحالية'));
      await _pumpUi(tester, frames: 18);

      expect(find.text('تم الإبقاء على الخطة الحالية.'), findsOneWidget);
      expect(flowService.applyCalls, 0);
      expect(flowService.hasPendingUpdate, isTrue);

      final updateBtnAgain = tester.widget<FilledButton>(updateFocusBtn);
      expect(updateBtnAgain.onPressed, isNotNull);
      updateBtnAgain.onPressed!.call();
      await _pumpUi(tester, frames: 10);
      await tester.tap(find.text('تحديث التركيز'));
      await _pumpUi(tester, frames: 24);
      expect(flowService.applyCalls, 1);
      expect(flowService.hasPendingUpdate, isFalse);
      expect(find.textContaining('(محدّث)'), findsOneWidget);
    },
  );
}

Future<void> _pumpPlannerTab(
  WidgetTester tester, {
  required _PlannerScenario scenario,
  Map<String, String> axisLabelsByKey = const <String, String>{},
  PlannerService? plannerServiceOverride,
  QayemniService? qayemniServiceOverride,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) => _NoopAppDatabase()),
        plannerServiceProvider.overrideWith(
          (ref) => plannerServiceOverride ?? _ScenarioPlannerService(scenario),
        ),
        qayemniServiceProvider.overrideWith(
          (ref) =>
              qayemniServiceOverride ??
              _ScenarioQayemniService(axisLabelsByKey),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: PlannerTabScreen()),
        ),
      ),
    ),
  );
  await _pumpUi(tester, frames: 40);
}

Future<void> _pumpUi(WidgetTester tester, {int frames = 24}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

BlockLite _block({
  required String blockId,
  required String status,
  String? currentQuestionId,
}) {
  return BlockLite(
    blockId: blockId,
    planId: 'p1',
    date: '2026-02-25',
    type: 'foundation',
    taskKind: 'axis',
    status: status,
    targetQuestions: 12,
    completedQuestions: status == 'done' ? 12 : 0,
    engineId: 'eng:foundation:quant:maaser_core',
    currentQuestionId: currentQuestionId,
    engineSessionId: null,
    engineSeed: null,
    engineStepIndex: null,
  );
}

class _PlannerScenario {
  _PlannerScenario({
    required this.plan,
    required this.todayBlocks,
    this.focusPreview,
    this.focusSyncStatus,
    this.completionStatus,
    this.latestCompletedPlan,
    PlanProgressLite? progress,
    PlanWeeklyInsightsLite? insights,
    PlanWeeklyGoalLite? goal,
  }) : progress =
           progress ??
           PlanProgressLite(
             attempts: 12,
             accuracyPct: 75,
             avgTimeSec: 45,
             lastActivity: '2026-02-25T10:00:00.000Z',
           ),
       insights =
           insights ??
           PlanWeeklyInsightsLite(
             last7AccuracyPct: 72,
             trendDeltaPct: 5,
             compliancePct: 60,
           ),
       goal =
           goal ??
           PlanWeeklyGoalLite(
             label: 'هدف الأسبوع',
             targetQuestions: 60,
             doneQuestions: 36,
             progressPct: 60,
             source: 'computed',
           );

  final PlanLite? plan;
  final List<BlockLite> todayBlocks;
  final QayemniFocusPreviewLite? focusPreview;
  final QayemniFocusSyncStatusLite? focusSyncStatus;
  final PlanCompletionStatusLite? completionStatus;
  final CompletedPlanLite? latestCompletedPlan;
  final PlanProgressLite progress;
  final PlanWeeklyInsightsLite insights;
  final PlanWeeklyGoalLite goal;
}

class _ScenarioPlannerService extends PlannerService {
  _ScenarioPlannerService(this._scenario) : super(_dummyRepo());

  final _PlannerScenario _scenario;

  static PlannerRepository _dummyRepo() {
    final db = _NoopAppDatabase();
    return PlannerRepository(
      plansDao: PlansDao(db),
      blocksDao: BlocksDao(db),
      attemptsDao: AttemptsDao(db),
    );
  }

  @override
  Future<PlanLite?> getActivePlan() async => _scenario.plan;

  @override
  Future<PlanProgressLite> getPlanProgress(String planId) async {
    return _scenario.progress;
  }

  @override
  Future<PlanWeeklyInsightsLite> getWeeklyInsights({
    required String planId,
    required String todayYmd,
  }) async {
    return _scenario.insights;
  }

  @override
  Future<PlanWeeklyGoalLite> getWeeklyGoal({
    required String planId,
    required String todayYmd,
    String label = 'هدف الأسبوع',
  }) async {
    return _scenario.goal;
  }

  @override
  Future<List<BlockLite>> getTodayWindow({
    required String planId,
    required String today,
  }) async {
    return _scenario.todayBlocks;
  }

  @override
  Future<QayemniFocusPreviewLite?> getQayemniFocusPreview({
    int limit = 3,
  }) async {
    return _scenario.focusPreview;
  }

  @override
  Future<QayemniFocusSyncStatusLite> getQayemniFocusSyncStatus() async {
    final status = _scenario.focusSyncStatus;
    if (status != null) return status;
    return QayemniFocusSyncStatusLite(
      hasActivePlan: _scenario.plan != null,
      planMode: _scenario.plan?.planMode,
      latestReportId: null,
      latestReportCreatedAt: null,
      lastAppliedReportId: null,
      lastAppliedAt: null,
      hasAppliedBefore: false,
      hasNewerReportThanApplied: false,
    );
  }

  @override
  Future<PlanCompletionStatusLite> getPlanCompletionStatus(
    String planId,
  ) async {
    final status = _scenario.completionStatus;
    if (status != null) return status;
    final total = _scenario.todayBlocks.length;
    var done = 0;
    for (final block in _scenario.todayBlocks) {
      if (block.status == 'done') done++;
    }
    return PlanCompletionStatusLite(
      totalBlocks: total,
      doneBlocks: done,
      isCompleted: total > 0 && done >= total,
    );
  }

  @override
  Future<CompletedPlanLite?> getLatestCompletedPlan() async {
    return _scenario.latestCompletedPlan;
  }
}

class _FlowPlannerService extends PlannerService {
  _FlowPlannerService() : super(_dummyRepo());

  int applyCalls = 0;
  bool hasPendingUpdate = true;

  static PlannerRepository _dummyRepo() {
    final db = _NoopAppDatabase();
    return PlannerRepository(
      plansDao: PlansDao(db),
      blocksDao: BlocksDao(db),
      attemptsDao: AttemptsDao(db),
    );
  }

  @override
  Future<PlanLite?> getActivePlan() async {
    return PlanLite(
      planId: 'p1',
      title: 'خطة محاور',
      state: 'active',
      planMode: 'axis_learning',
      planConfigJson: '{}',
      startDate: '2026-02-25',
      endDate: '2026-03-03',
    );
  }

  @override
  Future<PlanProgressLite> getPlanProgress(String planId) async {
    return PlanProgressLite(
      attempts: 12,
      accuracyPct: 74,
      avgTimeSec: 42,
      lastActivity: '2026-02-26T11:00:00.000Z',
    );
  }

  @override
  Future<PlanWeeklyInsightsLite> getWeeklyInsights({
    required String planId,
    required String todayYmd,
  }) async {
    return PlanWeeklyInsightsLite(
      last7AccuracyPct: 70,
      trendDeltaPct: 6,
      compliancePct: 60,
    );
  }

  @override
  Future<PlanWeeklyGoalLite> getWeeklyGoal({
    required String planId,
    required String todayYmd,
    String label = 'هدف الأسبوع',
  }) async {
    return PlanWeeklyGoalLite(
      label: label,
      targetQuestions: 60,
      doneQuestions: 36,
      progressPct: 60,
      source: 'computed',
    );
  }

  @override
  Future<List<BlockLite>> getTodayWindow({
    required String planId,
    required String today,
  }) async {
    return <BlockLite>[_block(blockId: 'b-flow', status: 'planned')];
  }

  @override
  Future<QayemniFocusPreviewLite?> getQayemniFocusPreview({
    int limit = 3,
  }) async {
    return QayemniFocusPreviewLite(
      reportId: 'rep-new',
      generatedAt: '2026-02-26T12:00:00.000Z',
      weakAxes: const <String>['eng:foundation:quant:maaser_core::axis:sop'],
      hardAxes: const <String>[
        'eng:foundation:quant:maaser_core::axis:big_mul_div',
      ],
      recommendedAxes: const <String>[
        'eng:foundation:quant:maaser_core::axis:sop',
      ],
    );
  }

  @override
  Future<QayemniFocusSyncStatusLite> getQayemniFocusSyncStatus() async {
    return QayemniFocusSyncStatusLite(
      hasActivePlan: true,
      planMode: 'axis_learning',
      latestReportId: 'rep-new',
      latestReportCreatedAt: '2026-02-26T12:00:00.000Z',
      lastAppliedReportId: hasPendingUpdate ? 'rep-old' : 'rep-new',
      lastAppliedAt: hasPendingUpdate
          ? '2026-02-25T10:00:00.000Z'
          : '2026-02-26T12:10:00.000Z',
      hasAppliedBefore: true,
      hasNewerReportThanApplied: hasPendingUpdate,
    );
  }

  @override
  Future<QayemniFocusApplyResult> applyQayemniFocus({
    DateTime? now,
    int maxAxes = 3,
  }) async {
    applyCalls++;
    hasPendingUpdate = false;
    return QayemniFocusApplyResult(
      applied: true,
      reason: 'applied',
      touchedBlocks: 3,
      focusedAxes: const <String>['eng:foundation:quant:maaser_core::axis:sop'],
    );
  }

  @override
  Future<PlanCompletionStatusLite> getPlanCompletionStatus(
    String planId,
  ) async {
    return PlanCompletionStatusLite(
      totalBlocks: 10,
      doneBlocks: 4,
      isCompleted: false,
    );
  }

  @override
  Future<CompletedPlanLite?> getLatestCompletedPlan() async => null;
}

class _QuickCreatePlannerService extends PlannerService {
  _QuickCreatePlannerService() : super(_dummyRepo());

  PlanLite? _plan;
  String? lastPlanMode;
  String? lastPlanTitle;
  Map<String, Object?>? lastConfig;

  static PlannerRepository _dummyRepo() {
    final db = _NoopAppDatabase();
    return PlannerRepository(
      plansDao: PlansDao(db),
      blocksDao: BlocksDao(db),
      attemptsDao: AttemptsDao(db),
    );
  }

  @override
  Future<String> createPlan({
    required String title,
    required String planMode,
    required int durationWeeks,
    required List<int> studyDays,
    required Map<String, Object?> config,
    DateTime? now,
  }) async {
    lastPlanMode = planMode;
    lastPlanTitle = title;
    lastConfig = config;
    final startDate = '2026-02-25';
    final endDate = '2026-03-24';
    _plan = PlanLite(
      planId: 'plan-quick',
      title: title,
      state: 'active',
      planMode: planMode,
      planConfigJson: '{}',
      startDate: startDate,
      endDate: endDate,
    );
    return 'plan-quick';
  }

  @override
  Future<PlanLite?> getActivePlan() async => _plan;

  @override
  Future<PlanProgressLite> getPlanProgress(String planId) async {
    return PlanProgressLite(
      attempts: 0,
      accuracyPct: 0,
      avgTimeSec: 0,
      lastActivity: null,
    );
  }

  @override
  Future<PlanWeeklyInsightsLite> getWeeklyInsights({
    required String planId,
    required String todayYmd,
  }) async {
    return PlanWeeklyInsightsLite(
      last7AccuracyPct: 0,
      trendDeltaPct: 0,
      compliancePct: 0,
    );
  }

  @override
  Future<PlanWeeklyGoalLite> getWeeklyGoal({
    required String planId,
    required String todayYmd,
    String label = 'هدف الأسبوع',
  }) async {
    return PlanWeeklyGoalLite(
      label: label,
      targetQuestions: 0,
      doneQuestions: 0,
      progressPct: 0,
      source: 'computed',
    );
  }

  @override
  Future<List<BlockLite>> getTodayWindow({
    required String planId,
    required String today,
  }) async {
    return const <BlockLite>[];
  }

  @override
  Future<QayemniFocusPreviewLite?> getQayemniFocusPreview({
    int limit = 3,
  }) async {
    return null;
  }

  @override
  Future<QayemniFocusSyncStatusLite> getQayemniFocusSyncStatus() async {
    return QayemniFocusSyncStatusLite(
      hasActivePlan: _plan != null,
      planMode: _plan?.planMode,
      latestReportId: null,
      latestReportCreatedAt: null,
      lastAppliedReportId: null,
      lastAppliedAt: null,
      hasAppliedBefore: false,
      hasNewerReportThanApplied: false,
    );
  }

  @override
  Future<PlanCompletionStatusLite> getPlanCompletionStatus(
    String planId,
  ) async {
    return PlanCompletionStatusLite(
      totalBlocks: _plan == null ? 0 : 10,
      doneBlocks: 0,
      isCompleted: false,
    );
  }

  @override
  Future<CompletedPlanLite?> getLatestCompletedPlan() async => null;
}

class _ScenarioQayemniService extends QayemniService {
  _ScenarioQayemniService(this._axisLabelsByKey)
    : super(
        axisEvalDao: AxisEvalDao(_NoopAppDatabase()),
        questionsDao: QuestionsDao(_NoopAppDatabase()),
        querySupport: MockQuerySupport(_NoopAppDatabase()),
        bankAxisService: BankAxisService(BankDao(_NoopAppDatabase())),
      );

  final Map<String, String> _axisLabelsByKey;

  @override
  Future<Map<String, String>> getAxisDisplayNames() async => _axisLabelsByKey;
}

class _NoopAppDatabase extends AppDatabase {
  _NoopAppDatabase() : super(factory: databaseFactoryFfi, inMemory: true);

  @override
  bool get isOpen => true;

  @override
  Future<void> open() async {}
}
