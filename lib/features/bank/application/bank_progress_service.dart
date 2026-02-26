import '../../../data/local/dao/bank_progress_dao.dart';

class BankProgressService {
  BankProgressService(this._dao);

  final BankProgressDao _dao;

  Future<void> recordAttempt({
    required String skillKey,
    required bool isCorrect,
    required int timeMs,
    required int difficultyLevel,
    required String nowIso,
  }) async {
    final current = await _dao.getSkillState(skillKey) ??
        <String, Object?>{
          'skill_key': skillKey,
          'attempts_n': 0,
          'correct_n': 0,
          'avg_time_ms': 0,
          'mastery_score': 0.0,
          'difficulty_level': difficultyLevel,
          'last_attempt_at': null,
        };

    final attempts = _asInt(current['attempts_n']) + 1;
    final correct = _asInt(current['correct_n']) + (isCorrect ? 1 : 0);
    final prevAvg = _asInt(current['avg_time_ms']);
    final nextAvg = attempts <= 1
        ? timeMs
        : (prevAvg + ((timeMs - prevAvg) / attempts)).round();

    final accuracyPct = attempts == 0 ? 0.0 : (correct / attempts) * 100;
    final speedPct = (30000 / (nextAvg <= 0 ? 1 : nextAvg)) * 100;
    final mastery = _clampDouble(accuracyPct * 0.8 + speedPct * 0.2, 0, 100);

    final prevDifficulty = _asInt(
      current['difficulty_level'],
      fallback: difficultyLevel,
    );
    final nextDifficulty = mastery >= 80
        ? _clampInt(prevDifficulty - 1, 1, 5)
        : (mastery < 40
              ? _clampInt(prevDifficulty + 1, 1, 5)
              : _clampInt(prevDifficulty, 1, 5));

    await _dao.upsertSkillState({
      'skill_key': skillKey,
      'attempts_n': attempts,
      'correct_n': correct,
      'avg_time_ms': nextAvg,
      'mastery_score': mastery,
      'difficulty_level': nextDifficulty,
      'last_attempt_at': nowIso,
    });

    await _recomputeStudentState(nowIso: nowIso);
  }

  Future<Map<String, Object?>> getOrCreateStudentState({
    DateTime? now,
  }) async {
    final current = await _dao.getStudentState();
    if (current != null) return current;
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    final baseline = <String, Object?>{
      'id': 'singleton',
      'bank_level': 'مبتدئ',
      'progress_pct': 0,
      'mastery_score': 0.0,
      'total_attempts': 0,
      'correct_attempts': 0,
      'avg_time_ms': 0,
      'last_updated_at': ts,
    };
    await _dao.upsertStudentState(baseline);
    return baseline;
  }

  Future<void> _recomputeStudentState({required String nowIso}) async {
    final skills = await _dao.listSkillStates();
    if (skills.isEmpty) {
      await _dao.upsertStudentState({
        'id': 'singleton',
        'bank_level': 'مبتدئ',
        'progress_pct': 0,
        'mastery_score': 0.0,
        'total_attempts': 0,
        'correct_attempts': 0,
        'avg_time_ms': 0,
        'last_updated_at': nowIso,
      });
      return;
    }

    var totalAttempts = 0;
    var totalCorrect = 0;
    var weightedTime = 0;
    var weightedMastery = 0.0;
    var decisiveSkills = 0;
    var masteredSkills = 0;

    for (final row in skills) {
      final attempts = _asInt(row['attempts_n']);
      final correct = _asInt(row['correct_n']);
      final avgTime = _asInt(row['avg_time_ms']);
      final mastery = _asDouble(row['mastery_score']);
      totalAttempts += attempts;
      totalCorrect += correct;
      weightedTime += avgTime * attempts;
      weightedMastery += mastery * attempts;
      if (attempts >= 2) {
        decisiveSkills++;
        if (mastery >= 80) masteredSkills++;
      }
    }

    final avgTime = totalAttempts == 0 ? 0 : (weightedTime / totalAttempts).round();
    final masteryScore = totalAttempts == 0 ? 0.0 : weightedMastery / totalAttempts;
    final progress = decisiveSkills == 0
        ? 0
        : ((masteredSkills / 4) * 100).round();
    final level = _deriveBankLevel(
      attempts: totalAttempts,
      mastery: masteryScore,
      progressPct: progress,
    );

    await _dao.upsertStudentState({
      'id': 'singleton',
      'bank_level': level,
      'progress_pct': _clampInt(progress, 0, 100),
      'mastery_score': masteryScore,
      'total_attempts': totalAttempts,
      'correct_attempts': totalCorrect,
      'avg_time_ms': avgTime,
      'last_updated_at': nowIso,
    });
  }

  static String _deriveBankLevel({
    required int attempts,
    required double mastery,
    required int progressPct,
  }) {
    if (attempts < 10) return 'مبتدئ';
    if (progressPct >= 80 && mastery >= 90) return 'متقن';
    if (progressPct >= 60 && mastery >= 80) return 'متقدم';
    if (mastery >= 60) return 'متوسط';
    return 'أساسي';
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }

  static double _asDouble(Object? value, {double fallback = 0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return fallback;
  }

  static int _clampInt(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static double _clampDouble(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}
