import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late BankAxisService service;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    service = BankAxisService(BankDao(db));

    await db.raw.insert('bank_question_axis', {
      'question_id': 'q1',
      'engine_id': 'eng:foundation:1',
      'axis_id': 'axis:a',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('bank_question_axis', {
      'question_id': 'q1',
      'engine_id': 'eng:foundation:1',
      'axis_id': 'axis:b',
      'updated_at': 'seed-1',
    });
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'records attempts per linked axis and returns recommendations',
    () async {
      await service.recordAttempt(
        questionId: 'q1',
        isCorrect: false,
        timeMs: 45000,
        now: DateTime.utc(2026, 2, 22, 10),
      );

      await service.recordAttempt(
        questionId: 'q1',
        isCorrect: true,
        timeMs: 20000,
        now: DateTime.utc(2026, 2, 22, 11),
      );

      final top = await service.topAxes(limit: 2);
      expect(top.length, 2);
      expect(top.first.engineId, 'eng:foundation:1');
      expect(top.first.attempts, 2);
      expect(top.first.correct, 1);
    },
  );

  test('records direct axis attempts for foundation sync path', () async {
    await service.recordAxisAttempt(
      engineId: 'eng:foundation:2',
      axisId: 'axis:c',
      isCorrect: false,
      timeMs: 30000,
      now: DateTime.utc(2026, 2, 22, 12),
    );

    final row = await db.raw.query(
      'bank_axis_state',
      where: 'engine_id = ? AND axis_id = ?',
      whereArgs: ['eng:foundation:2', 'axis:c'],
      limit: 1,
    );
    expect(row, isNotEmpty);
    expect(row.first['attempts_n'], 1);
    expect(row.first['correct_n'], 0);
  });

  test('rejects non-positive time to protect bank quality metrics', () async {
    expect(
      () => service.recordAttempt(
        questionId: 'q1',
        isCorrect: true,
        timeMs: 0,
        now: DateTime.utc(2026, 2, 22, 13),
      ),
      throwsArgumentError,
    );
  });

  test('prioritizes reliable axes and filters planning list', () async {
    await db.raw.insert('bank_axis_state', {
      'engine_id': 'eng:1',
      'axis_id': 'axis:low',
      'attempts_n': 1,
      'correct_n': 0,
      'avg_time_ms': 20000,
      'mastery_score': 10,
      'error_streak': 1,
      'last_attempt_at': '2026-02-22T14:00:00.000Z',
    });
    await db.raw.insert('bank_axis_state', {
      'engine_id': 'eng:1',
      'axis_id': 'axis:reliable',
      'attempts_n': 3,
      'correct_n': 1,
      'avg_time_ms': 20000,
      'mastery_score': 30,
      'error_streak': 1,
      'last_attempt_at': '2026-02-22T14:00:00.000Z',
    });

    final ranked = await service.topAxes(limit: 2);
    expect(ranked, hasLength(2));
    expect(ranked.first.axisId, 'axis:reliable');

    final planning = await service.topAxesForPlanning(limit: 5);
    expect(planning, hasLength(1));
    expect(planning.first.axisId, 'axis:reliable');
  });
}
