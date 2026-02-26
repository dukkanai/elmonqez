import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../foundation/domain/foundation_models.dart';
import '../../foundation/domain/foundation_registry.dart';
import '../../planner/domain/planner_models.dart';
import '../../updates/domain/update_models.dart';

class HomeDashboardState {
  HomeDashboardState({
    required this.generatedAt,
    required this.activePlan,
    required this.planProgress,
    required this.weeklyInsights,
    required this.weeklyGoal,
    this.planCompletion,
    this.lastCompletedPlan,
    required this.todayBlocksCount,
    this.todayPrimaryTaskLabel,
    this.todayPrimaryTaskStatus,
    this.todayPrimaryTaskStatusCode,
    this.todayPrimaryTaskBlockId,
    required this.foundationEngineId,
    required this.foundationEngineTitle,
    required this.foundationState,
    required this.updatesMeta,
    required this.updateDecision,
  });

  final DateTime generatedAt;
  final PlanLite? activePlan;
  final PlanProgressLite? planProgress;
  final PlanWeeklyInsightsLite? weeklyInsights;
  final PlanWeeklyGoalLite? weeklyGoal;
  final PlanCompletionStatusLite? planCompletion;
  final CompletedPlanLite? lastCompletedPlan;
  final int todayBlocksCount;
  final String? todayPrimaryTaskLabel;
  final String? todayPrimaryTaskStatus;
  final String? todayPrimaryTaskStatusCode;
  final String? todayPrimaryTaskBlockId;
  final String? foundationEngineId;
  final String? foundationEngineTitle;
  final FoundationEngineStateLite? foundationState;
  final UpdatesMetaLite updatesMeta;
  final UpdateCheckDecision updateDecision;
}

class HomeDashboardController extends AsyncNotifier<HomeDashboardState> {
  @override
  Future<HomeDashboardState> build() async {
    return _load();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<HomeDashboardState> _load() async {
    final db = ref.read(appDatabaseProvider);
    if (!db.isOpen) {
      await db.open();
    }

    final planner = ref.read(plannerServiceProvider);
    final foundation = ref.read(foundationServiceProvider);
    final updates = ref.read(updateServiceProvider);

    final activePlan = await planner.getActivePlan();
    PlanProgressLite? progress;
    PlanWeeklyInsightsLite? insights;
    PlanWeeklyGoalLite? goal;
    PlanCompletionStatusLite? completion;
    CompletedPlanLite? lastCompletedPlan;
    var todayBlocksCount = 0;
    String? todayPrimaryTaskLabel;
    String? todayPrimaryTaskStatus;
    String? todayPrimaryTaskStatusCode;
    String? todayPrimaryTaskBlockId;

    final now = DateTime.now();
    final todayYmd = _toYmd(now);
    if (activePlan != null) {
      final results = await Future.wait<Object?>([
        planner.getPlanProgress(activePlan.planId),
        planner.getWeeklyInsights(
          planId: activePlan.planId,
          todayYmd: todayYmd,
        ),
        planner.getWeeklyGoal(planId: activePlan.planId, todayYmd: todayYmd),
        planner.getTodayWindow(planId: activePlan.planId, today: todayYmd),
        planner.getPlanCompletionStatus(activePlan.planId),
      ]);
      progress = results[0]! as PlanProgressLite;
      insights = results[1]! as PlanWeeklyInsightsLite;
      goal = results[2]! as PlanWeeklyGoalLite;
      final todayBlocks = results[3]! as List<BlockLite>;
      completion = results[4]! as PlanCompletionStatusLite;
      todayBlocksCount = todayBlocks.length;
      final primary = _pickPrimaryTodayBlock(todayBlocks);
      if (primary != null) {
        todayPrimaryTaskStatus = _taskStatusLabel(primary.status);
        todayPrimaryTaskStatusCode = primary.status;
        todayPrimaryTaskBlockId = primary.blockId;
        todayPrimaryTaskLabel = _describeTask(primary);
      }
    } else {
      lastCompletedPlan = await planner.getLatestCompletedPlan();
    }

    FoundationEngineStateLite? foundationState;
    String? foundationEngineId;
    String? foundationEngineTitle;
    final engines = getAllFoundationEngines();
    for (final engine in engines) {
      final state = await foundation.getEngineState(engine.engineId);
      if (state == null) continue;
      if (foundationState == null ||
          state.axesTotal > foundationState.axesTotal ||
          (state.axesTotal == foundationState.axesTotal &&
              state.masteryScore >= foundationState.masteryScore)) {
        foundationState = state;
        foundationEngineId = engine.engineId;
        foundationEngineTitle = engine.titleAr;
      }
    }
    final updatesMeta = await updates.ensureDefaults();
    final updateDecision = await updates.shouldCheck(force: false, now: now);

    return HomeDashboardState(
      generatedAt: now,
      activePlan: activePlan,
      planProgress: progress,
      weeklyInsights: insights,
      weeklyGoal: goal,
      planCompletion: completion,
      lastCompletedPlan: lastCompletedPlan,
      todayBlocksCount: todayBlocksCount,
      todayPrimaryTaskLabel: todayPrimaryTaskLabel,
      todayPrimaryTaskStatus: todayPrimaryTaskStatus,
      todayPrimaryTaskStatusCode: todayPrimaryTaskStatusCode,
      todayPrimaryTaskBlockId: todayPrimaryTaskBlockId,
      foundationEngineId: foundationEngineId,
      foundationEngineTitle: foundationEngineTitle,
      foundationState: foundationState,
      updatesMeta: updatesMeta,
      updateDecision: updateDecision,
    );
  }

  static String _toYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _describeTask(BlockLite block) {
    final kind = block.taskKind;
    if (block.type == 'foundation') {
      final engineId = block.engineId;
      final axisId = block.currentQuestionId;
      if (engineId != null &&
          engineId.isNotEmpty &&
          axisId != null &&
          axisId.isNotEmpty) {
        final axes = getFoundationAxes(engineId);
        for (final axis in axes) {
          if (axis.axisId == axisId) {
            return 'مراجعة محور: ${axis.titleAr}';
          }
        }
      }
      return 'مراجعة محور تأسيسي';
    }
    if (block.type == 'bank') {
      final label = _bankKindLabel(kind);
      return 'تدريب بنكي ($label)';
    }
    return 'مهمة تدريبية';
  }

  static String _taskStatusLabel(String status) {
    switch (status) {
      case 'planned':
        return 'جاهزة';
      case 'in_progress':
        return 'جارية الآن';
      case 'done':
        return 'مكتملة';
      default:
        return 'غير محددة';
    }
  }

  static String _bankKindLabel(String kind) {
    final normalized = kind.trim();
    if (normalized.isEmpty) return 'عام';
    switch (normalized) {
      case 'skills':
        return 'مهارات';
      case 'leaks':
        return 'تسريبات';
      case 'all':
        return 'كامل';
      default:
        return 'عام';
    }
  }

  static BlockLite? _pickPrimaryTodayBlock(List<BlockLite> blocks) {
    if (blocks.isEmpty) return null;
    for (final block in blocks) {
      if (block.status == 'in_progress') return block;
    }
    for (final block in blocks) {
      if (block.status == 'planned') return block;
    }
    return blocks.first;
  }
}

final homeDashboardProvider =
    AsyncNotifierProvider<HomeDashboardController, HomeDashboardState>(
      HomeDashboardController.new,
    );
