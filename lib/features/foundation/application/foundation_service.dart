import 'dart:convert';

import '../../../data/local/dao/foundation_dao.dart';
import '../../bank/application/bank_axis_service.dart';
import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generator_contract.dart';
import '../domain/foundation_models.dart';
import '../domain/foundation_registry.dart';

typedef NowProvider = DateTime Function();

class FoundationService {
  FoundationService(
    this._dao, {
    NowProvider? nowProvider,
    BankAxisService? bankAxisService,
  }) : _nowProvider = nowProvider ?? DateTime.now,
       _bankAxisService = bankAxisService;

  final FoundationDao _dao;
  final NowProvider _nowProvider;
  final BankAxisService? _bankAxisService;
  int _uidCounter = 0;

  DateTime _now([DateTime? now]) => now ?? _nowProvider();

  Future<void> ensureSeedFoundation() async {
    final now = _now().toUtc().toIso8601String();

    final engines = getAllFoundationEngines();
    for (final engine in engines) {
      await _dao.upsertEngine({
        'engine_id': engine.engineId,
        'title_ar': engine.titleAr,
        'description_ar': engine.descriptionAr,
        'version': engine.version,
        'ordering': engine.ordering,
        'section': engine.section,
        'is_active': 1,
        'updated_at': now,
      });

      final axes = getFoundationAxes(engine.engineId);
      final states = await _dao.listAxisStatesByEngine(engine.engineId);
      final existingAxisIds = states
          .map((row) => row['axis_id'] as String?)
          .whereType<String>()
          .toSet();
      final missingAxisStates = <Map<String, Object?>>[];

      for (final axis in axes) {
        await _dao.upsertAxis({
          'axis_id': axis.axisId,
          'engine_id': axis.engineId,
          'title_ar': axis.titleAr,
          'description_ar': axis.descriptionAr,
          'ordering': axis.ordering,
          'kpi_label_ar': axis.kpiLabelAr,
          'updated_at': now,
        });

        if (!existingAxisIds.contains(axis.axisId)) {
          missingAxisStates.add({
            'axis_id': axis.axisId,
            'engine_id': axis.engineId,
            'mastery_score': 0,
            'stability_days': 0,
            'difficulty_level': 3,
            'total_attempts': 0,
            'correct_attempts': 0,
            'avg_time_ms': 0,
            'last_practiced_at': null,
            'last_mastered_at': null,
            'is_mastered': 0,
          });
        }
      }
      if (missingAxisStates.isNotEmpty) {
        await _dao.upsertAxisStatesBatch(missingAxisStates);
      }
      await recomputeEngineState(engine.engineId);
    }
  }

  Future<FoundationSessionLite> startSession({
    required String engineId,
    required String axisId,
    int targetQuestions = 10,
    int? seed,
    DateTime? now,
  }) async {
    final ts = _now(now).toUtc().toIso8601String();
    final sessionId = _uid('f-sess', now: now);
    final resolvedSeed = seed ?? _seedFromNow(now);
    await _dao.upsertSession({
      'session_id': sessionId,
      'engine_id': engineId,
      'axis_id': axisId,
      'mode': 'free',
      'policy': null,
      'seed': resolvedSeed,
      'step_index': 0,
      'started_at': ts,
      'ended_at': null,
      'status': 'active',
      'plan_id': null,
      'block_id': null,
      'target_questions': targetQuestions,
      'completed_questions': 0,
    });

    return FoundationSessionLite(
      sessionId: sessionId,
      engineId: engineId,
      axisId: axisId,
      stepIndex: 0,
      status: 'active',
    );
  }

  Future<FoundationSessionLite> startSessionForPolicy({
    required String engineId,
    required String policy,
    int targetQuestions = 10,
    int? seed,
    DateTime? now,
  }) async {
    final axisId = await selectAxisForPolicy(
      engineId: engineId,
      policy: policy,
    );
    return startSession(
      engineId: engineId,
      axisId: axisId,
      targetQuestions: targetQuestions,
      seed: seed,
      now: now,
    );
  }

  Future<String> selectAxisForPolicy({
    required String engineId,
    required String policy,
  }) async {
    final axes = getFoundationAxes(engineId);
    if (axes.isEmpty) {
      throw StateError('No axes found for engine: $engineId');
    }
    final states = await _dao.listAxisStatesByEngine(engineId);
    final stateByAxis = <String, Map<String, Object?>>{};
    for (final row in states) {
      final axisId = row['axis_id'] as String?;
      if (axisId != null) {
        stateByAxis[axisId] = row;
      }
    }

    final scored = axes
        .map((axis) {
          final row = stateByAxis[axis.axisId] ?? const <String, Object?>{};
          final attempts = _asInt(row['total_attempts']);
          final mastery = _asInt(row['mastery_score']);
          final difficulty = _asInt(row['difficulty_level']);
          final score = switch (policy) {
            'new' => (100000 - attempts * 100) - axis.ordering,
            'review' => (100000 - mastery * 100) - axis.ordering,
            'hard' =>
              (difficulty * 1000 + (100 - mastery) * 10) - axis.ordering,
            _ => (100000 - attempts * 100) - axis.ordering,
          };
          return (axisId: axis.axisId, score: score);
        })
        .toList(growable: false);

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.first.axisId;
  }

  Future<FoundationGeneratedItem> getOrCreateCurrentItem(
    String sessionId,
  ) async {
    final session = await _dao.getSession(sessionId);
    if (session == null) throw StateError('Session not found: $sessionId');

    if ((session['status'] as String?) == 'completed') {
      throw StateError('Session already completed: $sessionId');
    }

    final engineId = session['engine_id'] as String;
    final axisId = session['axis_id'] as String;
    final seed = _asInt(session['seed']);
    final stepIndex = _asInt(session['step_index']);

    final existing = await _dao.getSessionItem(
      sessionId: sessionId,
      stepIndex: stepIndex,
    );
    if (existing != null) {
      final decoded = jsonDecode(existing['item_json'] as String);
      return FoundationGeneratedItem.fromMap(
        Map<String, Object?>.from(decoded as Map),
      );
    }

    final adapter = getFoundationEngineAdapter(engineId);
    if (adapter == null) {
      throw StateError('No adapter found for engine: $engineId');
    }

    final item = adapter.generateItem(
      FoundationGenerationContext(
        engineId: engineId,
        axisId: axisId,
        seed: seed,
        stepIndex: stepIndex,
      ),
    );
    assertGeneratorContract(item);
    await _dao.upsertSessionItem({
      'session_id': sessionId,
      'step_index': stepIndex,
      'item_id': item.itemId,
      'item_json': jsonEncode(item.toMap()),
      'created_at': _now().toUtc().toIso8601String(),
    });
    return item;
  }

  Future<FoundationGeneratedItem> generateCurrentItem(String sessionId) {
    return getOrCreateCurrentItem(sessionId);
  }

  Future<FoundationSessionProgressLite> getSessionProgress(
    String sessionId,
  ) async {
    final session = await _dao.getSession(sessionId);
    if (session == null) throw StateError('Session not found: $sessionId');
    return FoundationSessionProgressLite(
      sessionId: sessionId,
      status: (session['status'] as String?) ?? 'active',
      completedQuestions: _asInt(session['completed_questions']),
      targetQuestions: _asInt(session['target_questions']),
    );
  }

  Future<FoundationSessionSummaryLite> getSessionSummary(
    String sessionId,
  ) async {
    final rows = await _dao.listAttemptsBySessionId(sessionId);
    final attempts = rows.length;
    var correct = 0;
    for (final row in rows) {
      if (_asInt(row['is_correct']) == 1) correct++;
    }
    final accuracy = attempts == 0 ? 0 : ((correct / attempts) * 100).round();
    return FoundationSessionSummaryLite(
      sessionId: sessionId,
      attempts: attempts,
      correct: correct,
      accuracyPct: accuracy,
    );
  }

  Future<FoundationAxisStateLite> recordAttemptForCurrentItem({
    required String sessionId,
    required int chosenIndex,
    required int timeMs,
    DateTime? now,
  }) async {
    final item = await getOrCreateCurrentItem(sessionId);
    return recordAttempt(
      sessionId: sessionId,
      chosenIndex: chosenIndex,
      correctIndex: item.correctIndex,
      timeMs: timeMs,
      templateId: item.templateId,
      paramsJson: jsonEncode(item.toMap()),
      difficulty: item.difficulty,
      errorCode: chosenIndex == item.correctIndex ? null : 'MCQ_WRONG_CHOICE',
      now: now,
    );
  }

  Future<FoundationAxisStateLite> recordAttempt({
    required String sessionId,
    required int chosenIndex,
    required int correctIndex,
    required int timeMs,
    String templateId = 'template-1',
    String paramsJson = '{}',
    int difficulty = 3,
    String? errorCode,
    DateTime? now,
  }) async {
    if (timeMs <= 0) {
      throw ArgumentError('timeMs must be a positive integer');
    }
    final session = await _dao.getSession(sessionId);
    if (session == null) throw StateError('Session not found: $sessionId');

    final engineId = session['engine_id'] as String;
    final axisId = session['axis_id'] as String;
    final state =
        await _dao.getAxisState(engineId: engineId, axisId: axisId) ??
        {
          'axis_id': axisId,
          'engine_id': engineId,
          'mastery_score': 0,
          'stability_days': 0,
          'difficulty_level': 3,
          'total_attempts': 0,
          'correct_attempts': 0,
          'avg_time_ms': 0,
          'last_practiced_at': null,
          'last_mastered_at': null,
          'is_mastered': 0,
        };

    final isCorrect = chosenIndex == correctIndex;
    final totalAttempts = _asInt(state['total_attempts']) + 1;
    final correctAttempts =
        _asInt(state['correct_attempts']) + (isCorrect ? 1 : 0);
    final prevAvg = _asInt(state['avg_time_ms']);
    final nextAvg = totalAttempts <= 1
        ? timeMs
        : (prevAvg + ((timeMs - prevAvg) / totalAttempts)).round();
    final accuracyPct = ((correctAttempts / totalAttempts) * 100).round();
    final speedPct = (30000 / (nextAvg <= 0 ? 1 : nextAvg) * 100).round();
    final mastery = _clamp(
      (accuracyPct * 0.7 + speedPct * 0.3).round(),
      0,
      100,
    );
    final mastered = mastery >= 85;
    final ts = _now(now).toUtc().toIso8601String();

    await _dao.insertAttempt({
      'attempt_id': _uid('f-att', now: now),
      'timestamp_iso': ts,
      'engine_id': engineId,
      'axis_id': axisId,
      'session_id': sessionId,
      'template_id': templateId,
      'params_json': paramsJson,
      'chosen_index': chosenIndex,
      'correct_index': correctIndex,
      'is_correct': isCorrect ? 1 : 0,
      'time_ms': timeMs,
      'difficulty': difficulty,
      'error_code': isCorrect ? null : errorCode ?? 'ERR',
      'scratch_text': null,
      'source': 'foundation',
      'plan_id': null,
      'block_id': null,
    });

    final nextDifficulty = await _deriveNextDifficulty(
      engineId: engineId,
      axisId: axisId,
      baselineDifficulty: _clamp(_asInt(state['difficulty_level']), 1, 5),
    );

    await _dao.upsertAxisState({
      'axis_id': axisId,
      'engine_id': engineId,
      'mastery_score': mastery,
      'stability_days': mastered ? 1 : 0,
      'difficulty_level': nextDifficulty,
      'total_attempts': totalAttempts,
      'correct_attempts': correctAttempts,
      'avg_time_ms': nextAvg,
      'last_practiced_at': ts,
      'last_mastered_at': mastered ? ts : null,
      'is_mastered': mastered ? 1 : 0,
    });

    final bankAxisService = _bankAxisService;
    if (bankAxisService != null) {
      // Keep core foundation session flow resilient if bank sync is unavailable.
      try {
        await bankAxisService.recordAxisAttempt(
          engineId: engineId,
          axisId: axisId,
          isCorrect: isCorrect,
          timeMs: timeMs,
          now: now,
        );
      } catch (_) {}
    }

    final nextStep = _asInt(session['step_index']) + 1;
    final completed = _asInt(session['completed_questions']) + 1;
    final target = _asInt(session['target_questions']);
    final done = target > 0 && completed >= target;
    await _dao.updateSession(sessionId, {
      'step_index': nextStep,
      'completed_questions': completed,
      'status': done ? 'completed' : 'active',
      'ended_at': done ? ts : null,
    });

    await recomputeEngineState(engineId);

    return FoundationAxisStateLite(
      engineId: engineId,
      axisId: axisId,
      masteryScore: mastery,
      totalAttempts: totalAttempts,
      correctAttempts: correctAttempts,
      isMastered: mastered,
    );
  }

  Future<int> _deriveNextDifficulty({
    required String engineId,
    required String axisId,
    required int baselineDifficulty,
  }) async {
    final recent = await _dao.listRecentAttemptsByAxis(
      engineId: engineId,
      axisId: axisId,
      limit: 2,
    );
    if (recent.length < 2) return baselineDifficulty;

    final allCorrect = recent.every((row) => _asInt(row['is_correct']) == 1);
    if (allCorrect) return _clamp(baselineDifficulty - 1, 1, 5);

    final allWrong = recent.every((row) => _asInt(row['is_correct']) == 0);
    if (allWrong) return _clamp(baselineDifficulty + 1, 1, 5);

    return baselineDifficulty;
  }

  Future<FoundationEngineStateLite> recomputeEngineState(
    String engineId,
  ) async {
    final rows = await _dao.listAxisStatesByEngine(engineId);
    if (rows.isEmpty) {
      final empty = FoundationEngineStateLite(
        engineId: engineId,
        masteryScore: 0,
        axesMastered: 0,
        axesTotal: 0,
        isMastered: false,
      );
      await _dao.upsertEngineState({
        'engine_id': engineId,
        'mastery_score': 0,
        'axes_mastered': 0,
        'axes_total': 0,
        'is_mastered': 0,
      });
      return empty;
    }

    final total = rows.length;
    var sum = 0;
    var mastered = 0;
    for (final r in rows) {
      sum += _asInt(r['mastery_score']);
      if (_asInt(r['is_mastered']) == 1) mastered++;
    }
    final avg = (sum / total).round();
    final isMastered = mastered == total && total > 0;

    await _dao.upsertEngineState({
      'engine_id': engineId,
      'mastery_score': avg,
      'axes_mastered': mastered,
      'axes_total': total,
      'is_mastered': isMastered ? 1 : 0,
    });

    return FoundationEngineStateLite(
      engineId: engineId,
      masteryScore: avg,
      axesMastered: mastered,
      axesTotal: total,
      isMastered: isMastered,
    );
  }

  Future<FoundationEngineStateLite?> getEngineState(String engineId) async {
    final row = await _dao.getEngineState(engineId);
    if (row == null) return null;
    return FoundationEngineStateLite(
      engineId: row['engine_id'] as String,
      masteryScore: _asInt(row['mastery_score']),
      axesMastered: _asInt(row['axes_mastered']),
      axesTotal: _asInt(row['axes_total']),
      isMastered: _asInt(row['is_mastered']) == 1,
    );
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

  String _uid(String prefix, {DateTime? now}) {
    final micros = _now(now).microsecondsSinceEpoch;
    final sequence = _uidCounter++;
    return '$prefix-$micros-$sequence';
  }

  int _seedFromNow(DateTime? now) {
    final ts = _now(now).toUtc().microsecondsSinceEpoch;
    return ts & 0x7fffffff;
  }
}
