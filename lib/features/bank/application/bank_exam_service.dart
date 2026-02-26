import 'dart:convert';

import '../../../data/local/dao/bank_attempts_dao.dart';
import '../../../data/local/dao/bank_exam_dao.dart';
import '../../../data/local/dao/bank_questions_dao.dart';
import '../domain/bank_exam_models.dart';
import 'bank_progress_service.dart';

class BankExamService {
  BankExamService({
    required BankExamDao bankExamDao,
    required BankQuestionsDao bankQuestionsDao,
    required BankAttemptsDao bankAttemptsDao,
    required BankProgressService bankProgressService,
  }) : _bankExamDao = bankExamDao,
       _bankQuestionsDao = bankQuestionsDao,
       _bankAttemptsDao = bankAttemptsDao,
       _bankProgressService = bankProgressService;

  static const int minAttemptsForClassification = 2;
  static const int hardThresholdPct = 40;
  static const int masteredThresholdPct = 80;
  static const int _defaultTimeMs = 30000;

  final BankExamDao _bankExamDao;
  final BankQuestionsDao _bankQuestionsDao;
  final BankAttemptsDao _bankAttemptsDao;
  final BankProgressService _bankProgressService;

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
        'source': 'bank_v2',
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
      'source': 'bank_v2',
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
        'source': 'bank_v2',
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
      'source': 'bank_v2',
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
      'source': 'bank_v2',
    });
  }

  Future<BankExamQuestionLite?> getCurrentQuestion(String sessionId) async {
    final session = await getSession(sessionId);
    if (session == null || !session.isActive) return null;
    if (session.currentIndex >= session.questionIds.length) return null;
    final qid = session.questionIds[session.currentIndex];
    final row = await _bankQuestionsDao.getById(qid);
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
    final q = await _bankQuestionsDao.getById(qid);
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

    await _bankAttemptsDao.insert({
      'attempt_id': _uid('bank-att'),
      'session_id': sessionId,
      'question_id': question.questionId,
      'skill_key': question.skillKey,
      'difficulty_level': question.difficultyLevel,
      'chosen_index': chosenIndex,
      'correct_index': question.correctIndex,
      'is_correct': isCorrect ? 1 : 0,
      'time_ms': _defaultTimeMs,
      'timestamp': iso,
    });

    final nextExposure = _asInt(q['exposure_count']) + 1;
    final prevAvg = _asInt(q['avg_time_ms']);
    final nextAvg = nextExposure <= 1
        ? _defaultTimeMs
        : (prevAvg + ((_defaultTimeMs - prevAvg) / nextExposure)).round();
    await _bankQuestionsDao.updateProgress(
      questionId: question.questionId,
      nextExposureCount: nextExposure,
      nextAvgTimeMs: nextAvg,
    );

    await _bankProgressService.recordAttempt(
      skillKey: question.skillKey,
      isCorrect: isCorrect,
      timeMs: _defaultTimeMs,
      difficultyLevel: question.difficultyLevel,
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
      'source': 'bank_v2',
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
      'source': 'bank_v2',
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

  Future<List<String>> _pickSessionQuestionIds({
    required String mode,
    String? skillKey,
  }) async {
    final questions = await _bankQuestionsDao.listAllActive();

    final candidates = <Map<String, Object?>>[];
    for (final row in questions) {
      final questionId = (row['question_id'] as String?) ?? '';
      if (questionId.isEmpty) continue;
      if (!_isQuestionContractValid(row)) continue;

      final rowSkillKey = _extractSkillKey(row);
      if (rowSkillKey == null) continue;
      final isLeak = _asInt(row['is_leak']) == 1;

      if (mode == BankExamModes.leaks && !isLeak) continue;
      if (mode == BankExamModes.skillSingle && rowSkillKey != skillKey) {
        continue;
      }

      candidates.add(row);
    }

    candidates.sort((a, b) {
      final aHigh = _asInt(a['is_high_frequency']);
      final bHigh = _asInt(b['is_high_frequency']);
      if (aHigh != bHigh) return bHigh.compareTo(aHigh);
      final aExp = _asInt(a['exposure_count']);
      final bExp = _asInt(b['exposure_count']);
      if (aExp != bExp) return aExp.compareTo(bExp);
      return ((a['question_id'] as String?) ?? '').compareTo(
        (b['question_id'] as String?) ?? '',
      );
    });

    return candidates
        .map((row) => (row['question_id'] as String?) ?? '')
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
  }

  bool _isQuestionContractValid(Map<String, Object?> row) {
    final image = (row['image_asset_path'] as String?)?.trim() ?? '';
    if (image.isEmpty || !image.toLowerCase().endsWith('.png')) return false;
    final choices = _decodeChoices((row['choices_json'] as String?) ?? '[]');
    if (choices.length != 4) return false;
    final correctIndex = _asInt(row['correct_index']);
    if (correctIndex < 0 || correctIndex >= 4) return false;
    final difficulty = _asInt(row['difficulty_level']);
    if (difficulty < 1 || difficulty > 5) return false;
    return _extractSkillKey(row) != null;
  }

  BankExamQuestionLite _mapQuestion(Map<String, Object?> row) {
    final skillKey = _extractSkillKey(row) ?? kBankSkills.first.key;
    return BankExamQuestionLite(
      questionId: (row['question_id'] as String?) ?? '',
      imageAssetPath: (row['image_asset_path'] as String?) ?? '',
      choices: _decodeChoices((row['choices_json'] as String?) ?? '[]'),
      correctIndex: _asInt(row['correct_index']),
      skillKey: skillKey,
      difficultyLevel: _asInt(row['difficulty_level'], fallback: 3),
      isLeak: _asInt(row['is_leak']) == 1,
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
    final difficultyAgg = <int, Map<String, int>>{};

    for (final qid in questionIds) {
      final answer = answerByQuestion[qid];
      if (answer == null) continue;
      final row = await _bankQuestionsDao.getById(qid);
      if (row == null) continue;

      final skill = _extractSkillKey(row);
      if (skill != null) {
        final current = skillAgg.putIfAbsent(
          skill,
          () => <String, int>{'attempts': 0, 'correct': 0},
        );
        current['attempts'] = (current['attempts'] ?? 0) + 1;
        if (answer.isCorrect) {
          current['correct'] = (current['correct'] ?? 0) + 1;
        }
      }

      final difficulty = _asInt(row['difficulty_level'], fallback: 3);
      final currentDifficulty = difficultyAgg.putIfAbsent(
        difficulty,
        () => <String, int>{'attempts': 0, 'correct': 0},
      );
      currentDifficulty['attempts'] = (currentDifficulty['attempts'] ?? 0) + 1;
      if (answer.isCorrect) {
        currentDifficulty['correct'] = (currentDifficulty['correct'] ?? 0) + 1;
      }
    }

    final masteredSkills = <String>[];
    final hardSkills = <String>[];
    final weakSkills = <String>[];
    final insufficientSkills = <String>[];
    final skillBreakdown = <Map<String, Object?>>[];

    for (final def in kBankSkills) {
      final agg = skillAgg[def.key];
      final attempts = agg?['attempts'] ?? 0;
      final good = agg?['correct'] ?? 0;
      final pct = attempts == 0 ? 0 : ((good / attempts) * 100).round();
      final label = classifySkillLabel(attempts: attempts, mastery: pct);
      switch (label) {
        case 'mastered':
          masteredSkills.add(def.key);
          break;
        case 'hard':
          hardSkills.add(def.key);
          break;
        case 'weak':
          weakSkills.add(def.key);
          break;
        default:
          insufficientSkills.add(def.key);
      }

      skillBreakdown.add({
        'skill_key': def.key,
        'skill_label': def.labelAr,
        'attempts': attempts,
        'correct': good,
        'accuracy_pct': pct,
        'label': label,
      });
    }

    final difficultyBreakdown = <Map<String, Object?>>[];
    for (var level = 1; level <= 5; level++) {
      final agg = difficultyAgg[level];
      final attempts = agg?['attempts'] ?? 0;
      final good = agg?['correct'] ?? 0;
      final pct = attempts == 0 ? 0 : ((good / attempts) * 100).round();
      difficultyBreakdown.add({
        'difficulty_level': level,
        'attempts': attempts,
        'correct': good,
        'accuracy_pct': pct,
      });
    }

    final studentState = await _bankProgressService.getOrCreateStudentState();
    final bankLevel = (studentState['bank_level'] as String?) ?? 'مبتدئ';
    final progressPct = _asInt(studentState['progress_pct']);
    final masteryScore = _asInt(studentState['mastery_score']);

    final summary = <String, Object?>{
      'mode': mode,
      'skill_key': skillKey,
      'skill_label': _modeLabel(mode: mode, skillKey: skillKey),
      'total_questions': total,
      'answered_questions': answered,
      'correct_answers': correct,
      'accuracy_pct': accuracy,
      'mastered_skills': masteredSkills,
      'hard_skills': hardSkills,
      'weak_skills': weakSkills,
      'insufficient_skills': insufficientSkills,
      'skill_breakdown': skillBreakdown,
      'difficulty_breakdown': difficultyBreakdown,
      'bank_level': bankLevel,
      'progress_pct': progressPct,
      'mastery_score': masteryScore,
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
      masteredSkills: masteredSkills,
      hardSkills: hardSkills,
      weakSkills: weakSkills,
      insufficientSkills: insufficientSkills,
      skillBreakdown: skillBreakdown,
      difficultyBreakdown: difficultyBreakdown,
      bankLevel: bankLevel,
      progressPct: progressPct,
      masteryScore: masteryScore,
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
        masteredSkills: const <String>[],
        hardSkills: const <String>[],
        weakSkills: const <String>[],
        insufficientSkills: const <String>[],
        skillBreakdown: const <Map<String, Object?>>[],
        difficultyBreakdown: const <Map<String, Object?>>[],
        bankLevel: 'مبتدئ',
        progressPct: 0,
        masteryScore: 0,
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
      masteredSkills: _decodeStringList(
        jsonEncode(parsed['mastered_skills'] ?? const []),
      ),
      hardSkills: _decodeStringList(
        jsonEncode(parsed['hard_skills'] ?? const []),
      ),
      weakSkills: _decodeStringList(
        jsonEncode(parsed['weak_skills'] ?? const []),
      ),
      insufficientSkills: _decodeStringList(
        jsonEncode(parsed['insufficient_skills'] ?? const []),
      ),
      skillBreakdown:
          ((parsed['skill_breakdown'] as List<dynamic>?) ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, Object?>.from(e))
              .toList(growable: false),
      difficultyBreakdown:
          ((parsed['difficulty_breakdown'] as List<dynamic>?) ??
                  const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, Object?>.from(e))
              .toList(growable: false),
      bankLevel: (parsed['bank_level'] as String?) ?? 'مبتدئ',
      progressPct: _asInt(parsed['progress_pct']),
      masteryScore: _asInt(parsed['mastery_score']),
      summaryJson: summaryJson,
    );
  }

  static String classifySkillLabel({
    required int attempts,
    required int mastery,
  }) {
    if (attempts < minAttemptsForClassification) return 'insufficient_data';
    if (mastery >= masteredThresholdPct) return 'mastered';
    if (mastery >= hardThresholdPct) return 'hard';
    return 'weak';
  }

  // Kept for compatibility with existing call sites/tests while terminology shifts.
  static String classifyAxisLabel({
    required int attempts,
    required int mastery,
  }) {
    return classifySkillLabel(attempts: attempts, mastery: mastery);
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

  static String? _extractSkillKey(Map<String, Object?> row) {
    final raw = (row['skill_key'] as String?)?.trim() ?? '';
    if (raw.isEmpty) return null;
    final valid = kBankSkills.any((skill) => skill.key == raw);
    return valid ? raw : null;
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
