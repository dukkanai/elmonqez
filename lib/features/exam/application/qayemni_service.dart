import 'dart:convert';

import '../../../data/local/dao/axis_eval_dao.dart';
import '../../../data/local/dao/questions_dao.dart';
import '../../../data/local/mock_query_support.dart';
import '../../bank/application/bank_axis_service.dart';
import '../domain/qayemni_models.dart';

class QayemniService {
  QayemniService({
    required AxisEvalDao axisEvalDao,
    required QuestionsDao questionsDao,
    required MockQuerySupport querySupport,
    required BankAxisService bankAxisService,
  }) : _axisEvalDao = axisEvalDao,
       _questionsDao = questionsDao,
       _querySupport = querySupport,
       _bankAxisService = bankAxisService;

  final AxisEvalDao _axisEvalDao;
  final QuestionsDao _questionsDao;
  final MockQuerySupport _querySupport;
  final BankAxisService _bankAxisService;

  static const int minAttemptsForClassification = 2;
  static const int hardThresholdPct = 40;
  static const int masteredThresholdPct = 80;

  Future<QayemniSessionLite> startSession({DateTime? now}) async {
    final active = await getActiveSession();
    if (active != null) return active;

    final axisLinks = await _querySupport.listAxisQuestionLinks();
    final byAxis = <String, List<String>>{};
    for (final link in axisLinks) {
      final key = _axisKey(link.engineId, link.axisId);
      byAxis.putIfAbsent(key, () => <String>[]).add(link.questionId);
    }
    if (byAxis.isEmpty) {
      throw StateError('No axis-question links available for evaluation');
    }

    final axisStateRows = await _axisEvalDao.listAxisStates();
    final axisStateByKey = <String, Map<String, Object?>>{};
    for (final row in axisStateRows) {
      final engineId = (row['engine_id'] as String?) ?? '';
      final axisId = (row['axis_id'] as String?) ?? '';
      if (engineId.isEmpty || axisId.isEmpty) continue;
      axisStateByKey[_axisKey(engineId, axisId)] = row;
    }

    final hasHistory = axisStateByKey.isNotEmpty;
    final mode = hasHistory ? 'followup' : 'initial';
    final axisKeys = byAxis.keys.toList(growable: true);
    axisKeys.sort((a, b) {
      if (!hasHistory) return a.compareTo(b);
      final aState = axisStateByKey[a];
      final bState = axisStateByKey[b];
      final aDiff = _asInt(aState?['difficulty_level'], fallback: 3);
      final bDiff = _asInt(bState?['difficulty_level'], fallback: 3);
      if (aDiff != bDiff) return bDiff.compareTo(aDiff);
      final aMastery = _asInt(aState?['mastery_score']);
      final bMastery = _asInt(bState?['mastery_score']);
      if (aMastery != bMastery) return aMastery.compareTo(bMastery);
      return a.compareTo(b);
    });

    final seen = <String>{};
    final planned = <QayemniPlannedItem>[];
    for (final axisKey in axisKeys) {
      final parts = axisKey.split('::');
      if (parts.length != 2) continue;
      final engineId = parts[0];
      final axisId = parts[1];
      final state = axisStateByKey[axisKey];
      final difficulty = _asInt(state?['difficulty_level'], fallback: 3);
      final requestedCount = mode == 'followup' && difficulty >= 4 ? 2 : 1;
      final picked = await _pickQuestions(
        questionIds: byAxis[axisKey] ?? const <String>[],
        requestedCount: requestedCount,
        seenQuestionIds: seen,
      );
      for (final qid in picked) {
        planned.add(
          QayemniPlannedItem(
            questionId: qid,
            engineId: engineId,
            axisId: axisId,
            roundIndex: 1,
          ),
        );
      }
    }

    if (planned.isEmpty) {
      throw StateError('No eligible questions available for evaluation');
    }

    final sessionId = _uid('qay');
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    await _axisEvalDao.upsertSession({
      'session_id': sessionId,
      'started_at': ts,
      'completed_at': null,
      'status': 'active',
      'round_index': 1,
      'current_item_index': 0,
      'total_items_planned': planned.length,
      'planned_items_json': jsonEncode(planned.map(_itemToJson).toList()),
      'mode': mode,
      'source': 'qayemni_v1',
    });

    final created = await getSession(sessionId);
    if (created == null) {
      throw StateError('Failed to create evaluation session');
    }
    return created;
  }

  Future<QayemniSessionLite?> getActiveSession() async {
    final row = await _axisEvalDao.getActiveSession();
    if (row == null) return null;
    return _mapSession(row);
  }

  Future<QayemniSessionLite?> getSession(String sessionId) async {
    final row = await _axisEvalDao.getSession(sessionId);
    if (row == null) return null;
    return _mapSession(row);
  }

  Future<QayemniSessionLite?> getLatestCompletedSession() async {
    final row = await _axisEvalDao.getLatestCompletedSession();
    if (row == null) return null;
    return _mapSession(row);
  }

  Future<QayemniReportLite?> getReport(String sessionId) async {
    final row = await _axisEvalDao.getReportBySessionId(sessionId);
    if (row == null) return null;
    return _mapReport(row);
  }

  Future<QayemniReportLite?> getLatestReport() async {
    final row = await _axisEvalDao.getLatestReport();
    if (row == null) return null;
    return _mapReport(row);
  }

  Future<Map<String, String>> getAxisDisplayNames() async {
    return _querySupport.listAxisDisplayNames();
  }

  Future<QayemniQuestionLite?> getCurrentQuestion(String sessionId) async {
    final session = await getSession(sessionId);
    if (session == null || session.status != 'active') return null;
    if (session.currentItemIndex >= session.plannedItems.length) return null;
    final item = session.plannedItems[session.currentItemIndex];
    final q = await _questionsDao.getById(item.questionId);
    if (q == null) return null;
    final prompt = (q['prompt'] as String?) ?? '';
    final choices = _decodeChoices((q['choices_json'] as String?) ?? '[]');
    return QayemniQuestionLite(
      questionId: item.questionId,
      engineId: item.engineId,
      axisId: item.axisId,
      prompt: prompt,
      choices: choices,
      roundIndex: item.roundIndex,
    );
  }

  Future<QayemniRecordResult> recordAnswer({
    required String sessionId,
    required int chosenIndex,
    required int timeMs,
    DateTime? now,
  }) async {
    if (timeMs <= 0) {
      throw ArgumentError('timeMs must be a positive integer');
    }
    final session = await getSession(sessionId);
    if (session == null || session.status != 'active') {
      throw StateError('Qayemni session is not active');
    }
    if (session.currentItemIndex >= session.plannedItems.length) {
      return QayemniRecordResult(finished: true, session: session);
    }

    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    final planned = session.plannedItems.toList(growable: true);
    final item = planned[session.currentItemIndex];
    final question = await _questionsDao.getById(item.questionId);
    if (question == null) {
      throw StateError('Question not found: ${item.questionId}');
    }
    final choices = _decodeChoices(
      (question['choices_json'] as String?) ?? '[]',
    );
    if (chosenIndex < 0 || chosenIndex >= choices.length) {
      throw ArgumentError(
        'Invalid chosen_index for question ${item.questionId}',
      );
    }

    final correctIndex = _asInt(question['correct_index']);
    final isCorrect = chosenIndex == correctIndex;
    final stateBefore = await _axisEvalDao.getAxisState(
      engineId: item.engineId,
      axisId: item.axisId,
    );
    final difficultyBefore = _asInt(
      stateBefore?['difficulty_level'],
      fallback: 3,
    );

    await _axisEvalDao.insertAttempt({
      'attempt_id': _uid('qay-att'),
      'session_id': sessionId,
      'question_id': item.questionId,
      'engine_id': item.engineId,
      'axis_id': item.axisId,
      'round_index': item.roundIndex,
      'difficulty_level': difficultyBefore,
      'chosen_index': chosenIndex,
      'correct_index': correctIndex,
      'is_correct': isCorrect ? 1 : 0,
      'time_ms': timeMs,
      'timestamp': ts,
    });

    await _updateAxisState(
      engineId: item.engineId,
      axisId: item.axisId,
      isCorrect: isCorrect,
      sessionId: sessionId,
      timestampIso: ts,
    );
    await _bankAxisService.recordAttempt(
      questionId: item.questionId,
      isCorrect: isCorrect,
      timeMs: timeMs,
      now: now,
    );

    var nextIndex = session.currentItemIndex + 1;
    var roundIndex = session.roundIndex;
    if (nextIndex >= planned.length) {
      final nextRound = await _buildNextRoundItems(
        sessionId: sessionId,
        existingPlan: planned,
        currentRound: session.roundIndex,
      );
      if (nextRound.isNotEmpty) {
        planned.addAll(nextRound);
        roundIndex = nextRound.first.roundIndex;
      }
    }

    final finished = nextIndex >= planned.length;
    await _axisEvalDao.upsertSession({
      'session_id': session.sessionId,
      'started_at':
          (await _axisEvalDao.getSession(sessionId))?['started_at'] as String,
      'completed_at': finished ? ts : null,
      'status': finished ? 'completed' : 'active',
      'round_index': roundIndex,
      'current_item_index': nextIndex,
      'total_items_planned': planned.length,
      'planned_items_json': jsonEncode(planned.map(_itemToJson).toList()),
      'mode': session.mode,
      'source': 'qayemni_v1',
    });

    if (finished) {
      await buildReport(sessionId, now: now);
    }

    final updated = await getSession(sessionId);
    if (updated == null) {
      throw StateError('Failed to reload evaluation session');
    }
    return QayemniRecordResult(finished: finished, session: updated);
  }

  Future<QayemniReportLite> buildReport(
    String sessionId, {
    DateTime? now,
  }) async {
    final states = await _axisEvalDao.listAxisStates();
    final bySession = states
        .where((row) => (row['last_session_id'] as String?) == sessionId)
        .toList(growable: false);

    final weak = <String>[];
    final hard = <String>[];
    final mastered = <String>[];
    final insufficient = <String>[];
    for (final row in bySession) {
      final key = _axisKey(
        (row['engine_id'] as String?) ?? '',
        (row['axis_id'] as String?) ?? '',
      );
      switch ((row['final_label'] as String?) ?? 'insufficient_data') {
        case 'weak':
          weak.add(key);
          break;
        case 'hard':
          hard.add(key);
          break;
        case 'mastered':
          mastered.add(key);
          break;
        default:
          insufficient.add(key);
      }
    }
    final weakSorted = _normalizeAxisKeys(weak);
    final hardSorted = _normalizeAxisKeys(hard);
    final masteredSorted = _normalizeAxisKeys(mastered);
    final insufficientSorted = _normalizeAxisKeys(insufficient);

    final attempts = await _axisEvalDao.listAttempts(sessionId);
    final totalAttempts = attempts.length;
    var totalCorrect = 0;
    for (final a in attempts) {
      if (_asInt(a['is_correct']) == 1) totalCorrect++;
    }
    final accuracy = totalAttempts == 0
        ? 0
        : ((totalCorrect / totalAttempts) * 100).round();
    final summaryJson = jsonEncode({
      'total_axes': bySession.length,
      'total_attempts': totalAttempts,
      'accuracy_pct': accuracy,
      'decisive_axes':
          weakSorted.length + hardSorted.length + masteredSorted.length,
      'insufficient_axes': insufficientSorted.length,
      'min_attempts_for_classification': minAttemptsForClassification,
    });

    final reportId = 'qay-rep-$sessionId';
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    await _axisEvalDao.upsertReport({
      'report_id': reportId,
      'session_id': sessionId,
      'created_at': ts,
      'weak_axes_json': jsonEncode(weakSorted),
      'hard_axes_json': jsonEncode(hardSorted),
      'mastered_axes_json': jsonEncode(masteredSorted),
      'insufficient_axes_json': jsonEncode(insufficientSorted),
      'summary_json': summaryJson,
    });

    final recommendationRows = <Map<String, Object?>>[];
    var priority = 1;
    for (final key in [...weakSorted, ...hardSorted]) {
      final parts = key.split('::');
      if (parts.length != 2) continue;
      recommendationRows.add({
        'recommendation_id': _uid('qay-rec'),
        'report_id': reportId,
        'engine_id': parts[0],
        'axis_id': parts[1],
        'priority': priority++,
        'title_ar': 'مراجعة مركزة للمحور ${parts[1]}',
        'body_ar': 'أعد تدريبًا قصيرًا ومتدرجًا على هذا المحور قبل الانتقال.',
      });
    }
    await _axisEvalDao.replaceRecommendations(reportId, recommendationRows);

    return QayemniReportLite(
      reportId: reportId,
      sessionId: sessionId,
      weakAxes: weakSorted,
      hardAxes: hardSorted,
      masteredAxes: masteredSorted,
      insufficientAxes: insufficientSorted,
      summaryJson: summaryJson,
    );
  }

  Future<void> _updateAxisState({
    required String engineId,
    required String axisId,
    required bool isCorrect,
    required String sessionId,
    required String timestampIso,
  }) async {
    final current =
        await _axisEvalDao.getAxisState(engineId: engineId, axisId: axisId) ??
        {
          'id': _axisKey(engineId, axisId),
          'engine_id': engineId,
          'axis_id': axisId,
          'attempts_n': 0,
          'correct_n': 0,
          'consecutive_correct': 0,
          'consecutive_wrong': 0,
          'difficulty_level': 3,
          'mastery_score': 0,
          'trend': 'stable',
          'final_label': 'insufficient_data',
          'last_session_id': null,
          'last_attempt_at': null,
        };

    final attempts = _asInt(current['attempts_n']) + 1;
    final correct = _asInt(current['correct_n']) + (isCorrect ? 1 : 0);
    final nextConsecutiveCorrect = isCorrect
        ? _asInt(current['consecutive_correct']) + 1
        : 0;
    final nextConsecutiveWrong = isCorrect
        ? 0
        : _asInt(current['consecutive_wrong']) + 1;

    var difficulty = _asInt(current['difficulty_level'], fallback: 3);
    if (nextConsecutiveWrong >= 2) {
      difficulty = _clamp(difficulty + 1, 1, 5);
    } else if (nextConsecutiveCorrect >= 2) {
      difficulty = _clamp(difficulty - 1, 1, 5);
    }

    final prevMastery = _asInt(current['mastery_score']);
    final mastery = ((correct / attempts) * 100).round();
    final trend = mastery > prevMastery
        ? 'improving'
        : mastery < prevMastery
        ? 'declining'
        : 'stable';
    final label = classifyAxisLabel(attempts: attempts, mastery: mastery);

    await _axisEvalDao.upsertAxisState({
      'id': _axisKey(engineId, axisId),
      'engine_id': engineId,
      'axis_id': axisId,
      'attempts_n': attempts,
      'correct_n': correct,
      'consecutive_correct': nextConsecutiveCorrect,
      'consecutive_wrong': nextConsecutiveWrong,
      'difficulty_level': difficulty,
      'mastery_score': mastery,
      'trend': trend,
      'final_label': label,
      'last_session_id': sessionId,
      'last_attempt_at': timestampIso,
    });
  }

  Future<List<QayemniPlannedItem>> _buildNextRoundItems({
    required String sessionId,
    required List<QayemniPlannedItem> existingPlan,
    required int currentRound,
  }) async {
    final attempts = await _axisEvalDao.listAttempts(sessionId);
    final byAxisHasWrong = <String, bool>{};
    for (final a in attempts) {
      final attemptRound = _asInt(a['round_index'], fallback: 1);
      if (attemptRound != currentRound) continue;
      final key = _axisKey(
        (a['engine_id'] as String?) ?? '',
        (a['axis_id'] as String?) ?? '',
      );
      final isCorrect = _asInt(a['is_correct']) == 1;
      if (!isCorrect) {
        byAxisHasWrong[key] = true;
      } else {
        byAxisHasWrong.putIfAbsent(key, () => false);
      }
    }

    final wrongAxes = byAxisHasWrong.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList(growable: false);
    if (wrongAxes.isEmpty) return const <QayemniPlannedItem>[];

    final axisLinks = await _querySupport.listAxisQuestionLinks();
    final byAxis = <String, List<String>>{};
    for (final link in axisLinks) {
      final key = _axisKey(link.engineId, link.axisId);
      byAxis.putIfAbsent(key, () => <String>[]).add(link.questionId);
    }
    final seen = existingPlan.map((e) => e.questionId).toSet();
    final out = <QayemniPlannedItem>[];
    final nextRound = currentRound + 1;

    for (final axisKey in wrongAxes) {
      final parts = axisKey.split('::');
      if (parts.length != 2) continue;
      final picked = await _pickQuestions(
        questionIds: byAxis[axisKey] ?? const <String>[],
        requestedCount: 1,
        seenQuestionIds: seen,
      );
      if (picked.isEmpty) continue;
      out.add(
        QayemniPlannedItem(
          questionId: picked.first,
          engineId: parts[0],
          axisId: parts[1],
          roundIndex: nextRound,
        ),
      );
    }
    return out;
  }

  Future<List<String>> _pickQuestions({
    required List<String> questionIds,
    required int requestedCount,
    required Set<String> seenQuestionIds,
  }) async {
    final out = <String>[];
    for (final qid in questionIds) {
      if (out.length >= requestedCount) break;
      if (seenQuestionIds.contains(qid)) continue;
      final q = await _questionsDao.getById(qid);
      if (q == null) continue;
      if (_asInt(q['is_leak']) == 1) continue;
      out.add(qid);
      seenQuestionIds.add(qid);
    }
    return out;
  }

  QayemniSessionLite _mapSession(Map<String, Object?> row) {
    final plannedPayload = (row['planned_items_json'] as String?) ?? '[]';
    final decoded = jsonDecode(plannedPayload) as List<dynamic>;
    final plannedItems = decoded
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => QayemniPlannedItem(
            questionId: (item['question_id'] as String?) ?? '',
            engineId: (item['engine_id'] as String?) ?? '',
            axisId: (item['axis_id'] as String?) ?? '',
            roundIndex: _asInt(item['round_index'], fallback: 1),
          ),
        )
        .where((item) => item.questionId.isNotEmpty)
        .toList(growable: false);

    return QayemniSessionLite(
      sessionId: row['session_id'] as String,
      status: (row['status'] as String?) ?? 'active',
      roundIndex: _asInt(row['round_index'], fallback: 1),
      currentItemIndex: _asInt(row['current_item_index']),
      totalItemsPlanned: _asInt(row['total_items_planned']),
      mode: (row['mode'] as String?) ?? 'initial',
      plannedItems: plannedItems,
    );
  }

  Map<String, Object?> _itemToJson(QayemniPlannedItem item) {
    return {
      'question_id': item.questionId,
      'engine_id': item.engineId,
      'axis_id': item.axisId,
      'round_index': item.roundIndex,
    };
  }

  QayemniReportLite _mapReport(Map<String, Object?> row) {
    return QayemniReportLite(
      reportId: row['report_id'] as String,
      sessionId: row['session_id'] as String,
      weakAxes: _decodeAxisKeys((row['weak_axes_json'] as String?) ?? '[]'),
      hardAxes: _decodeAxisKeys((row['hard_axes_json'] as String?) ?? '[]'),
      masteredAxes: _decodeAxisKeys(
        (row['mastered_axes_json'] as String?) ?? '[]',
      ),
      insufficientAxes: _decodeAxisKeys(
        (row['insufficient_axes_json'] as String?) ?? '[]',
      ),
      summaryJson: (row['summary_json'] as String?) ?? '{}',
    );
  }

  static List<String> _decodeChoices(String payload) {
    final decoded = jsonDecode(payload) as List<dynamic>;
    return decoded.map((e) => e.toString()).toList(growable: false);
  }

  static List<String> _decodeAxisKeys(String payload) {
    final decoded = jsonDecode(payload) as List<dynamic>;
    final keys = decoded.map((e) => e.toString()).where((e) => e.isNotEmpty);
    return _normalizeAxisKeys(keys);
  }

  static List<String> _normalizeAxisKeys(Iterable<String> keys) {
    final out = keys.toSet().toList(growable: true);
    out.sort();
    return out;
  }

  static String classifyAxisLabel({
    required int attempts,
    required int mastery,
  }) {
    if (attempts < minAttemptsForClassification) return 'insufficient_data';
    if (mastery >= masteredThresholdPct) return 'mastered';
    if (mastery >= hardThresholdPct) return 'hard';
    return 'weak';
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }

  static int _clamp(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static String _uid(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    return '$prefix-$micros';
  }

  static String _axisKey(String engineId, String axisId) {
    return '$engineId::$axisId';
  }
}
