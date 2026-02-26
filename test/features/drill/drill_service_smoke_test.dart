import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/attempts_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/features/drill/application/drill_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late QuestionsDao questionsDao;
  late AttemptsDao attemptsDao;
  late DrillService service;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    questionsDao = QuestionsDao(db);
    attemptsDao = AttemptsDao(db);
    service = DrillService(
      questionsDao: questionsDao,
      attemptsDao: attemptsDao,
    );

    await questionsDao.upsertMany([
      {
        'question_id': 'q1',
        'section': 'quant',
        'type': 'Arithmetic',
        'skill_tags_json': '["a"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': '2+2',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["3","4","5","6"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
      {
        'question_id': 'q2',
        'section': 'quant',
        'type': 'Algebra',
        'skill_tags_json': '["b"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': 'x+1=2',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["0","1","2","3"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 2,
        'avg_time_ms': 12000,
      },
      {
        'question_id': 'q3',
        'section': 'quant',
        'type': 'Geometry',
        'skill_tags_json': '["c"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': 'leak question',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["a","b","c","d"]',
        'correct_index': 1,
        'is_leak': 1,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  test('picks least-exposed question first', () async {
    final q = await service.pickNextQuestion(section: 'quant');
    expect(q, isNotNull);
    expect(q?.questionId, 'q1');
  });

  test('records attempt and updates question progress', () async {
    final q = await service.pickNextQuestion(section: 'quant');
    expect(q, isNotNull);

    final result = await service.recordAttempt(
      question: q!,
      chosenIndex: 1,
      timeMs: 10000,
      sessionId: 's-drill',
      mode: 'drill',
      planId: 'plan-1',
      now: DateTime.utc(2026, 2, 22, 10),
    );

    expect(result.isCorrect, isTrue);

    final row = await questionsDao.getById('q1');
    expect(row?['exposure_count'], 1);
    expect(row?['avg_time_ms'], 10000);

    final summary = await service.getSessionSummary('s-drill');
    expect(summary.total, 1);
    expect(summary.correct, 1);
    expect(summary.avgTimeMs, 10000);
  });

  test(
    'scoped picker excludes leaks by default and respects scope ids',
    () async {
      final q = await service.pickNextQuestionScoped(
        section: 'quant',
        questionIds: const ['q3', 'q2', 'q1'],
      );
      expect(q, isNotNull);
      expect(q?.questionId, 'q1');

      final includeLeaks = await service.pickNextQuestionScoped(
        section: 'quant',
        questionIds: const ['q3'],
        includeLeaks: true,
      );
      expect(includeLeaks, isNotNull);
      expect(includeLeaks?.questionId, 'q3');
    },
  );
}
