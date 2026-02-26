import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/app/app.dart';
import 'package:flutter_app/app/bootstrap/app_providers.dart';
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
import 'package:flutter_app/features/home/application/home_controller.dart';
import 'package:flutter_app/features/home/presentation/home_screen.dart';
import 'package:flutter_app/features/planner/application/planner_service.dart';
import 'package:flutter_app/features/planner/domain/planner_models.dart';
import 'package:flutter_app/features/planner/presentation/planner_tab_screen.dart';
import 'package:flutter_app/features/updates/domain/update_models.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<void> pumpApp(WidgetTester tester, {HomeDashboardState? state}) async {
    final fake =
        state ??
        HomeDashboardState(
          generatedAt: DateTime(2026, 2, 22),
          activePlan: null,
          planProgress: null,
          weeklyInsights: null,
          weeklyGoal: null,
          todayBlocksCount: 0,
          foundationEngineId: null,
          foundationEngineTitle: null,
          foundationState: null,
          updatesMeta: UpdatesMetaLite(
            enabled: true,
            url: '/updates/update.json',
            lastCheckedAt: null,
            currentVersion: null,
            failCount: 0,
            backoffUntil: null,
          ),
          updateDecision: UpdateCheckDecision(allowed: true, reason: 'ok'),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [homeDashboardProvider.overrideWith(() => _FakeHome(fake))],
        child: const ElmonqezApp(),
      ),
    );
    await tester.pump();
  }

  HomeDashboardState fakeHomeWithTask({
    required String statusCode,
    required String statusLabel,
    required String actionLabel,
    PlanCompletionStatusLite? completion,
  }) {
    return HomeDashboardState(
      generatedAt: DateTime(2026, 2, 22),
      activePlan: PlanLite(
        planId: 'p1',
        title: 'خطة اختبار',
        state: 'active',
        planMode: 'axis_learning',
        planConfigJson: '{}',
        startDate: '2026-02-22',
        endDate: '2026-03-01',
      ),
      planProgress: null,
      weeklyInsights: null,
      weeklyGoal: null,
      planCompletion: completion,
      todayBlocksCount: 1,
      todayPrimaryTaskLabel: actionLabel,
      todayPrimaryTaskStatus: statusLabel,
      todayPrimaryTaskStatusCode: statusCode,
      todayPrimaryTaskBlockId: 'blk-1',
      foundationEngineId: null,
      foundationEngineTitle: null,
      foundationState: null,
      updatesMeta: UpdatesMetaLite(
        enabled: true,
        url: '/updates/update.json',
        lastCheckedAt: null,
        currentVersion: null,
        failCount: 0,
        backoffUntil: null,
      ),
      updateDecision: UpdateCheckDecision(allowed: true, reason: 'ok'),
    );
  }

  testWidgets('renders initial Arabic home shell', (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.text('المنقذ'), findsOneWidget);
    expect(find.text('الخطة النشطة'), findsOneWidget);
    expect(find.text('لا توجد خطة نشطة'), findsOneWidget);
    expect(find.text('حالة التحديث: جاهز للفحص'), findsOneWidget);
    expect(find.text('لا توجد بيانات أداء بعد.'), findsOneWidget);
    expect(find.text('لا توجد بيانات تأسيس بعد.'), findsOneWidget);
    expect(find.text('الإتقان: 0%'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'أنشئ خطتي الآن'), findsOneWidget);
    expect(find.text('جلسة تأسيس جديدة'), findsOneWidget);
    expect(find.text('جلسة مراجعة'), findsOneWidget);
    expect(find.text('جلسة تركيز الصعب'), findsOneWidget);
    expect(find.text('جلسة new'), findsNothing);
    expect(find.text('جلسة review'), findsNothing);
    expect(find.text('جلسة hard'), findsNothing);
  });

  testWidgets('renders bottom navigation tabs', (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('الخطة'), findsOneWidget);
    expect(find.text('قيمني'), findsOneWidget);
    expect(find.text('البنك'), findsOneWidget);
    expect(find.text('التأسيس'), findsWidgets);
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('can open qayemni tab shell', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('قيمني'));
    await tester.pumpAndSettle();

    expect(find.text('حالة جلسة قيمني'), findsOneWidget);
  });

  testWidgets('can switch to planner, bank, and foundation tabs', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('الخطة'));
    await tester.pumpAndSettle();
    expect(find.text('الخطة'), findsWidgets);

    await tester.tap(find.text('البنك'));
    await tester.pumpAndSettle();
    expect(find.text('بنك الأسئلة'), findsWidgets);

    await tester.tap(find.text('التأسيس'));
    await tester.pumpAndSettle();
    expect(find.text('التأسيس الكمي'), findsOneWidget);
    expect(find.text('جلسة تأسيس جديدة'), findsOneWidget);
    expect(find.text('جلسة مراجعة'), findsOneWidget);
    expect(find.text('جلسة تركيز الصعب'), findsOneWidget);
    expect(find.text('جلسة جديدة (new)'), findsNothing);
    expect(find.text('جلسة مراجعة (review)'), findsNothing);
    expect(find.text('جلسة صعبة (hard)'), findsNothing);

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('الملف الشخصي'), findsOneWidget);
  });

  testWidgets('home shows actionable daily task button when task is planned', (
    WidgetTester tester,
  ) async {
    final state = fakeHomeWithTask(
      statusCode: 'planned',
      statusLabel: 'جاهزة',
      actionLabel: 'مراجعة محور: ترتيب العمليات',
    );
    await pumpApp(tester, state: state);

    final btnFinder = find.widgetWithText(FilledButton, 'ابدأ مهمة اليوم');
    expect(btnFinder, findsOneWidget);
    final button = tester.widget<FilledButton>(btnFinder);
    expect(button.onPressed, isNotNull);
  });

  testWidgets('home disables daily task button when task is done', (
    WidgetTester tester,
  ) async {
    final state = fakeHomeWithTask(
      statusCode: 'done',
      statusLabel: 'مكتملة',
      actionLabel: 'مراجعة محور: ترتيب العمليات',
    );
    await pumpApp(tester, state: state);

    final btnFinder = find.widgetWithText(FilledButton, 'مهمة اليوم مكتملة');
    expect(btnFinder, findsOneWidget);
    final button = tester.widget<FilledButton>(btnFinder);
    expect(button.onPressed, isNull);
    expect(find.widgetWithText(FilledButton, 'أنشئ خطتي الآن'), findsNothing);
  });

  testWidgets('home shows simple blocked update status when not needed', (
    WidgetTester tester,
  ) async {
    final state = HomeDashboardState(
      generatedAt: DateTime(2026, 2, 22),
      activePlan: null,
      planProgress: null,
      weeklyInsights: null,
      weeklyGoal: null,
      todayBlocksCount: 0,
      foundationEngineId: null,
      foundationEngineTitle: null,
      foundationState: null,
      updatesMeta: UpdatesMetaLite(
        enabled: true,
        url: '/updates/update.json',
        lastCheckedAt: null,
        currentVersion: null,
        failCount: 0,
        backoffUntil: null,
      ),
      updateDecision: UpdateCheckDecision(
        allowed: false,
        reason: 'interval_72h',
      ),
    );
    await pumpApp(tester, state: state);

    expect(find.text('حالة التحديث: لا يلزم الآن'), findsOneWidget);
    expect(find.textContaining('interval_72h'), findsNothing);
  });

  testWidgets('home shows completion state and next-plan CTA', (
    WidgetTester tester,
  ) async {
    final state = fakeHomeWithTask(
      statusCode: 'done',
      statusLabel: 'مكتملة',
      actionLabel: 'مراجعة محور: ترتيب العمليات',
      completion: PlanCompletionStatusLite(
        totalBlocks: 12,
        doneBlocks: 12,
        isCompleted: true,
      ),
    );
    await pumpApp(tester, state: state);

    expect(find.textContaining('حالة الخطة: مكتملة بالكامل'), findsOneWidget);
    expect(find.textContaining('اكتملت خطتك الحالية'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'ابدأ خطة جديدة'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'ابدأ خطة جديدة'));
    await tester.pumpAndSettle();
    expect(find.text('خطة محاور'), findsOneWidget);
  });

  testWidgets('home empty-plan CTA opens planner tab', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'أنشئ خطتي الآن'));
    await tester.pumpAndSettle();

    expect(find.text('خطة محاور'), findsOneWidget);
    expect(find.text('خطة بنكية'), findsOneWidget);
  });

  testWidgets('home empty state shows latest completed plan summary', (
    WidgetTester tester,
  ) async {
    final state = HomeDashboardState(
      generatedAt: DateTime(2026, 2, 22),
      activePlan: null,
      planProgress: null,
      weeklyInsights: null,
      weeklyGoal: null,
      planCompletion: null,
      lastCompletedPlan: CompletedPlanLite(
        planId: 'p-last',
        title: 'خطة تجريبية مكتملة',
        planMode: 'axis_learning',
        completedAt: '2026-02-20T10:00:00.000Z',
      ),
      todayBlocksCount: 0,
      foundationEngineId: null,
      foundationEngineTitle: null,
      foundationState: null,
      updatesMeta: UpdatesMetaLite(
        enabled: true,
        url: '/updates/update.json',
        lastCheckedAt: null,
        currentVersion: null,
        failCount: 0,
        backoffUntil: null,
      ),
      updateDecision: UpdateCheckDecision(allowed: true, reason: 'ok'),
    );
    await pumpApp(tester, state: state);

    expect(find.textContaining('آخر خطة مكتملة:'), findsOneWidget);
    expect(find.textContaining('خطة تجريبية مكتملة'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'ابدأ خطة جديدة'), findsOneWidget);
  });

  testWidgets(
    'acceptance flow: create plan then complete and archive with latest completed shown',
    (WidgetTester tester) async {
      final flowPlanner = _AppFlowPlannerService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            plannerServiceProvider.overrideWith((ref) => flowPlanner),
            qayemniServiceProvider.overrideWith((ref) => _NoopQayemniService()),
            homeDashboardProvider.overrideWith(_FlowHomeController.new),
          ],
          child: const ElmonqezApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا توجد خطة نشطة'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'أنشئ خطتي الآن'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.event_note));
      await tester.pumpAndSettle();
      expect(find.text('خطة محاور'), findsOneWidget);
      expect(find.byType(PlannerTabScreen), findsOneWidget);

      final quickAxisPlanBtn = find.descendant(
        of: find.byType(PlannerTabScreen),
        matching: find.widgetWithText(FilledButton, 'خطة محاور'),
      );
      await tester.ensureVisible(quickAxisPlanBtn);
      final quickAxisWidget = tester.widget<FilledButton>(quickAxisPlanBtn);
      expect(quickAxisWidget.onPressed, isNotNull);
      quickAxisWidget.onPressed!.call();
      await tester.pumpAndSettle();
      expect(flowPlanner._activePlan, isNotNull);

      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('تحديث'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      final startTodayBtn = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.widgetWithText(FilledButton, 'ابدأ مهمة اليوم'),
      );
      expect(startTodayBtn, findsOneWidget);
      await tester.ensureVisible(startTodayBtn);
      await tester.tap(startTodayBtn, warnIfMissed: false);
      await tester.pumpAndSettle();
      final finishTodayBtn = find.widgetWithText(
        FilledButton,
        'إنهاء مهمة اليوم',
      );
      expect(finishTodayBtn, findsOneWidget);
      await tester.ensureVisible(finishTodayBtn);
      await tester.tap(finishTodayBtn, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.textContaining('آخر خطة مكتملة:'), findsOneWidget);
      expect(find.textContaining('خطة محاور سريعة'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'ابدأ خطة جديدة'),
        findsOneWidget,
      );
    },
  );
}

class _FakeHome extends HomeDashboardController {
  _FakeHome(this.value);

  final HomeDashboardState value;

  @override
  Future<HomeDashboardState> build() async => value;
}

class _FlowHomeController extends HomeDashboardController {
  static const _todayYmd = '2026-02-25';

  @override
  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  @override
  Future<HomeDashboardState> build() async {
    final planner = ref.read(plannerServiceProvider);
    final activePlan = await planner.getActivePlan();
    PlanCompletionStatusLite? completion;
    var todayCount = 0;
    String? taskStatusCode;
    String? taskStatusLabel;
    String? taskBlockId;
    String? taskLabel;
    CompletedPlanLite? lastCompleted;

    if (activePlan != null) {
      final todayBlocks = await planner.getTodayWindow(
        planId: activePlan.planId,
        today: _todayYmd,
      );
      completion = await planner.getPlanCompletionStatus(activePlan.planId);
      todayCount = todayBlocks.length;
      final primary = todayBlocks.isEmpty ? null : todayBlocks.first;
      if (primary != null) {
        taskStatusCode = primary.status;
        taskStatusLabel = switch (primary.status) {
          'planned' => 'جاهزة',
          'in_progress' => 'جارية الآن',
          'done' => 'مكتملة',
          _ => 'غير محددة',
        };
        taskBlockId = primary.blockId;
        taskLabel = 'مهمة اليوم';
      }
    } else {
      lastCompleted = await planner.getLatestCompletedPlan();
    }

    return HomeDashboardState(
      generatedAt: DateTime(2026, 2, 25, 10, 0),
      activePlan: activePlan,
      planProgress: null,
      weeklyInsights: null,
      weeklyGoal: null,
      planCompletion: completion,
      lastCompletedPlan: lastCompleted,
      todayBlocksCount: todayCount,
      todayPrimaryTaskLabel: taskLabel,
      todayPrimaryTaskStatus: taskStatusLabel,
      todayPrimaryTaskStatusCode: taskStatusCode,
      todayPrimaryTaskBlockId: taskBlockId,
      foundationEngineId: null,
      foundationEngineTitle: null,
      foundationState: null,
      updatesMeta: UpdatesMetaLite(
        enabled: true,
        url: '/updates/update.json',
        lastCheckedAt: null,
        currentVersion: null,
        failCount: 0,
        backoffUntil: null,
      ),
      updateDecision: UpdateCheckDecision(allowed: true, reason: 'ok'),
    );
  }
}

class _AppFlowPlannerService extends PlannerService {
  _AppFlowPlannerService() : super(_dummyRepo());

  PlanLite? _activePlan;
  BlockLite? _todayPrimary;
  CompletedPlanLite? _latestCompleted;

  static PlannerRepository _dummyRepo() {
    final db = _NoopAppDatabase();
    return PlannerRepository(
      plansDao: PlansDao(db),
      blocksDao: BlocksDao(db),
      attemptsDao: AttemptsDao(db),
    );
  }

  @override
  Future<PlanLite?> getActivePlan() async => _activePlan;

  @override
  Future<String> createPlan({
    required String title,
    required String planMode,
    required int durationWeeks,
    required List<int> studyDays,
    required Map<String, Object?> config,
    DateTime? now,
  }) async {
    _activePlan = PlanLite(
      planId: 'plan-flow',
      title: title,
      state: 'active',
      planMode: planMode,
      planConfigJson: '{}',
      startDate: _FlowHomeController._todayYmd,
      endDate: '2026-03-24',
    );
    _todayPrimary = BlockLite(
      blockId: 'blk-flow-1',
      planId: 'plan-flow',
      date: _FlowHomeController._todayYmd,
      type: planMode == 'axis_learning' ? 'foundation' : 'bank',
      taskKind: planMode == 'axis_learning' ? 'axis' : 'skills',
      status: 'planned',
      targetQuestions: 12,
      completedQuestions: 0,
      engineId: planMode == 'axis_learning'
          ? 'eng:foundation:quant:maaser_core'
          : null,
      currentQuestionId: planMode == 'axis_learning' ? 'axis:sop' : null,
      engineSessionId: null,
      engineSeed: null,
      engineStepIndex: null,
    );
    return 'plan-flow';
  }

  @override
  Future<List<BlockLite>> getTodayWindow({
    required String planId,
    required String today,
  }) async {
    final current = _todayPrimary;
    if (_activePlan == null || current == null) return const <BlockLite>[];
    return <BlockLite>[current];
  }

  @override
  Future<void> startBlock(String blockId) async {
    final current = _todayPrimary;
    if (current == null || current.blockId != blockId) return;
    if (current.status == 'done') return;
    _todayPrimary = BlockLite(
      blockId: current.blockId,
      planId: current.planId,
      date: current.date,
      type: current.type,
      taskKind: current.taskKind,
      status: 'in_progress',
      targetQuestions: current.targetQuestions,
      completedQuestions: current.completedQuestions,
      engineId: current.engineId,
      currentQuestionId: current.currentQuestionId,
      engineSessionId: current.engineSessionId,
      engineSeed: current.engineSeed,
      engineStepIndex: current.engineStepIndex,
    );
  }

  @override
  Future<void> completeBlock(String blockId) async {
    final current = _todayPrimary;
    final active = _activePlan;
    if (current == null || active == null || current.blockId != blockId) return;
    _latestCompleted = CompletedPlanLite(
      planId: active.planId,
      title: active.title,
      planMode: active.planMode,
      completedAt: DateTime(2026, 2, 25, 12, 0).toUtc().toIso8601String(),
    );
    _todayPrimary = null;
    _activePlan = null;
  }

  @override
  Future<PlanCompletionStatusLite> getPlanCompletionStatus(
    String planId,
  ) async {
    final current = _todayPrimary;
    if (_activePlan == null || current == null) {
      return PlanCompletionStatusLite(
        totalBlocks: 0,
        doneBlocks: 0,
        isCompleted: false,
      );
    }
    final done = current.status == 'done' ? 1 : 0;
    return PlanCompletionStatusLite(
      totalBlocks: 1,
      doneBlocks: done,
      isCompleted: done == 1,
    );
  }

  @override
  Future<CompletedPlanLite?> getLatestCompletedPlan() async {
    return _latestCompleted;
  }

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
  Future<QayemniFocusPreviewLite?> getQayemniFocusPreview({
    int limit = 3,
  }) async {
    return null;
  }

  @override
  Future<QayemniFocusSyncStatusLite> getQayemniFocusSyncStatus() async {
    return QayemniFocusSyncStatusLite(
      hasActivePlan: _activePlan != null,
      planMode: _activePlan?.planMode,
      latestReportId: null,
      latestReportCreatedAt: null,
      lastAppliedReportId: null,
      lastAppliedAt: null,
      hasAppliedBefore: false,
      hasNewerReportThanApplied: false,
    );
  }
}

class _NoopQayemniService extends QayemniService {
  _NoopQayemniService()
    : super(
        axisEvalDao: AxisEvalDao(_NoopAppDatabase()),
        questionsDao: QuestionsDao(_NoopAppDatabase()),
        querySupport: MockQuerySupport(_NoopAppDatabase()),
        bankAxisService: BankAxisService(BankDao(_NoopAppDatabase())),
      );

  @override
  Future<Map<String, String>> getAxisDisplayNames() async =>
      const <String, String>{};
}

class _NoopAppDatabase extends AppDatabase {
  _NoopAppDatabase() : super(factory: databaseFactoryFfi, inMemory: true);

  @override
  bool get isOpen => true;

  @override
  Future<void> open() async {}
}
