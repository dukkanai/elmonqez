class DrillQuestion {
  DrillQuestion({
    required this.questionId,
    required this.prompt,
    required this.choicesJson,
    required this.correctIndex,
    required this.exposureCount,
    required this.avgTimeMs,
  });

  final String questionId;
  final String prompt;
  final String choicesJson;
  final int correctIndex;
  final int exposureCount;
  final int avgTimeMs;
}

class DrillAttemptResult {
  DrillAttemptResult({required this.isCorrect, required this.attemptId});

  final bool isCorrect;
  final String attemptId;
}

class DrillSessionSummary {
  DrillSessionSummary({
    required this.total,
    required this.correct,
    required this.avgTimeMs,
  });

  final int total;
  final int correct;
  final int avgTimeMs;
}
