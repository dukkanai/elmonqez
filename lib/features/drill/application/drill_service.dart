import '../../../data/local/dao/attempts_dao.dart';
import '../../../data/local/dao/questions_dao.dart';
import '../domain/drill_models.dart';

class DrillService {
  DrillService({
    required QuestionsDao questionsDao,
    required AttemptsDao attemptsDao,
  }) : _questionsDao = questionsDao,
       _attemptsDao = attemptsDao;

  final QuestionsDao _questionsDao;
  final AttemptsDao _attemptsDao;

  Future<DrillQuestion?> pickNextQuestion({required String section}) async {
    final rows = await _questionsDao.listBySection(section);
    return _pickFromRows(rows);
  }

  Future<DrillQuestion?> pickNextQuestionScoped({
    required String section,
    List<String>? questionIds,
    bool includeLeaks = false,
  }) async {
    final source = questionIds != null && questionIds.isNotEmpty
        ? await _questionsDao.listByIds(questionIds)
        : await _questionsDao.listBySection(section);

    final filtered = source
        .where((r) {
          if (!includeLeaks && _asInt(r['is_leak']) == 1) return false;
          return true;
        })
        .toList(growable: false);

    return _pickFromRows(filtered);
  }

  Future<DrillAttemptResult> recordAttempt({
    required DrillQuestion question,
    required int chosenIndex,
    required int timeMs,
    required String sessionId,
    required String mode,
    String? planId,
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).toUtc();
    final iso = ts.toIso8601String();
    final ymd = _toYmd(ts);

    final isCorrect = chosenIndex == question.correctIndex;
    final attemptId = _uid('att');

    await _attemptsDao.insert({
      'attempt_id': attemptId,
      'question_id': question.questionId,
      'timestamp': iso,
      'local_ymd': ymd,
      'mode': mode,
      'plan_id': planId,
      'is_correct': isCorrect ? 1 : 0,
      'time_ms': timeMs,
      'chosen_index': chosenIndex,
      'session_id': sessionId,
    });

    final nextExposure = question.exposureCount + 1;
    final nextAvg = question.exposureCount <= 0
        ? timeMs
        : (question.avgTimeMs + ((timeMs - question.avgTimeMs) / nextExposure))
              .round();

    await _questionsDao.updateProgress(
      questionId: question.questionId,
      nextExposureCount: nextExposure,
      nextAvgTimeMs: nextAvg,
    );

    return DrillAttemptResult(isCorrect: isCorrect, attemptId: attemptId);
  }

  Future<DrillSessionSummary> getSessionSummary(String sessionId) async {
    final rows = await _attemptsDao.listBySessionId(sessionId);
    if (rows.isEmpty) {
      return DrillSessionSummary(total: 0, correct: 0, avgTimeMs: 0);
    }

    var correct = 0;
    var totalTime = 0;
    for (final row in rows) {
      if (_asInt(row['is_correct']) == 1) correct++;
      totalTime += _asInt(row['time_ms']);
    }

    return DrillSessionSummary(
      total: rows.length,
      correct: correct,
      avgTimeMs: (totalTime / rows.length).round(),
    );
  }

  DrillQuestion _mapQuestion(Map<String, Object?> row) {
    return DrillQuestion(
      questionId: row['question_id'] as String,
      prompt: (row['prompt'] as String?) ?? '',
      choicesJson: (row['choices_json'] as String?) ?? '[]',
      correctIndex: _asInt(row['correct_index']),
      exposureCount: _asInt(row['exposure_count']),
      avgTimeMs: _asInt(row['avg_time_ms']),
    );
  }

  DrillQuestion? _pickFromRows(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return null;
    final candidates = rows.toList(growable: true);
    candidates.sort((a, b) {
      final aExp = _asInt(a['exposure_count']);
      final bExp = _asInt(b['exposure_count']);
      if (aExp != bExp) return aExp.compareTo(bExp);
      return (a['question_id'] as String).compareTo(b['question_id'] as String);
    });
    return _mapQuestion(candidates.first);
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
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
}
