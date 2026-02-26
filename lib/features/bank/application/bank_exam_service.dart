import 'dart:convert';

import '../../../data/local/dao/attempts_dao.dart';
import '../../../data/local/dao/bank_dao.dart';
import '../../../data/local/dao/bank_exam_dao.dart';
import '../../../data/local/dao/foundation_dao.dart';
import '../../../data/local/dao/questions_dao.dart';
import '../../../data/local/mock_query_support.dart';
import '../domain/bank_exam_models.dart';
import '../domain/bank_skill_matcher.dart';
import 'bank_axis_service.dart';

class BankExamService {
  BankExamService({
    required BankExamDao bankExamDao,
    required QuestionsDao questionsDao,
    required BankDao bankDao,
    required AttemptsDao attemptsDao,
    required BankAxisService bankAxisService,
    required FoundationDao foundationDao,
    required MockQuerySupport querySupport,
  }) : _bankExamDao = bankExamDao,
       _questionsDao = questionsDao,
       _bankDao = bankDao,
       _attemptsDao = attemptsDao,
       _bankAxisService = bankAxisService,
       _foundationDao = foundationDao,
       _querySupport = querySupport;

  static const int minAttemptsForClassification = 2;
  static const int hardThresholdPct = 40;
  static const int masteredThresholdPct = 80;
  static const int _defaultTimeMs = 30000;

  final BankExamDao _bankExamDao;
  final QuestionsDao _questionsDao;
  final BankDao _bankDao;
  final AttemptsDao _attemptsDao;
  final BankAxisService _bankAxisService;
  final FoundationDao _foundationDao;
  final MockQuerySupport _querySupport;

  Future<BankExamSessionLite?> getActiveSession() async {
    final row = await _bankExamDao.getLatestByStatuses(const ['active']);
    if (row == null) return null;
    return _mapSession(row);
  }

  Future<List<BankExamSessionLite>> listPausedSessions() async {
    final rows = await _bankExamDao.listSessionsByStatus('paused');
    return rows.map(_mapSession).toList(growable: false);
  }

  Future<BankExamSessionLite?> getSession(String sessionId) async {
    final row = await _bankExamDao.getSession(sessionId);
    if (row == null) return null;
    return _mapSession(row);
  }

  Future<BankExamSessionLite> startSession({
    required String mode,
    String? skillKey,
    DateTime? now,
  }) async {
    _validateMode(mode, skillKey);
    final ts = (now ?? DateTime.now()).toUtc();
    final iso = ts.toIso8601String();

    final active = await getActiveSession();
    if (active != null) {
      await _bankExamDao.upsertSession({
        'session_id': active.sessionId,
        'mode': active.mode,
        'skill_key': active.skillKey,
        'status': 'paused',
        'question_ids_json': jsonEncode(active.questionIds),
        'answers_json': jsonEncode(_answersToJson(active.answers)),
        'current_index': active.currentIndex,
        'started_at': active.startedAt,
        'updated_at': iso,
        'completed_at': active.completedAt,
        'summary_json': active.summaryJson,
        'source': 'bank_v1',
      });
    }

    final questionIds = await _pickSessionQuestionIds(
      mode: mode,
      skillKey: skillKey,
    );
    if (questionIds.isEmpty) {
      throw StateError('لا توجد أسئلة مطابقة لهذا الاختيار حاليًا.');
    }

    final sessionId = _uid('bank-sess');
    await _bankExamDao.upsertSession({
      'session_id': sessionId,
      'mode': mode,
      'skill_key': skillKey,
      'status': 'active',
      'question_ids_json': jsonEncode(questionIds),
      'answers_json': '[]',
      'current_index': 0,
      'started_at': iso,
      'updated_at': iso,
      'completed_at': null,
      'summary_json': '{}',
      'source': 'bank_v1',
    });

    final created = await getSession(sessionId);
    if (created == null) {
      throw StateError('تعذر بدء جلسة البنك.');
    }
    return created;
  }

  Future<BankExamSessionLite> resumeSession(
    String sessionId, {
    DateTime? now,
  }) async {
    final row = await _bankExamDao.getSession(sessionId);
    if (row == null) {
      throw StateError('الجلسة المطلوبة غير موجودة.');
    }
    final session = _mapSession(row);
    if (session.isCompleted) {
      throw StateError('لا يمكن استئناف جلسة مكتملة.');
    }

    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    final active = await getActiveSession();
    if (active != null && active.sessionId != sessionId) {
      await _bankExamDao.upsertSession({
        'session_id': active.sessionId,
        'mode': active.mode,
        'skill_key': active.skillKey,
        'status': 'paused',
        'question_ids_json': jsonEncode(active.questionIds),
        'answers_json': jsonEncode(_answersToJson(active.answers)),
        'current_index': active.currentIndex,
        'started_at': active.startedAt,
        'updated_at': ts,
        'completed_at': active.completedAt,
        'summary_json': active.summaryJson,
        'source': 'bank_v1',
      });
    }

    await _bankExamDao.upsertSession({
      'session_id': session.sessionId,
      'mode': session.mode,
      'skill_key': session.skillKey,
      'status': 'active',
      'question_ids_json': jsonEncode(session.questionIds),
      'answers_json': jsonEncode(_answersToJson(session.answers)),
      'current_index': session.currentIndex,
      'started_at': session.startedAt,
      'updated_at': ts,
      'completed_at': session.completedAt,
      'summary_json': session.summaryJson,
      'source': 'bank_v1',
    });
    return (await getSession(sessionId))!;
  }

  Future<void> pauseSession(String sessionId, {DateTime? now}) async {
    final row = await _bankExamDao.getSession(sessionId);
    if (row == null) return;
    final session = _mapSession(row);
    if (session.isCompleted) return;
    await _bankExamDao.upsertSession({
      'session_id': session.sessionId,
      'mode': session.mode,
      'skill_key': session.skillKey,
      'status': 'paused',
      'question_ids_json': jsonEncode(session.questionIds),
      'answers_json': jsonEncode(_answersToJson(session.answers)),
      'current_index': session.currentIndex,
      'started_at': session.startedAt,
      'updated_at': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'completed_at': session.completedAt,
      'summary_json': session.summaryJson,
      'source': 'bank_v1',
    });
  }

  Future<BankExamQuestionLite?> getCurrentQuestion(String sessionId) async {
    final session = await getSession(sessionId);
    if (session == null || !session.isActive) return null;
    if (session.currentIndex >= session.questionIds.length) return null;
    final qid = session.questionIds[session.currentIndex];
    final row = await _questionsDao.getById(qid);
    if (row == null) return null;
    return _mapQuestion(row);
  }

  Future<BankExamSessionLite> submitAnswer({
    required String sessionId,
    required int chosenIndex,
    DateTime? now,
  }) async {
    final row = await _bankExamDao.getSession(sessionId);
    if (row == null) {
      throw StateError('الجلسة غير موجودة.');
    }
    final session = _mapSession(row);
    if (!session.isActive) {
      throw StateError('جلسة البنك ليست نشطة.');
    }
    if (session.currentIndex >= session.questionIds.length) {
      return await completeSession(sessionId, now: now);
    }

    final qid = session.questionIds[session.currentIndex];
    final q = await _questionsDao.getById(qid);
    if (q == null) {
      throw StateError('السؤال غير موجود: $qid');
    }
    final question = _mapQuestion(q);
    if (chosenIndex < 0 || chosenIndex >= question.choices.length) {
      throw ArgumentError('الخيار المحدد غير صالح.');
    }
    final isCorrect = chosenIndex == question.correctIndex;
    final ts = (now ?? DateTime.now()).toUtc();
    final iso = ts.toIso8601String();

    await _attemptsDao.insert({
      'attempt_id': _uid('bank-att'),
      'question_id': question.questionId,
      'timestamp': iso,
      'local_ymd': _toYmd(ts),
      'mode': 'bank',
      'plan_id': null,
      'is_correct': isCorrect ? 1 : 0,
      'time_ms': _defaultTimeMs,
      'chosen_index': chosenIndex,
      'session_id': sessionId,
    });

    final nextExposure = _asInt(q['exposure_count']) + 1;
    final prevAvg = _asInt(q['avg_time_ms']);
    final nextAvg = nextExposure <= 1
        ? _defaultTimeMs
        : (prevAvg + ((_defaultTimeMs - prevAvg) / nextExposure)).round();
    await _questionsDao.updateProgress(
      questionId: question.questionId,
      nextExposureCount: nextExposure,
      nextAvgTimeMs: nextAvg,
    );

    await _bankAxisService.recordAttempt(
      questionId: question.questionId,
      isCorrect: isCorrect,
      timeMs: _defaultTimeMs,
      now: ts,
    );
    await _reflectAttemptToFoundationAxes(
      questionId: question.questionId,
      isCorrect: isCorrect,
      nowIso: iso,
    );

    final updatedAnswers = <BankExamAnswerLite>[
      ...session.answers,
      BankExamAnswerLite(
        questionId: question.questionId,
        chosenIndex: chosenIndex,
        isCorrect: isCorrect,
        answeredAt: iso,
      ),
    ];
    final nextIndex = session.currentIndex + 1;
    final finished = nextIndex >= session.questionIds.length;

    BankExamReportLite? report;
    var summaryJson = session.summaryJson;
    if (finished) {
      report = await _buildReport(
        sessionId: session.sessionId,
        mode: session.mode,
        skillKey: session.skillKey,
        questionIds: session.questionIds,
        answers: updatedAnswers,
      );
      summaryJson = report.summaryJson;
    }

    await _bankExamDao.upsertSession({
      'session_id': session.sessionId,
      'mode': session.mode,
      'skill_key': session.skillKey,
      'status': finished ? 'completed' : 'active',
      'question_ids_json': jsonEncode(session.questionIds),
      'answers_json': jsonEncode(_answersToJson(updatedAnswers)),
      'current_index': nextIndex,
      'started_at': session.startedAt,
      'updated_at': iso,
      'completed_at': finished ? iso : null,
      'summary_json': summaryJson,
      'source': 'bank_v1',
    });

    return (await getSession(sessionId))!;
  }

  Future<BankExamSessionLite> completeSession(
    String sessionId, {
    DateTime? now,
  }) async {
    final session = await getSession(sessionId);
    if (session == null) {
      throw StateError('الجلسة غير موجودة.');
    }
    if (session.isCompleted) return session;

    final report = await _buildReport(
      sessionId: session.sessionId,
      mode: session.mode,
      skillKey: session.skillKey,
      questionIds: session.questionIds,
      answers: session.answers,
    );

    final iso = (now ?? DateTime.now()).toUtc().toIso8601String();
    await _bankExamDao.upsertSession({
      'session_id': session.sessionId,
      'mode': session.mode,
      'skill_key': session.skillKey,
      'status': 'completed',
      'question_ids_json': jsonEncode(session.questionIds),
      'answers_json': jsonEncode(_answersToJson(session.answers)),
      'current_index': session.currentIndex,
      'started_at': session.startedAt,
      'updated_at': iso,
      'completed_at': iso,
      'summary_json': report.summaryJson,
      'source': 'bank_v1',
    });
    return (await getSession(sessionId))!;
  }

  Future<BankExamReportLite?> getReport(String sessionId) async {
    final session = await getSession(sessionId);
    if (session == null || !session.isCompleted) return null;
    return _reportFromSummary(
      sessionId: session.sessionId,
      mode: session.mode,
      skillKey: session.skillKey,
      summaryJson: session.summaryJson,
    );
  }

  Future<BankExamReportLite?> getLatestCompletedReport() async {
    final row = await _bankExamDao.getLatestCompleted();
    if (row == null) return null;
    final session = _mapSession(row);
    return _reportFromSummary(
      sessionId: session.sessionId,
      mode: session.mode,
      skillKey: session.skillKey,
      summaryJson: session.summaryJson,
    );
  }

  Future<Map<String, String>> getAxisDisplayNames() {
    return _querySupport.listAxisDisplayNames();
  }

  Future<List<String>> _pickSessionQuestionIds({
    required String mode,
    String? skillKey,
  }) async {
    final questions = await _questionsDao.listAll();
    final links = await _bankDao.listQuestionAxisLinks();
    final linksByQuestion = <String, List<Map<String, Object?>>>{};
    for (final link in links) {
      final qid = (link['question_id'] as String?) ?? '';
      if (qid.isEmpty) continue;
      linksByQuestion
          .putIfAbsent(qid, () => <Map<String, Object?>>[])
          .add(link);
    }

    final candidates = <Map<String, Object?>>[];
    for (final row in questions) {
      final questionId = (row['question_id'] as String?) ?? '';
      if (questionId.isEmpty) continue;
      final rowLinks = linksByQuestion[questionId];
      if (rowLinks == null || rowLinks.isEmpty) continue;
      if (!_isQuestionContractValid(row)) continue;

      final skillKeys = _extractSkillKeys(row);
      if (skillKeys.isEmpty) continue;
      final isLeak = _asInt(row['is_leak']) == 1;

      if (mode == BankExamModes.leaks && !isLeak) continue;
      if (mode == BankExamModes.skillSingle &&
          (skillKey == null || !skillKeys.contains(skillKey))) {
        continue;
      }

      candidates.add({'question': row, 'skill_keys': skillKeys});
    }

    candidates.sort((a, b) {
      final qa = a['question'] as Map<String, Object?>;
      final qb = b['question'] as Map<String, Object?>;
      final aHigh = _asInt(qa['is_high_frequency']);
      final bHigh = _asInt(qb['is_high_frequency']);
      if (aHigh != bHigh) return bHigh.compareTo(aHigh);
      final aExp = _asInt(qa['exposure_count']);
      final bExp = _asInt(qb['exposure_count']);
      if (aExp != bExp) return aExp.compareTo(bExp);
      return ((qa['question_id'] as String?) ?? '').compareTo(
        (qb['question_id'] as String?) ?? '',
      );
    });

    return candidates
        .map(
          (c) =>
              ((c['question'] as Map<String, Object?>)['question_id']
                  as String?) ??
              '',
        )
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
  }

  bool _isQuestionContractValid(Map<String, Object?> row) {
    final prompt = (row['prompt'] as String?)?.trim() ?? '';
    if (prompt.isEmpty) return false;
    final choices = _decodeChoices((row['choices_json'] as String?) ?? '[]');
    if (choices.length != 4) return false;
    final correctIndex = _asInt(row['correct_index']);
    if (correctIndex < 0 || correctIndex >= 4) return false;
    return true;
  }

  BankExamQuestionLite _mapQuestion(Map<String, Object?> row) {
    final questionId = (row['question_id'] as String?) ?? '';
    return BankExamQuestionLite(
      questionId: questionId,
      prompt: (row['prompt'] as String?) ?? '',
      choices: _decodeChoices((row['choices_json'] as String?) ?? '[]'),
      correctIndex: _asInt(row['correct_index']),
      skills: _extractSkillKeys(row),
      isLeak: _asInt(row['is_leak']) == 1,
      figureUrl: (row['figure_url'] as String?)?.trim(),
      figureAlt: (row['figure_alt'] as String?)?.trim(),
    );
  }

  BankExamSessionLite _mapSession(Map<String, Object?> row) {
    final questions = _decodeStringList(
      (row['question_ids_json'] as String?) ?? '[]',
    );
    final answers = _decodeAnswers((row['answers_json'] as String?) ?? '[]');
    return BankExamSessionLite(
      sessionId: (row['session_id'] as String?) ?? '',
      mode: (row['mode'] as String?) ?? BankExamModes.skillsAll,
      skillKey: (row['skill_key'] as String?)?.trim().isEmpty ?? true
          ? null
          : (row['skill_key'] as String?)?.trim(),
      status: (row['status'] as String?) ?? 'active',
      questionIds: questions,
      answers: answers,
      currentIndex: _asInt(row['current_index']),
      startedAt: (row['started_at'] as String?) ?? '',
      updatedAt: (row['updated_at'] as String?) ?? '',
      completedAt: (row['completed_at'] as String?)?.trim().isEmpty ?? true
          ? null
          : (row['completed_at'] as String?)?.trim(),
      summaryJson: (row['summary_json'] as String?) ?? '{}',
    );
  }

  Future<void> _reflectAttemptToFoundationAxes({
    required String questionId,
    required bool isCorrect,
    required String nowIso,
  }) async {
    final links = await _bankDao.getLinksByQuestionId(questionId);
    final touchedEngineIds = <String>{};
    for (final link in links) {
      final engineId = (link['engine_id'] as String?) ?? '';
      final axisId = (link['axis_id'] as String?) ?? '';
      if (engineId.isEmpty || axisId.isEmpty) continue;
      touchedEngineIds.add(engineId);
      await _applyFoundationAxisImpact(
        engineId: engineId,
        axisId: axisId,
        isCorrect: isCorrect,
        nowIso: nowIso,
      );
    }

    for (final engineId in touchedEngineIds) {
      await _recomputeFoundationEngineState(engineId);
    }
  }

  Future<void> _applyFoundationAxisImpact({
    required String engineId,
    required String axisId,
    required bool isCorrect,
    required String nowIso,
  }) async {
    final current = await _foundationDao.getAxisState(
      engineId: engineId,
      axisId: axisId,
    );
    final prevAttempts = _asInt(current?['total_attempts']);
    final prevCorrect = _asInt(current?['correct_attempts']);
    final prevAvg = _asInt(current?['avg_time_ms']);
    final prevDifficulty = _asInt(current?['difficulty_level'], fallback: 3);

    final attempts = prevAttempts + 1;
    final correct = prevCorrect + (isCorrect ? 1 : 0);
    final avgTime = attempts <= 1
        ? _defaultTimeMs
        : (prevAvg + ((_defaultTimeMs - prevAvg) / attempts)).round();
    final accuracyPct = attempts == 0 ? 0.0 : (correct / attempts) * 100;
    final speedPct = (30000 / (avgTime <= 0 ? 1 : avgTime)) * 100;
    final mastery = _clamp(
      (accuracyPct * 0.8 + speedPct * 0.2).round(),
      0,
      100,
    );
    final isMastered =
        attempts >= minAttemptsForClassification &&
        mastery >= masteredThresholdPct;
    final difficulty = mastery >= masteredThresholdPct
        ? _clamp(prevDifficulty - 1, 1, 5)
        : (mastery < hardThresholdPct
              ? _clamp(prevDifficulty + 1, 1, 5)
              : prevDifficulty);

    await _foundationDao.upsertAxisState({
      'axis_id': axisId,
      'engine_id': engineId,
      'mastery_score': mastery,
      'stability_days': isMastered ? 1 : 0,
      'difficulty_level': difficulty,
      'total_attempts': attempts,
      'correct_attempts': correct,
      'avg_time_ms': avgTime,
      'last_practiced_at': nowIso,
      'last_mastered_at': isMastered ? nowIso : null,
      'is_mastered': isMastered ? 1 : 0,
    });
  }

  Future<void> _recomputeFoundationEngineState(String engineId) async {
    final states = await _foundationDao.listAxisStatesByEngine(engineId);
    if (states.isEmpty) return;
    var mastered = 0;
    var masterySum = 0;
    for (final row in states) {
      masterySum += _asInt(row['mastery_score']);
      if (_asInt(row['is_mastered']) == 1) mastered++;
    }
    final avgMastery = (masterySum / states.length).round();
    await _foundationDao.upsertEngineState({
      'engine_id': engineId,
      'mastery_score': avgMastery,
      'axes_mastered': mastered,
      'axes_total': states.length,
      'is_mastered': mastered >= states.length && states.isNotEmpty ? 1 : 0,
    });
  }

  Future<BankExamReportLite> _buildReport({
    required String sessionId,
    required String mode,
    required String? skillKey,
    required List<String> questionIds,
    required List<BankExamAnswerLite> answers,
  }) async {
    final answerByQuestion = <String, BankExamAnswerLite>{
      for (final answer in answers) answer.questionId: answer,
    };
    final answeredQuestions = answerByQuestion.values.toList(growable: false);
    final total = questionIds.length;
    final answered = answeredQuestions.length;
    final correct = answeredQuestions.where((a) => a.isCorrect).length;
    final accuracy = answered == 0 ? 0 : ((correct / answered) * 100).round();

    final skillAgg = <String, Map<String, int>>{};
    final axisAgg = <String, Map<String, int>>{};
    for (final qid in questionIds) {
      final answer = answerByQuestion[qid];
      if (answer == null) continue;
      final row = await _questionsDao.getById(qid);
      if (row == null) continue;
      final skills = _extractSkillKeys(row);
      for (final skill in skills) {
        final current = skillAgg.putIfAbsent(
          skill,
          () => <String, int>{'attempts': 0, 'correct': 0},
        );
        current['attempts'] = (current['attempts'] ?? 0) + 1;
        if (answer.isCorrect) {
          current['correct'] = (current['correct'] ?? 0) + 1;
        }
      }

      final links = await _bankDao.getLinksByQuestionId(qid);
      for (final link in links) {
        final engineId = (link['engine_id'] as String?) ?? '';
        final axisId = (link['axis_id'] as String?) ?? '';
        if (engineId.isEmpty || axisId.isEmpty) continue;
        final key = '$engineId::$axisId';
        final current = axisAgg.putIfAbsent(
          key,
          () => <String, int>{'attempts': 0, 'correct': 0},
        );
        current['attempts'] = (current['attempts'] ?? 0) + 1;
        if (answer.isCorrect) {
          current['correct'] = (current['correct'] ?? 0) + 1;
        }
      }
    }

    final masteredAxes = <String>[];
    final hardAxes = <String>[];
    final weakAxes = <String>[];
    final insufficientAxes = <String>[];
    for (final entry in axisAgg.entries) {
      final attempts = entry.value['attempts'] ?? 0;
      final correctAnswers = entry.value['correct'] ?? 0;
      final mastery = attempts == 0
          ? 0
          : ((correctAnswers / attempts) * 100).round();
      final label = classifyAxisLabel(attempts: attempts, mastery: mastery);
      switch (label) {
        case 'mastered':
          masteredAxes.add(entry.key);
          break;
        case 'hard':
          hardAxes.add(entry.key);
          break;
        case 'weak':
          weakAxes.add(entry.key);
          break;
        default:
          insufficientAxes.add(entry.key);
      }
    }
    masteredAxes.sort();
    hardAxes.sort();
    weakAxes.sort();
    insufficientAxes.sort();

    final skillBreakdown = <Map<String, Object?>>[];
    for (final def in kBankSkills) {
      final agg = skillAgg[def.key];
      final attempts = agg?['attempts'] ?? 0;
      final good = agg?['correct'] ?? 0;
      final pct = attempts == 0 ? 0 : ((good / attempts) * 100).round();
      skillBreakdown.add({
        'skill_key': def.key,
        'skill_label': def.labelAr,
        'attempts': attempts,
        'correct': good,
        'accuracy_pct': pct,
      });
    }

    final summary = <String, Object?>{
      'mode': mode,
      'skill_key': skillKey,
      'skill_label': _modeLabel(mode: mode, skillKey: skillKey),
      'total_questions': total,
      'answered_questions': answered,
      'correct_answers': correct,
      'accuracy_pct': accuracy,
      'mastered_axes': masteredAxes,
      'hard_axes': hardAxes,
      'weak_axes': weakAxes,
      'insufficient_axes': insufficientAxes,
      'skill_breakdown': skillBreakdown,
      'min_attempts_for_classification': minAttemptsForClassification,
    };
    final summaryJson = jsonEncode(summary);

    return BankExamReportLite(
      sessionId: sessionId,
      mode: mode,
      skillLabel: _modeLabel(mode: mode, skillKey: skillKey),
      totalQuestions: total,
      answeredQuestions: answered,
      correctAnswers: correct,
      accuracyPct: accuracy,
      masteredAxes: masteredAxes,
      hardAxes: hardAxes,
      weakAxes: weakAxes,
      insufficientAxes: insufficientAxes,
      skillBreakdown: skillBreakdown,
      summaryJson: summaryJson,
    );
  }

  BankExamReportLite _reportFromSummary({
    required String sessionId,
    required String mode,
    required String? skillKey,
    required String summaryJson,
  }) {
    final parsed = jsonDecode(summaryJson);
    if (parsed is! Map<String, dynamic>) {
      return BankExamReportLite(
        sessionId: sessionId,
        mode: mode,
        skillLabel: _modeLabel(mode: mode, skillKey: skillKey),
        totalQuestions: 0,
        answeredQuestions: 0,
        correctAnswers: 0,
        accuracyPct: 0,
        masteredAxes: const <String>[],
        hardAxes: const <String>[],
        weakAxes: const <String>[],
        insufficientAxes: const <String>[],
        skillBreakdown: const <Map<String, Object?>>[],
        summaryJson: summaryJson,
      );
    }
    return BankExamReportLite(
      sessionId: sessionId,
      mode: (parsed['mode'] as String?) ?? mode,
      skillLabel:
          (parsed['skill_label'] as String?) ??
          _modeLabel(mode: mode, skillKey: skillKey),
      totalQuestions: _asInt(parsed['total_questions']),
      answeredQuestions: _asInt(parsed['answered_questions']),
      correctAnswers: _asInt(parsed['correct_answers']),
      accuracyPct: _asInt(parsed['accuracy_pct']),
      masteredAxes: _decodeStringList(
        jsonEncode(parsed['mastered_axes'] ?? const []),
      ),
      hardAxes: _decodeStringList(jsonEncode(parsed['hard_axes'] ?? const [])),
      weakAxes: _decodeStringList(jsonEncode(parsed['weak_axes'] ?? const [])),
      insufficientAxes: _decodeStringList(
        jsonEncode(parsed['insufficient_axes'] ?? const []),
      ),
      skillBreakdown:
          ((parsed['skill_breakdown'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, Object?>.from(e))
              .toList(growable: false),
      summaryJson: summaryJson,
    );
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

  static String _modeLabel({required String mode, String? skillKey}) {
    switch (mode) {
      case BankExamModes.skillsAll:
        return 'اختبار شامل للمهارات';
      case BankExamModes.skillSingle:
        return 'اختبار مهارة: ${_skillLabel(skillKey)}';
      case BankExamModes.leaks:
        return 'اختبار التسريبات';
      default:
        return 'اختبار بنك';
    }
  }

  static String _skillLabel(String? key) {
    for (final skill in kBankSkills) {
      if (skill.key == key) return skill.labelAr;
    }
    return 'غير محددة';
  }

  static List<String> _extractSkillKeys(Map<String, Object?> row) {
    final rawType = ((row['type'] as String?) ?? '').trim();
    final tagPayload = (row['skill_tags_json'] as String?) ?? '[]';
    final tags = _decodeStringList(
      tagPayload,
    ).map((e) => e.trim()).where((e) => e.isNotEmpty).toList(growable: false);
    return BankSkillMatcher.extractSkillKeys(tags: tags, rawType: rawType);
  }

  static List<String> _decodeChoices(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! List) return const <String>[];
      return decoded.map((e) => '$e').toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  static List<String> _decodeStringList(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! List) return const <String>[];
      return decoded
          .map((e) => '$e')
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  static List<BankExamAnswerLite> _decodeAnswers(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! List) return const <BankExamAnswerLite>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (a) => BankExamAnswerLite(
              questionId: (a['question_id'] as String?) ?? '',
              chosenIndex: _asInt(a['chosen_index']),
              isCorrect: _asInt(a['is_correct']) == 1,
              answeredAt: (a['answered_at'] as String?) ?? '',
            ),
          )
          .where((a) => a.questionId.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <BankExamAnswerLite>[];
    }
  }

  static List<Map<String, Object?>> _answersToJson(
    List<BankExamAnswerLite> answers,
  ) {
    return answers
        .map(
          (a) => <String, Object?>{
            'question_id': a.questionId,
            'chosen_index': a.chosenIndex,
            'is_correct': a.isCorrect ? 1 : 0,
            'answered_at': a.answeredAt,
          },
        )
        .toList(growable: false);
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

  static void _validateMode(String mode, String? skillKey) {
    final ok =
        mode == BankExamModes.skillsAll ||
        mode == BankExamModes.skillSingle ||
        mode == BankExamModes.leaks;
    if (!ok) {
      throw ArgumentError('وضع البنك غير صالح.');
    }
    if (mode == BankExamModes.skillSingle) {
      final validSkill = kBankSkills.any((skill) => skill.key == skillKey);
      if (!validSkill) {
        throw ArgumentError('يجب اختيار مهارة صالحة.');
      }
    }
  }
}
