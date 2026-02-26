class BankAxisScore {
  BankAxisScore({
    required this.engineId,
    required this.axisId,
    required this.masteryScore,
    required this.attempts,
    required this.correct,
  });

  final String engineId;
  final String axisId;
  final int masteryScore;
  final int attempts;
  final int correct;
}
