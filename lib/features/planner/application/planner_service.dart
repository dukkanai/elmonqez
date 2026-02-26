import 'dart:convert';

import '../../../data/local/dao/axis_eval_dao.dart';
import '../../../data/local/dao/plan_rebalance_dao.dart';
import '../../bank/application/bank_axis_service.dart';
import '../../../data/repositories/planner_repository.dart';
import '../domain/planner_models.dart';

class PlannerService {
  PlannerService(
    this._repo, {
    BankAxisService? bankAxisService,
    PlanRebalanceDao? planRebalanceDao,
    AxisEvalDao? axisEvalDao,
  }) : _bankAxisService = bankAxisService,
       _planRebalanceDao = planRebalanceDao,
       _axisEvalDao = axisEvalDao;

  final PlannerRepository _repo;
  final BankAxisService? _bankAxisService;
  final PlanRebalanceDao? _planRebalanceDao;
  final AxisEvalDao? _axisEvalDao;

  Future<String> createPlan({
    required String title,
    required String planMode,
    required int durationWeeks,
    required List<int> studyDays,
    required Map<String, Object?> config,
    DateTime? now,
  }) async {
    if (durationWeeks <= 0) {
      throw ArgumentError('durationWeeks must be > 0');
    }
    if (studyDays.isEmpty) {
      throw ArgumentError('studyDays must not be empty');
    }
    if (planMode != 'axis_learning' && planMode != 'bank_training') {
      throw ArgumentError('Unsupported plan mode: $planMode');
    }

    final ts = (now ?? DateTime.now()).toUtc();
    final createdAt = ts.toIso8601String();
    final startDate = _toYmd(ts);
    final endDate = _toYmd(ts.add(Duration(days: durationWeeks * 7 - 1)));
    final planId = _uid('plan');

    await _repo.deactivateActivePlans();
    await _repo.upsertPlan({
      'plan_id': planId,
      'strategy_id': planMode == 'axis_learning' ? 'axis_focus' : 'bank_focus',
      'preset_id': 'custom',
      'plan_type': planMode,
      'target_id': null,
      'title': title.trim().isEmpty ? 'خطة جديدة' : title.trim(),
      'study_days_json': jsonEncode(studyDays.toSet().toList()..sort()),
      'daily_minutes': 30,
      'start_date': startDate,
      'duration_days': durationWeeks * 7,
      'end_date': endDate,
      'weekly_goal_min': null,
      'target': null,
      'state': 'active',
      'created_at': createdAt,
      'rebalance_policy': 'adaptive',
      'plan_mode': planMode,
      'plan_config_json': jsonEncode(config),
    });

    final blocks = _buildInitialBlocks(
      planId: planId,
      planMode: planMode,
      durationWeeks: durationWeeks,
      studyDays: studyDays.toSet().toList()..sort(),
      startDate: ts,
      config: config,
      createdAt: createdAt,
    );
    await _repo.replaceBlocksForPlan(planId, blocks);

    return planId;
  }

  Future<PlanLite?> getActivePlan() {
    return _repo.getActivePlan();
  }

  Future<List<BlockLite>> getTodayWindow({
    required String planId,
    required String today,
  }) {
    return _repo.getBlocksForRange(
      planId: planId,
      startDate: today,
      endDate: today,
    );
  }

  Future<void> completeBlock(String blockId) {
    return _completeBlockStrict(blockId);
  }

  Future<void> startBlock(String blockId) async {
    final block = await _repo.getBlockById(blockId);
    if (block == null) {
      throw StateError('Task block not found');
    }
    if (block.status == 'done' || block.status == 'in_progress') return;
    await _repo.patchBlock(blockId, {'status': 'in_progress'});
  }

  Future<void> _completeBlockStrict(String blockId) async {
    final block = await _repo.getBlockById(blockId);
    if (block == null) {
      throw StateError('Task block not found');
    }
    if (block.status == 'done') return;
    final target = block.targetQuestions <= 0 ? 0 : block.targetQuestions;
    final completed = block.completedQuestions >= target
        ? block.completedQuestions
        : target;
    await _repo.patchBlock(blockId, {
      'status': 'done',
      'completed_questions': completed,
    });
    await _archivePlanIfCompleted(block.planId);
  }

  Future<bool> rebalanceActivePlan({DateTime? now}) async {
    final plan = await _repo.getActivePlan();
    if (plan == null) return false;
    final ts = (now ?? DateTime.now()).toUtc();
    final today = _toYmd(ts);
    final week = _nextNDays(today, 7);
    final blocks = await _repo.getBlocksForRange(
      planId: plan.planId,
      startDate: week.first,
      endDate: week.last,
    );
    if (blocks.isEmpty) return false;

    var touched = 0;
    var reason = 'no_changes';
    if (plan.planMode == 'axis_learning' && _bankAxisService != null) {
      final weakAxes = await _bankAxisService.topAxesForPlanning(limit: 5);
      if (weakAxes.isNotEmpty) {
        var i = 0;
        for (final block in blocks) {
          if (block.status == 'done') continue;
          final axis = weakAxes[i % weakAxes.length];
          await _repo.patchBlock(block.blockId, {
            'engine_id': axis.engineId,
            'current_question_id': axis.axisId,
            'engine_policy': 'adaptive_rebalanced',
          });
          i++;
          touched++;
        }
        reason = 'axis_learning_weak_focus';
      } else {
        reason = 'axis_learning_insufficient_data';
      }
    } else if (plan.planMode == 'bank_training') {
      final progress = await getPlanProgress(plan.planId);
      final boost = progress.accuracyPct < 60;
      for (final block in blocks) {
        if (block.status == 'done') continue;
        final current = block.targetQuestions;
        final next = boost ? (current + 3) : (current - 2);
        await _repo.patchBlock(block.blockId, {
          'target_questions': _clamp(next, 5, 30),
          'engine_policy': boost
              ? 'adaptive_bank_boost'
              : 'adaptive_bank_relax',
        });
        touched++;
      }
      reason = boost ? 'bank_training_boost' : 'bank_training_relax';
    }

    if (_planRebalanceDao != null) {
      await _planRebalanceDao.insertEvent({
        'event_id': _uid('reb'),
        'plan_id': plan.planId,
        'timestamp': ts.toIso8601String(),
        'reason': reason,
        'details_json': jsonEncode({
          'touched_blocks': touched,
          'plan_mode': plan.planMode,
          'week_start': week.first,
          'week_end': week.last,
        }),
      });
    }
    return touched > 0;
  }

  Future<BlockLite> assertTaskBlockReady(String blockId) async {
    final block = await _repo.getBlockById(blockId);
    if (block == null) {
      throw StateError('Task block not found');
    }
    if (block.targetQuestions <= 0) {
      throw StateError('Task block target is invalid');
    }
    return block;
  }

  Future<void> incrementBlockCompleted(String blockId, {int delta = 1}) async {
    final block = await assertTaskBlockReady(blockId);
    final safeDelta = delta <= 0 ? 0 : delta;
    final nextCompletedRaw = block.completedQuestions + safeDelta;
    final nextCompleted = _clamp(nextCompletedRaw, 0, block.targetQuestions);
    final done = nextCompleted >= block.targetQuestions;

    await _repo.patchBlock(blockId, {
      'completed_questions': nextCompleted,
      'status': done ? 'done' : block.status,
      'current_question_id': done ? null : block.currentQuestionId,
    });
    if (done) {
      await _archivePlanIfCompleted(block.planId);
    }
  }

  Future<void> setFoundationTaskState({
    required String blockId,
    required String sessionId,
    required int seed,
    required int stepIndex,
  }) {
    return _repo.patchBlock(blockId, {
      'engine_session_id': sessionId,
      'engine_seed': seed,
      'engine_step_index': stepIndex,
    });
  }

  Future<PlanProgressLite> getPlanProgress(String planId) async {
    final rows = await _repo.listAttemptsByPlan(planId);
    final attempts = rows.length;
    if (attempts == 0) {
      return PlanProgressLite(
        attempts: 0,
        accuracyPct: 0,
        avgTimeSec: 0,
        lastActivity: null,
      );
    }

    var correct = 0;
    var sumTimeMs = 0;
    String? lastActivity;
    for (final row in rows) {
      if (_asInt(row['is_correct']) == 1) correct++;
      sumTimeMs += _asInt(row['time_ms']);
      final ts = row['timestamp'] as String?;
      if (ts != null &&
          (lastActivity == null || ts.compareTo(lastActivity) > 0)) {
        lastActivity = ts;
      }
    }

    return PlanProgressLite(
      attempts: attempts,
      accuracyPct: ((correct / attempts) * 100).round(),
      avgTimeSec: (sumTimeMs / attempts / 1000).round(),
      lastActivity: lastActivity,
    );
  }

  Future<PlanWeeklyInsightsLite> getWeeklyInsights({
    required String planId,
    required String todayYmd,
  }) async {
    final last7 = _lastNDays(todayYmd, 7);
    final prev7 = _lastNDays(_addDaysYmd(todayYmd, -7), 7);

    final lastRows = await _repo.listAttemptsByPlanLocalRange(
      planId: planId,
      startDate: last7.first,
      endDate: last7.last,
    );
    final prevRows = await _repo.listAttemptsByPlanLocalRange(
      planId: planId,
      startDate: prev7.first,
      endDate: prev7.last,
    );
    final lastAcc = _accuracyPct(lastRows);
    final prevAcc = _accuracyPct(prevRows);

    final lastBlocks = await _repo.getBlocksForRange(
      planId: planId,
      startDate: last7.first,
      endDate: last7.last,
    );
    var plannedQuestions = 0;
    var doneQuestions = 0;
    for (final b in lastBlocks) {
      plannedQuestions += b.targetQuestions;
      if (b.status == 'done') doneQuestions += b.targetQuestions;
    }
    final compliance = plannedQuestions == 0
        ? 0
        : ((doneQuestions / plannedQuestions) * 100).round();

    return PlanWeeklyInsightsLite(
      last7AccuracyPct: lastAcc,
      trendDeltaPct: lastAcc - prevAcc,
      compliancePct: compliance,
    );
  }

  Future<List<PlanTrendPointLite>> getTrendLast7({
    required String planId,
    required String todayYmd,
  }) async {
    final days = _lastNDays(todayYmd, 7);
    final rows = await _repo.listAttemptsByPlanLocalRange(
      planId: planId,
      startDate: days.first,
      endDate: days.last,
    );

    final byDay = <String, List<Map<String, Object?>>>{};
    for (final d in days) {
      byDay[d] = <Map<String, Object?>>[];
    }
    for (final row in rows) {
      final day = (row['local_ymd'] as String?) ?? '';
      final list = byDay[day];
      if (list != null) {
        list.add(row);
      }
    }

    return days
        .map((day) {
          final bucket = byDay[day] ?? const <Map<String, Object?>>[];
          return PlanTrendPointLite(
            date: day,
            attempts: bucket.length,
            accuracyPct: _accuracyPct(bucket),
          );
        })
        .toList(growable: false);
  }

  Future<PlanWeeklyGoalLite> getWeeklyGoal({
    required String planId,
    required String todayYmd,
    String label = 'هدف الأسبوع',
  }) async {
    final days = _nextNDays(todayYmd, 7);
    final blocks = await _repo.getBlocksForRange(
      planId: planId,
      startDate: days.first,
      endDate: days.last,
    );

    var computedTarget = 0;
    var done = 0;
    for (final b in blocks) {
      computedTarget += b.targetQuestions;
      if (b.status == 'done') done += b.targetQuestions;
    }

    return PlanWeeklyGoalLite(
      label: label,
      targetQuestions: computedTarget,
      doneQuestions: done,
      progressPct: computedTarget == 0
          ? 0
          : ((done / computedTarget) * 100).round(),
      source: 'computed',
    );
  }

  Future<PlanCompletionStatusLite> getPlanCompletionStatus(
    String planId,
  ) async {
    final blocks = await _repo.getBlocksByPlanId(planId);
    final totalBlocks = blocks.length;
    var doneBlocks = 0;
    for (final block in blocks) {
      if (block.status == 'done') doneBlocks++;
    }
    return PlanCompletionStatusLite(
      totalBlocks: totalBlocks,
      doneBlocks: doneBlocks,
      isCompleted: totalBlocks > 0 && doneBlocks >= totalBlocks,
    );
  }

  Future<CompletedPlanLite?> getLatestCompletedPlan() async {
    final dao = _planRebalanceDao;
    if (dao == null) return null;
    final row = await dao.getLatestEventByReason('plan_completed');
    if (row == null) return null;
    final planId = (row['plan_id'] as String?) ?? '';
    if (planId.isEmpty) return null;
    final plan = await _repo.getPlanById(planId);
    if (plan == null) return null;
    final completedAt = (row['timestamp'] as String?) ?? '';
    if (completedAt.isEmpty) return null;
    return CompletedPlanLite(
      planId: plan.planId,
      title: plan.title,
      planMode: plan.planMode,
      completedAt: completedAt,
    );
  }

  Future<QayemniFocusPreviewLite?> getQayemniFocusPreview({
    int limit = 3,
  }) async {
    final axisEvalDao = _axisEvalDao;
    if (axisEvalDao == null) return null;
    final latestReport = await axisEvalDao.getLatestReport();
    if (latestReport == null) return null;

    final reportId = (latestReport['report_id'] as String?) ?? '';
    if (reportId.isEmpty) return null;
    final generatedAt = (latestReport['created_at'] as String?) ?? '';

    final weakAxes = _decodeAxisKeys(
      (latestReport['weak_axes_json'] as String?) ?? '[]',
    );
    final hardAxes = _decodeAxisKeys(
      (latestReport['hard_axes_json'] as String?) ?? '[]',
    );

    final recommendations = await axisEvalDao.listRecommendations(reportId);
    final recommendedAxes = <String>[];
    for (final row in recommendations) {
      final engineId = (row['engine_id'] as String?) ?? '';
      final axisId = (row['axis_id'] as String?) ?? '';
      if (engineId.isEmpty || axisId.isEmpty) continue;
      recommendedAxes.add('$engineId::$axisId');
    }

    final prioritized = _normalizeAxisKeys(<String>[
      ...recommendedAxes,
      ...weakAxes,
      ...hardAxes,
    ]).take(limit <= 0 ? 0 : limit).toList(growable: false);

    return QayemniFocusPreviewLite(
      reportId: reportId,
      generatedAt: generatedAt,
      weakAxes: weakAxes,
      hardAxes: hardAxes,
      recommendedAxes: prioritized,
    );
  }

  Future<QayemniFocusSyncStatusLite> getQayemniFocusSyncStatus() async {
    final plan = await _repo.getActivePlan();
    if (plan == null) {
      return QayemniFocusSyncStatusLite(
        hasActivePlan: false,
        planMode: null,
        latestReportId: null,
        latestReportCreatedAt: null,
        lastAppliedReportId: null,
        lastAppliedAt: null,
        hasAppliedBefore: false,
        hasNewerReportThanApplied: false,
      );
    }

    final axisEvalDao = _axisEvalDao;
    final latestReport = axisEvalDao == null
        ? null
        : await axisEvalDao.getLatestReport();
    final latestReportId = ((latestReport?['report_id'] as String?) ?? '')
        .trim();
    final latestReportCreatedAt =
        ((latestReport?['created_at'] as String?) ?? '').trim();

    final planMode = plan.planMode;
    if (planMode != 'axis_learning') {
      return QayemniFocusSyncStatusLite(
        hasActivePlan: true,
        planMode: planMode,
        latestReportId: latestReportId.isEmpty ? null : latestReportId,
        latestReportCreatedAt: latestReportCreatedAt.isEmpty
            ? null
            : latestReportCreatedAt,
        lastAppliedReportId: null,
        lastAppliedAt: null,
        hasAppliedBefore: false,
        hasNewerReportThanApplied: false,
      );
    }

    final appliedEvent = _planRebalanceDao == null
        ? null
        : await _planRebalanceDao.getLatestEventByPlanReason(
            planId: plan.planId,
            reason: 'qayemni_recommendations_focus',
          );
    final appliedAt = ((appliedEvent?['timestamp'] as String?) ?? '').trim();
    final details = _decodeJsonMap(
      (appliedEvent?['details_json'] as String?) ?? '{}',
    );
    final appliedReportId = ((details['report_id'] as String?) ?? '').trim();
    final appliedReportCreatedAt =
        ((details['report_created_at'] as String?) ?? '').trim();
    final hasAppliedBefore = appliedReportId.isNotEmpty || appliedAt.isNotEmpty;

    final hasNewerReport = _hasNewerQayemniReport(
      latestReportId: latestReportId,
      latestReportCreatedAt: latestReportCreatedAt,
      appliedReportId: appliedReportId,
      appliedReportCreatedAt: appliedReportCreatedAt,
      appliedAt: appliedAt,
    );

    return QayemniFocusSyncStatusLite(
      hasActivePlan: true,
      planMode: planMode,
      latestReportId: latestReportId.isEmpty ? null : latestReportId,
      latestReportCreatedAt: latestReportCreatedAt.isEmpty
          ? null
          : latestReportCreatedAt,
      lastAppliedReportId: appliedReportId.isEmpty ? null : appliedReportId,
      lastAppliedAt: appliedAt.isEmpty ? null : appliedAt,
      hasAppliedBefore: hasAppliedBefore,
      hasNewerReportThanApplied: hasNewerReport,
    );
  }

  Future<QayemniFocusApplyResult> applyQayemniFocus({
    DateTime? now,
    int maxAxes = 3,
  }) async {
    final plan = await _repo.getActivePlan();
    if (plan == null) {
      return QayemniFocusApplyResult(
        applied: false,
        reason: 'no_active_plan',
        touchedBlocks: 0,
        focusedAxes: const <String>[],
      );
    }
    if (plan.planMode != 'axis_learning') {
      return QayemniFocusApplyResult(
        applied: false,
        reason: 'plan_mode_not_axis_learning',
        touchedBlocks: 0,
        focusedAxes: const <String>[],
      );
    }

    final preview = await getQayemniFocusPreview(limit: maxAxes);
    if (preview == null || preview.recommendedAxes.isEmpty) {
      return QayemniFocusApplyResult(
        applied: false,
        reason: 'no_qayemni_report',
        touchedBlocks: 0,
        focusedAxes: const <String>[],
      );
    }

    final ts = (now ?? DateTime.now()).toUtc();
    final today = _toYmd(ts);
    final upcoming = _nextNDays(today, 7);
    final blocks = await _repo.getBlocksForRange(
      planId: plan.planId,
      startDate: upcoming.first,
      endDate: upcoming.last,
    );
    if (blocks.isEmpty) {
      return QayemniFocusApplyResult(
        applied: false,
        reason: 'no_upcoming_blocks',
        touchedBlocks: 0,
        focusedAxes: preview.recommendedAxes,
      );
    }

    var touched = 0;
    var cursor = 0;
    for (final block in blocks) {
      if (block.status == 'done') continue;
      final axisKey =
          preview.recommendedAxes[cursor % preview.recommendedAxes.length];
      final parts = axisKey.split('::');
      if (parts.length != 2) continue;

      await _repo.patchBlock(block.blockId, {
        'engine_id': parts[0],
        'current_question_id': parts[1],
        'engine_policy': 'adaptive_qayemni_focus',
        'task_kind': 'axis_focus',
      });
      touched++;
      cursor++;
    }

    if (touched <= 0) {
      return QayemniFocusApplyResult(
        applied: false,
        reason: 'no_pending_blocks',
        touchedBlocks: 0,
        focusedAxes: preview.recommendedAxes,
      );
    }

    if (_planRebalanceDao != null) {
      await _planRebalanceDao.insertEvent({
        'event_id': _uid('reb'),
        'plan_id': plan.planId,
        'timestamp': ts.toIso8601String(),
        'reason': 'qayemni_recommendations_focus',
        'details_json': jsonEncode({
          'report_id': preview.reportId,
          'report_created_at': preview.generatedAt,
          'focused_axes': preview.recommendedAxes,
          'touched_blocks': touched,
          'window_start': upcoming.first,
          'window_end': upcoming.last,
        }),
      });
    }

    return QayemniFocusApplyResult(
      applied: true,
      reason: 'applied',
      touchedBlocks: touched,
      focusedAxes: preview.recommendedAxes,
    );
  }

  static int _accuracyPct(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return 0;
    var correct = 0;
    for (final row in rows) {
      if (_asInt(row['is_correct']) == 1) correct++;
    }
    return ((correct / rows.length) * 100).round();
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  static List<String> _decodeAxisKeys(String payload) {
    final decoded = jsonDecode(payload) as List<dynamic>;
    return _normalizeAxisKeys(
      decoded.map((e) => e.toString()).where((e) => e.isNotEmpty),
    );
  }

  static List<String> _normalizeAxisKeys(Iterable<String> source) {
    final ordered = <String>[];
    final seen = <String>{};
    for (final key in source) {
      if (seen.add(key)) ordered.add(key);
    }
    return ordered;
  }

  static Map<String, Object?> _decodeJsonMap(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        return decoded.cast<String, Object?>();
      }
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value as Object?),
        );
      }
      return const <String, Object?>{};
    } catch (_) {
      return const <String, Object?>{};
    }
  }

  static bool _hasNewerQayemniReport({
    required String latestReportId,
    required String latestReportCreatedAt,
    required String appliedReportId,
    required String appliedReportCreatedAt,
    required String appliedAt,
  }) {
    if (latestReportId.isEmpty) return false;
    if (appliedReportId.isEmpty && appliedAt.isEmpty) return true;
    if (appliedReportId == latestReportId) return false;

    final baseline = appliedReportCreatedAt.isNotEmpty
        ? appliedReportCreatedAt
        : appliedAt;
    if (latestReportCreatedAt.isNotEmpty && baseline.isNotEmpty) {
      return latestReportCreatedAt.compareTo(baseline) > 0;
    }
    return true;
  }

  static List<String> _lastNDays(String endYmdInclusive, int n) {
    final end = _parseYmd(endYmdInclusive);
    final out = <String>[];
    for (var i = n - 1; i >= 0; i--) {
      out.add(_toYmd(end.subtract(Duration(days: i))));
    }
    return out;
  }

  static List<String> _nextNDays(String startYmdInclusive, int n) {
    final start = _parseYmd(startYmdInclusive);
    final out = <String>[];
    for (var i = 0; i < n; i++) {
      out.add(_toYmd(start.add(Duration(days: i))));
    }
    return out;
  }

  static String _addDaysYmd(String ymd, int deltaDays) {
    return _toYmd(_parseYmd(ymd).add(Duration(days: deltaDays)));
  }

  static DateTime _parseYmd(String ymd) {
    return DateTime.parse(ymd);
  }

  static String _toYmd(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String _uid(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    return '$prefix-$micros';
  }

  Future<void> _archivePlanIfCompleted(String planId) async {
    final plan = await _repo.getPlanById(planId);
    if (plan == null || plan.state != 'active') return;
    final completion = await getPlanCompletionStatus(planId);
    if (!completion.isCompleted) return;

    final ts = DateTime.now().toUtc().toIso8601String();
    await _repo.setPlanState(planId, 'archived');
    if (_planRebalanceDao != null) {
      await _planRebalanceDao.insertEvent({
        'event_id': _uid('reb'),
        'plan_id': planId,
        'timestamp': ts,
        'reason': 'plan_completed',
        'details_json': jsonEncode({
          'title': plan.title,
          'plan_mode': plan.planMode,
          'done_blocks': completion.doneBlocks,
          'total_blocks': completion.totalBlocks,
        }),
      });
    }
  }

  List<Map<String, Object?>> _buildInitialBlocks({
    required String planId,
    required String planMode,
    required int durationWeeks,
    required List<int> studyDays,
    required DateTime startDate,
    required Map<String, Object?> config,
    required String createdAt,
  }) {
    final totalDays = durationWeeks * 7;
    final out = <Map<String, Object?>>[];
    final axisIds =
        (config['axis_ids'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false) ??
        const <String>[];
    final engineId = (config['engine_id'] as String?) ?? '';
    final bankSource = (config['bank_source'] as String?) ?? 'skills';

    var axisCursor = 0;
    for (var i = 0; i < totalDays; i++) {
      final date = startDate.add(Duration(days: i));
      final dayIdx = _weekdayIndex(date);
      if (!studyDays.contains(dayIdx)) continue;

      final dateYmd = _toYmd(date);
      String type;
      String intent;
      String taskKind;
      String? blockEngineId;
      String? currentQuestionId;
      if (planMode == 'axis_learning') {
        type = 'foundation';
        intent = 'mastery';
        taskKind = 'axis';
        blockEngineId = engineId.isEmpty ? null : engineId;
        if (axisIds.isNotEmpty) {
          currentQuestionId = axisIds[axisCursor % axisIds.length];
          axisCursor++;
        }
      } else {
        type = 'bank';
        intent = 'practice';
        taskKind = bankSource;
        blockEngineId = null;
        currentQuestionId = null;
      }

      out.add({
        'block_id': _uid('blk'),
        'plan_id': planId,
        'date': dateYmd,
        'type': type,
        'intent': intent,
        'duration_min': 30,
        'task_kind': taskKind,
        'target_questions': 12,
        'completed_questions': 0,
        'current_question_id': currentQuestionId,
        'task_session_id': null,
        'engine_id': blockEngineId,
        'engine_policy': 'adaptive',
        'engine_session_id': null,
        'engine_seed': null,
        'engine_step_index': null,
        'status': 'planned',
        'generated_by': 'planner_v2',
        'created_at': createdAt,
      });
    }
    return out;
  }

  static int _weekdayIndex(DateTime date) {
    return date.weekday % 7;
  }

  static int _clamp(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}
