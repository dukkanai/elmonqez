class QayemniPlannedItem {
  QayemniPlannedItem({
    required this.questionId,
    required this.engineId,
    required this.axisId,
    required this.roundIndex,
  });

  final String questionId;
  final String engineId;
  final String axisId;
  final int roundIndex;
}

class QayemniSessionLite {
  QayemniSessionLite({
    required this.sessionId,
    required this.status,
    required this.roundIndex,
    required this.currentItemIndex,
    required this.totalItemsPlanned,
    required this.mode,
    required this.plannedItems,
  });

  final String sessionId;
  final String status;
  final int roundIndex;
  final int currentItemIndex;
  final int totalItemsPlanned;
  final String mode;
  final List<QayemniPlannedItem> plannedItems;
}

class QayemniQuestionLite {
  QayemniQuestionLite({
    required this.questionId,
    required this.engineId,
    required this.axisId,
    required this.prompt,
    required this.choices,
    required this.roundIndex,
  });

  final String questionId;
  final String engineId;
  final String axisId;
  final String prompt;
  final List<String> choices;
  final int roundIndex;
}

class QayemniRecordResult {
  QayemniRecordResult({required this.finished, required this.session});

  final bool finished;
  final QayemniSessionLite session;
}

class QayemniReportLite {
  QayemniReportLite({
    required this.reportId,
    required this.sessionId,
    required this.weakAxes,
    required this.hardAxes,
    required this.masteredAxes,
    required this.insufficientAxes,
    required this.summaryJson,
  });

  final String reportId;
  final String sessionId;
  final List<String> weakAxes;
  final List<String> hardAxes;
  final List<String> masteredAxes;
  final List<String> insufficientAxes;
  final String summaryJson;
}
