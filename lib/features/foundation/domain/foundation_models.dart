class FoundationSessionLite {
  FoundationSessionLite({
    required this.sessionId,
    required this.engineId,
    required this.axisId,
    required this.stepIndex,
    required this.status,
  });

  final String sessionId;
  final String engineId;
  final String axisId;
  final int stepIndex;
  final String status;
}

class FoundationSessionProgressLite {
  FoundationSessionProgressLite({
    required this.sessionId,
    required this.status,
    required this.completedQuestions,
    required this.targetQuestions,
  });

  final String sessionId;
  final String status;
  final int completedQuestions;
  final int targetQuestions;

  bool get isCompleted =>
      status == 'completed' ||
      (targetQuestions > 0 && completedQuestions >= targetQuestions);
}

class FoundationSessionSummaryLite {
  FoundationSessionSummaryLite({
    required this.sessionId,
    required this.attempts,
    required this.correct,
    required this.accuracyPct,
  });

  final String sessionId;
  final int attempts;
  final int correct;
  final int accuracyPct;
}

class FoundationAxisStateLite {
  FoundationAxisStateLite({
    required this.engineId,
    required this.axisId,
    required this.masteryScore,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.isMastered,
  });

  final String engineId;
  final String axisId;
  final int masteryScore;
  final int totalAttempts;
  final int correctAttempts;
  final bool isMastered;
}

class FoundationEngineStateLite {
  FoundationEngineStateLite({
    required this.engineId,
    required this.masteryScore,
    required this.axesMastered,
    required this.axesTotal,
    required this.isMastered,
  });

  final String engineId;
  final int masteryScore;
  final int axesMastered;
  final int axesTotal;
  final bool isMastered;
}
