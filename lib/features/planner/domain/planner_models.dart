class PlanLite {
  PlanLite({
    required this.planId,
    required this.title,
    required this.state,
    required this.planMode,
    required this.planConfigJson,
    required this.startDate,
    required this.endDate,
  });

  final String planId;
  final String title;
  final String state;
  final String planMode;
  final String planConfigJson;
  final String startDate;
  final String? endDate;
}

class BlockLite {
  BlockLite({
    required this.blockId,
    required this.planId,
    required this.date,
    required this.type,
    required this.taskKind,
    required this.status,
    required this.targetQuestions,
    required this.completedQuestions,
    required this.engineId,
    required this.currentQuestionId,
    required this.engineSessionId,
    required this.engineSeed,
    required this.engineStepIndex,
  });

  final String blockId;
  final String planId;
  final String date;
  final String type;
  final String taskKind;
  final String status;
  final int targetQuestions;
  final int completedQuestions;
  final String? engineId;
  final String? currentQuestionId;
  final String? engineSessionId;
  final int? engineSeed;
  final int? engineStepIndex;
}

class PlanProgressLite {
  PlanProgressLite({
    required this.attempts,
    required this.accuracyPct,
    required this.avgTimeSec,
    required this.lastActivity,
  });

  final int attempts;
  final int accuracyPct;
  final int avgTimeSec;
  final String? lastActivity;
}

class PlanWeeklyInsightsLite {
  PlanWeeklyInsightsLite({
    required this.last7AccuracyPct,
    required this.trendDeltaPct,
    required this.compliancePct,
  });

  final int last7AccuracyPct;
  final int trendDeltaPct;
  final int compliancePct;
}

class PlanTrendPointLite {
  PlanTrendPointLite({
    required this.date,
    required this.attempts,
    required this.accuracyPct,
  });

  final String date;
  final int attempts;
  final int accuracyPct;
}

class PlanWeeklyGoalLite {
  PlanWeeklyGoalLite({
    required this.label,
    required this.targetQuestions,
    required this.doneQuestions,
    required this.progressPct,
    required this.source,
  });

  final String label;
  final int targetQuestions;
  final int doneQuestions;
  final int progressPct;
  final String source;
}

class PlanCompletionStatusLite {
  PlanCompletionStatusLite({
    required this.totalBlocks,
    required this.doneBlocks,
    required this.isCompleted,
  });

  final int totalBlocks;
  final int doneBlocks;
  final bool isCompleted;
}

class CompletedPlanLite {
  CompletedPlanLite({
    required this.planId,
    required this.title,
    required this.planMode,
    required this.completedAt,
  });

  final String planId;
  final String title;
  final String planMode;
  final String completedAt;
}

class QayemniFocusPreviewLite {
  QayemniFocusPreviewLite({
    required this.reportId,
    required this.generatedAt,
    required this.weakAxes,
    required this.hardAxes,
    required this.recommendedAxes,
  });

  final String reportId;
  final String generatedAt;
  final List<String> weakAxes;
  final List<String> hardAxes;
  final List<String> recommendedAxes;
}

class QayemniFocusApplyResult {
  QayemniFocusApplyResult({
    required this.applied,
    required this.reason,
    required this.touchedBlocks,
    required this.focusedAxes,
  });

  final bool applied;
  final String reason;
  final int touchedBlocks;
  final List<String> focusedAxes;
}

class QayemniFocusSyncStatusLite {
  QayemniFocusSyncStatusLite({
    required this.hasActivePlan,
    required this.planMode,
    required this.latestReportId,
    required this.latestReportCreatedAt,
    required this.lastAppliedReportId,
    required this.lastAppliedAt,
    required this.hasAppliedBefore,
    required this.hasNewerReportThanApplied,
  });

  final bool hasActivePlan;
  final String? planMode;
  final String? latestReportId;
  final String? latestReportCreatedAt;
  final String? lastAppliedReportId;
  final String? lastAppliedAt;
  final bool hasAppliedBefore;
  final bool hasNewerReportThanApplied;
}
