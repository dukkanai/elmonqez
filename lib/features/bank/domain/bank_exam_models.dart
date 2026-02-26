class BankSkillDef {
  const BankSkillDef({
    required this.key,
    required this.labelAr,
    required this.aliases,
  });

  final String key;
  final String labelAr;
  final List<String> aliases;
}

class BankExamModes {
  static const String skillsAll = 'skills_all';
  static const String skillSingle = 'skill_single';
  static const String leaks = 'leaks';
}

const List<BankSkillDef> kBankSkills = <BankSkillDef>[
  BankSkillDef(
    key: 'arith',
    labelAr: 'الحساب',
    aliases: <String>['arith', 'arithmetic', 'حساب'],
  ),
  BankSkillDef(
    key: 'algebra',
    labelAr: 'الجبر والمعادلات',
    aliases: <String>['algebra', 'equations', 'جبر', 'معادلات'],
  ),
  BankSkillDef(
    key: 'geometry',
    labelAr: 'الهندسة',
    aliases: <String>['geometry', 'geo', 'هندسة'],
  ),
  BankSkillDef(
    key: 'stats_prob',
    labelAr: 'الإحصاء والاحتمالات',
    aliases: <String>['stats', 'statistics', 'probability', 'احتمالات'],
  ),
];

class BankExamQuestionLite {
  BankExamQuestionLite({
    required this.questionId,
    required this.prompt,
    required this.choices,
    required this.correctIndex,
    required this.skills,
    required this.isLeak,
    this.figureUrl,
    this.figureAlt,
  });

  final String questionId;
  final String prompt;
  final List<String> choices;
  final int correctIndex;
  final List<String> skills;
  final bool isLeak;
  final String? figureUrl;
  final String? figureAlt;
}

class BankExamAnswerLite {
  BankExamAnswerLite({
    required this.questionId,
    required this.chosenIndex,
    required this.isCorrect,
    required this.answeredAt,
  });

  final String questionId;
  final int chosenIndex;
  final bool isCorrect;
  final String answeredAt;
}

class BankExamSessionLite {
  BankExamSessionLite({
    required this.sessionId,
    required this.mode,
    required this.skillKey,
    required this.status,
    required this.questionIds,
    required this.answers,
    required this.currentIndex,
    required this.startedAt,
    required this.updatedAt,
    required this.completedAt,
    required this.summaryJson,
  });

  final String sessionId;
  final String mode;
  final String? skillKey;
  final String status;
  final List<String> questionIds;
  final List<BankExamAnswerLite> answers;
  final int currentIndex;
  final String startedAt;
  final String updatedAt;
  final String? completedAt;
  final String summaryJson;

  bool get isActive => status == 'active';
  bool get isPaused => status == 'paused';
  bool get isCompleted => status == 'completed';
  int get totalQuestions => questionIds.length;
  int get answeredCount => answers.length;
}

class BankExamReportLite {
  BankExamReportLite({
    required this.sessionId,
    required this.mode,
    required this.skillLabel,
    required this.totalQuestions,
    required this.answeredQuestions,
    required this.correctAnswers,
    required this.accuracyPct,
    required this.masteredAxes,
    required this.hardAxes,
    required this.weakAxes,
    required this.insufficientAxes,
    required this.skillBreakdown,
    required this.summaryJson,
  });

  final String sessionId;
  final String mode;
  final String skillLabel;
  final int totalQuestions;
  final int answeredQuestions;
  final int correctAnswers;
  final int accuracyPct;
  final List<String> masteredAxes;
  final List<String> hardAxes;
  final List<String> weakAxes;
  final List<String> insufficientAxes;
  final List<Map<String, Object?>> skillBreakdown;
  final String summaryJson;
}
