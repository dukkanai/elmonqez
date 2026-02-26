import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/data/local/dao/foundation_dao.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';
import 'package:flutter_app/features/foundation/application/foundation_service.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late FoundationDao dao;
  late FoundationService service;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();
    dao = FoundationDao(db);
    service = FoundationService(
      dao,
      bankAxisService: BankAxisService(BankDao(db)),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('seed -> session -> attempts update axis and engine state', () async {
    await service.ensureSeedFoundation();

    final session = await service.startSession(
      engineId: kPrimaryFoundationEngineId,
      axisId: 'axis:sop',
      targetQuestions: 3,
      seed: 777,
      now: DateTime.utc(2026, 2, 22, 9),
    );

    final item1 = await service.getOrCreateCurrentItem(session.sessionId);
    final item1Again = await service.getOrCreateCurrentItem(session.sessionId);
    expect(item1.itemId, item1Again.itemId);
    expect(item1.choicesAr.length, 4);

    final first = await service.recordAttemptForCurrentItem(
      sessionId: session.sessionId,
      chosenIndex: item1.correctIndex,
      timeMs: 12000,
      now: DateTime.utc(2026, 2, 22, 9, 10),
    );
    expect(first.totalAttempts, 1);
    expect(first.correctAttempts, 1);

    final second = await service.recordAttemptForCurrentItem(
      sessionId: session.sessionId,
      chosenIndex: (item1.correctIndex + 1) % 4,
      timeMs: 18000,
      now: DateTime.utc(2026, 2, 22, 9, 20),
    );
    expect(second.totalAttempts, 2);
    expect(second.correctAttempts, 1);

    final engine = await service.getEngineState(kPrimaryFoundationEngineId);
    expect(engine, isNotNull);
    expect(engine?.axesTotal, 8);
    expect(engine?.masteryScore, greaterThanOrEqualTo(0));

    final summary = await service.getSessionSummary(session.sessionId);
    expect(summary.attempts, 2);
    expect(summary.correct, 1);
    expect(summary.accuracyPct, 50);

    final item2 = await service.getOrCreateCurrentItem(session.sessionId);
    expect(item2.itemId, isNot(equals(item1.itemId)));
  });

  test('policy selector picks weakest axis for review', () async {
    await service.ensureSeedFoundation();

    // Set all primary-engine axes to strong state first.
    for (final axis in getFoundationAxes(kPrimaryFoundationEngineId)) {
      await dao.upsertAxisState({
        'axis_id': axis.axisId,
        'engine_id': kPrimaryFoundationEngineId,
        'mastery_score': 95,
        'stability_days': 2,
        'difficulty_level': 2,
        'total_attempts': 10,
        'correct_attempts': 9,
        'avg_time_ms': 9000,
        'last_practiced_at': null,
        'last_mastered_at': null,
        'is_mastered': 1,
      });
    }

    await dao.upsertAxisState({
      'axis_id': 'axis:sop',
      'engine_id': kPrimaryFoundationEngineId,
      'mastery_score': 90,
      'stability_days': 2,
      'difficulty_level': 3,
      'total_attempts': 8,
      'correct_attempts': 7,
      'avg_time_ms': 9000,
      'last_practiced_at': null,
      'last_mastered_at': null,
      'is_mastered': 1,
    });
    await dao.upsertAxisState({
      'axis_id': 'axis:big_mul_div',
      'engine_id': kPrimaryFoundationEngineId,
      'mastery_score': 30,
      'stability_days': 0,
      'difficulty_level': 7,
      'total_attempts': 4,
      'correct_attempts': 1,
      'avg_time_ms': 16000,
      'last_practiced_at': null,
      'last_mastered_at': null,
      'is_mastered': 0,
    });
    final axis = await service.selectAxisForPolicy(
      engineId: kPrimaryFoundationEngineId,
      policy: 'review',
    );
    expect(axis, 'axis:big_mul_div');
  });

  test('supports second engine seeding and policy session start', () async {
    await service.ensureSeedFoundation();

    final countingState = await service.getEngineState(
      kCountingTimeAppliedEngineId,
    );
    expect(countingState, isNotNull);
    expect(countingState?.axesTotal, 11);

    final strategyState = await service.getEngineState(
      kStrategyPlaybookEngineId,
    );
    expect(strategyState, isNotNull);
    expect(strategyState?.axesTotal, 6);

    final cyclesState = await service.getEngineState(kCyclesPatternsEngineId);
    expect(cyclesState, isNotNull);
    expect(cyclesState?.axesTotal, 9);

    final quickOpsState = await service.getEngineState(
      kQuickOpsPlaybookEngineId,
    );
    expect(quickOpsState, isNotNull);
    expect(quickOpsState?.axesTotal, 11);

    final equationsState = await service.getEngineState(
      kEquationsAlgebraEngineId,
    );
    expect(equationsState, isNotNull);
    expect(equationsState?.axesTotal, 15);

    final decimalsState = await service.getEngineState(kDecimalsOpsEngineId);
    expect(decimalsState, isNotNull);
    expect(decimalsState?.axesTotal, 11);

    final fractionsState = await service.getEngineState(
      kFractionsPlaybookEngineId,
    );
    expect(fractionsState, isNotNull);
    expect(fractionsState?.axesTotal, 10);

    final rootsState = await service.getEngineState(kRootsRadicalsEngineId);
    expect(rootsState, isNotNull);
    expect(rootsState?.axesTotal, 10);

    final exponentsState = await service.getEngineState(kExponentsEngineId);
    expect(exponentsState, isNotNull);
    expect(exponentsState?.axesTotal, 13);

    final speedState = await service.getEngineState(kSpeedMotionEngineId);
    expect(speedState, isNotNull);
    expect(speedState?.axesTotal, 8);

    final ratiosState = await service.getEngineState(kRatiosPercentsEngineId);
    expect(ratiosState, isNotNull);
    expect(ratiosState?.axesTotal, 10);

    final commerceState = await service.getEngineState(
      kPercentCommerceEngineId,
    );
    expect(commerceState, isNotNull);
    expect(commerceState?.axesTotal, 7);

    final proportionsState = await service.getEngineState(
      kProportionsRatiosEngineId,
    );
    expect(proportionsState, isNotNull);
    expect(proportionsState?.axesTotal, 10);

    final arithmeticState = await service.getEngineState(
      kArithmeticMeanEngineId,
    );
    expect(arithmeticState, isNotNull);
    expect(arithmeticState?.axesTotal, 9);

    final rectangleState = await service.getEngineState(kRectangleEngineId);
    expect(rectangleState, isNotNull);
    expect(rectangleState?.axesTotal, 6);

    final trianglesState = await service.getEngineState(
      kTrianglesGeometryEngineId,
    );
    expect(trianglesState, isNotNull);
    expect(trianglesState?.axesTotal, 12);

    final circleState = await service.getEngineState(kCircleGeometryEngineId);
    expect(circleState, isNotNull);
    expect(circleState?.axesTotal, 8);

    final parallelState = await service.getEngineState(
      kParallelTransversalEngineId,
    );
    expect(parallelState, isNotNull);
    expect(parallelState?.axesTotal, 11);

    final solidsState = await service.getEngineState(kThreeDimSolidsEngineId);
    expect(solidsState, isNotNull);
    expect(solidsState?.axesTotal, 12);

    final geometryState = await service.getEngineState(
      kGeometryDiagramsEngineId,
    );
    expect(geometryState, isNotNull);
    expect(geometryState?.axesTotal, 14);

    final squareState = await service.getEngineState(kSquareRhombusEngineId);
    expect(squareState, isNotNull);
    expect(squareState?.axesTotal, 14);

    final state = await service.getEngineState(kProbabilityStatsEngineId);
    expect(state, isNotNull);
    expect(state?.axesTotal, 9);

    final session = await service.startSessionForPolicy(
      engineId: kProbabilityStatsEngineId,
      policy: 'new',
      targetQuestions: 2,
      seed: 12345,
      now: DateTime.utc(2026, 2, 22, 12),
    );
    expect(session.engineId, kProbabilityStatsEngineId);
    expect(
      getFoundationAxes(
        kProbabilityStatsEngineId,
      ).any((a) => a.axisId == session.axisId),
      isTrue,
    );

    final item = await service.getOrCreateCurrentItem(session.sessionId);
    expect(item.engineId, kProbabilityStatsEngineId);
    expect(item.choicesAr.length, 4);
  });

  test('uses injected clock and keeps generated ids unique', () async {
    final fixedNow = DateTime.utc(2026, 2, 22, 13, 30, 45);
    service = FoundationService(dao, nowProvider: () => fixedNow);
    await service.ensureSeedFoundation();

    final session = await service.startSession(
      engineId: kPrimaryFoundationEngineId,
      axisId: 'axis:sop',
      targetQuestions: 2,
    );
    await service.getOrCreateCurrentItem(session.sessionId);

    final items = await db.raw.query(
      'foundation_session_items',
      where: 'session_id = ?',
      whereArgs: [session.sessionId],
    );
    expect(items, hasLength(1));
    expect(items.first['created_at'], fixedNow.toUtc().toIso8601String());

    await service.recordAttempt(
      sessionId: session.sessionId,
      chosenIndex: 0,
      correctIndex: 0,
      timeMs: 11000,
      now: fixedNow,
    );
    await service.recordAttempt(
      sessionId: session.sessionId,
      chosenIndex: 1,
      correctIndex: 0,
      timeMs: 12000,
      now: fixedNow,
    );

    final attempts = await db.raw.query(
      'foundation_attempts',
      where: 'session_id = ?',
      whereArgs: [session.sessionId],
    );
    expect(attempts, hasLength(2));
    final ids = attempts.map((row) => row['attempt_id']).toSet();
    expect(ids.length, 2);
  });

  test(
    'updates foundation difficulty dynamically and syncs attempts to bank axis state',
    () async {
      await service.ensureSeedFoundation();
      final session = await service.startSession(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:sop',
        targetQuestions: 4,
        seed: 99,
        now: DateTime.utc(2026, 2, 22, 14),
      );

      await service.recordAttempt(
        sessionId: session.sessionId,
        chosenIndex: 1,
        correctIndex: 0,
        timeMs: 16000,
        now: DateTime.utc(2026, 2, 22, 14, 1),
      );
      await service.recordAttempt(
        sessionId: session.sessionId,
        chosenIndex: 1,
        correctIndex: 0,
        timeMs: 17000,
        now: DateTime.utc(2026, 2, 22, 14, 2),
      );

      var stateRows = await db.raw.query(
        'foundation_axis_state',
        where: 'engine_id = ? AND axis_id = ?',
        whereArgs: [kPrimaryFoundationEngineId, 'axis:sop'],
      );
      expect(stateRows, isNotEmpty);
      expect(stateRows.first['difficulty_level'], 4);

      await service.recordAttempt(
        sessionId: session.sessionId,
        chosenIndex: 0,
        correctIndex: 0,
        timeMs: 12000,
        now: DateTime.utc(2026, 2, 22, 14, 3),
      );
      await service.recordAttempt(
        sessionId: session.sessionId,
        chosenIndex: 0,
        correctIndex: 0,
        timeMs: 11000,
        now: DateTime.utc(2026, 2, 22, 14, 4),
      );

      stateRows = await db.raw.query(
        'foundation_axis_state',
        where: 'engine_id = ? AND axis_id = ?',
        whereArgs: [kPrimaryFoundationEngineId, 'axis:sop'],
      );
      expect(stateRows, isNotEmpty);
      expect(stateRows.first['difficulty_level'], 3);

      final bankRows = await db.raw.query(
        'bank_axis_state',
        where: 'engine_id = ? AND axis_id = ?',
        whereArgs: [kPrimaryFoundationEngineId, 'axis:sop'],
      );
      expect(bankRows, isNotEmpty);
      expect(bankRows.first['attempts_n'], 4);
    },
  );

  test(
    'rejects non-positive time to protect foundation quality metrics',
    () async {
      await service.ensureSeedFoundation();
      final session = await service.startSession(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:sop',
        targetQuestions: 1,
        now: DateTime.utc(2026, 2, 22, 15),
      );
      expect(
        () => service.recordAttempt(
          sessionId: session.sessionId,
          chosenIndex: 0,
          correctIndex: 0,
          timeMs: 0,
        ),
        throwsArgumentError,
      );
    },
  );
}
