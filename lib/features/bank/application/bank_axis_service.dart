import '../../../data/local/dao/bank_dao.dart';
import '../domain/bank_models.dart';

class BankAxisService {
  BankAxisService(this._dao);

  static const int minAttemptsForReliablePriority = 2;

  final BankDao _dao;

  Future<void> recordAttempt({
    required String questionId,
    required bool isCorrect,
    required int timeMs,
    DateTime? now,
  }) async {
    _validateTimeMs(timeMs);
    final links = await _dao.getLinksByQuestionId(questionId);
    if (links.isEmpty) return;

    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();

    for (final link in links) {
      final engineId = link['engine_id'] as String;
      final axisId = link['axis_id'] as String;
      await _applyAttemptToAxis(
        engineId: engineId,
        axisId: axisId,
        isCorrect: isCorrect,
        timeMs: timeMs,
        timestampIso: ts,
      );
    }
  }

  Future<void> recordAxisAttempt({
    required String engineId,
    required String axisId,
    required bool isCorrect,
    required int timeMs,
    DateTime? now,
  }) async {
    _validateTimeMs(timeMs);
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    await _applyAttemptToAxis(
      engineId: engineId,
      axisId: axisId,
      isCorrect: isCorrect,
      timeMs: timeMs,
      timestampIso: ts,
    );
  }

  Future<void> _applyAttemptToAxis({
    required String engineId,
    required String axisId,
    required bool isCorrect,
    required int timeMs,
    required String timestampIso,
  }) async {
    final current =
        await _dao.getAxisState(engineId: engineId, axisId: axisId) ??
        {
          'engine_id': engineId,
          'axis_id': axisId,
          'attempts_n': 0,
          'correct_n': 0,
          'avg_time_ms': 0,
          'mastery_score': 0,
          'error_streak': 0,
          'last_attempt_at': null,
        };

    final attempts = _asInt(current['attempts_n']) + 1;
    final correct = _asInt(current['correct_n']) + (isCorrect ? 1 : 0);
    final prevAvg = _asInt(current['avg_time_ms']);
    final nextAvg = attempts <= 1
        ? timeMs
        : (prevAvg + ((timeMs - prevAvg) / attempts)).round();
    final errorStreak = isCorrect ? 0 : (_asInt(current['error_streak']) + 1);

    final accuracyPct = attempts == 0 ? 0.0 : (correct / attempts) * 100;
    final speedPct = (30000 / (nextAvg <= 0 ? 1 : nextAvg)) * 100;
    final mastery = _clamp(
      (accuracyPct * 0.8 + speedPct * 0.2).round(),
      0,
      100,
    );

    await _dao.upsertAxisState({
      'engine_id': engineId,
      'axis_id': axisId,
      'attempts_n': attempts,
      'correct_n': correct,
      'avg_time_ms': nextAvg,
      'mastery_score': mastery,
      'error_streak': errorStreak,
      'last_attempt_at': timestampIso,
    });
  }

  Future<List<BankAxisScore>> topAxes({
    int limit = 5,
    int minAttempts = minAttemptsForReliablePriority,
  }) async {
    final rows = await _dao.listAxisStates();
    final sorted = rows.toList(growable: true);
    sorted.sort((a, b) {
      final aa = _asInt(a['attempts_n']);
      final ab = _asInt(b['attempts_n']);
      final aReliable = aa >= minAttempts;
      final bReliable = ab >= minAttempts;
      if (aReliable != bReliable) return aReliable ? -1 : 1;

      final ma = _asInt(a['mastery_score']);
      final mb = _asInt(b['mastery_score']);
      if (ma != mb) return ma.compareTo(mb);
      return ab.compareTo(aa);
    });

    return sorted
        .take(limit)
        .map((r) {
          return BankAxisScore(
            engineId: r['engine_id'] as String,
            axisId: r['axis_id'] as String,
            masteryScore: _asInt(r['mastery_score']),
            attempts: _asInt(r['attempts_n']),
            correct: _asInt(r['correct_n']),
          );
        })
        .toList(growable: false);
  }

  Future<List<BankAxisScore>> topAxesForPlanning({
    int limit = 5,
    int minAttempts = minAttemptsForReliablePriority,
  }) async {
    final ranked = await topAxes(limit: 500, minAttempts: minAttempts);
    final reliable = ranked
        .where((axis) => axis.attempts >= minAttempts)
        .toList(growable: false);
    if (reliable.isEmpty) return const <BankAxisScore>[];
    return reliable.take(limit).toList(growable: false);
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  static int _clamp(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static void _validateTimeMs(int timeMs) {
    if (timeMs <= 0) {
      throw ArgumentError('timeMs must be a positive integer');
    }
  }
}
