import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/attempts_dao.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/data/local/dao/bank_exam_dao.dart';
import 'package:flutter_app/data/local/dao/foundation_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/data/local/mock_query_support.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';
import 'package:flutter_app/features/bank/application/bank_exam_service.dart';
import 'package:flutter_app/features/bank/domain/bank_exam_models.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late BankExamService service;
  late QuestionsDao questionsDao;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    questionsDao = QuestionsDao(db);
    service = BankExamService(
      bankExamDao: BankExamDao(db),
      questionsDao: questionsDao,
      bankDao: BankDao(db),
      attemptsDao: AttemptsDao(db),
      bankAxisService: BankAxisService(BankDao(db)),
      foundationDao: FoundationDao(db),
      querySupport: MockQuerySupport(db),
    );

    await questionsDao.upsertMany([
      {
        'question_id': 'q1',
        'section': 'quant',
        'type': 'Arithmetic',
        'skill_tags_json': '["arithmetic"]',
        'importance': 1,
        'is_high_frequency': 1,
        'prompt': '2+2 = ؟',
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
        'type': 'Geometry',
        'skill_tags_json': '["geometry"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': 'ما مجموع زوايا المثلث؟',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["90","180","270","360"]',
        'correct_index': 1,
        'is_leak': 1,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
      {
        'question_id': 'q3-invalid',
        'section': 'quant',
        'type': 'Algebra',
        'skill_tags_json': '["algebra"]',
        'importance': 1,
        'is_high_frequency': 1,
        'prompt': 'س + 1 = 3',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["1","2","3"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
    ]);

    await db.raw.insert('bank_question_axis', {
      'question_id': 'q1',
      'engine_id': 'eng:1',
      'axis_id': 'axis:a',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('bank_question_axis', {
      'question_id': 'q2',
      'engine_id': 'eng:2',
      'axis_id': 'axis:g',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_engines', {
      'engine_id': 'eng:1',
      'title_ar': 'محرك 1',
      'description_ar': 'وصف',
      'version': '1.0.0',
      'ordering': 1,
      'section': 'quant',
      'is_active': 1,
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_axes', {
      'axis_id': 'axis:a',
      'engine_id': 'eng:1',
      'title_ar': 'محور أ',
      'description_ar': 'وصف',
      'ordering': 1,
      'kpi_label_ar': 'الدقة',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_engines', {
      'engine_id': 'eng:2',
      'title_ar': 'محرك 2',
      'description_ar': 'وصف',
      'version': '1.0.0',
      'ordering': 2,
      'section': 'quant',
      'is_active': 1,
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_axes', {
      'axis_id': 'axis:g',
      'engine_id': 'eng:2',
      'title_ar': 'محور هندسة',
      'description_ar': 'وصف',
      'ordering': 1,
      'kpi_label_ar': 'الدقة',
      'updated_at': 'seed-1',
    });
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'runs full skills_all session, persists report, and syncs axis states',
    () async {
      final session = await service.startSession(mode: BankExamModes.skillsAll);
      expect(session.questionIds, hasLength(2));
      expect(session.questionIds.first, 'q1');

      var current = await service.getCurrentQuestion(session.sessionId);
      expect(current?.questionId, 'q1');
      await service.submitAnswer(sessionId: session.sessionId, chosenIndex: 1);

      current = await service.getCurrentQuestion(session.sessionId);
      expect(current?.questionId, 'q2');
      await service.submitAnswer(sessionId: session.sessionId, chosenIndex: 0);

      final completed = await service.getSession(session.sessionId);
      expect(completed, isNotNull);
      expect(completed?.status, 'completed');

      final report = await service.getReport(session.sessionId);
      expect(report, isNotNull);
      expect(report?.totalQuestions, 2);
      expect(report?.answeredQuestions, 2);
      expect(report?.correctAnswers, 1);

      final summary = jsonDecode(report!.summaryJson) as Map<String, dynamic>;
      expect(summary['mode'], BankExamModes.skillsAll);
      expect((summary['skill_breakdown'] as List<dynamic>).length, 4);

      final bankState = await db.raw.query(
        'bank_axis_state',
        where: 'engine_id = ? AND axis_id = ?',
        whereArgs: ['eng:1', 'axis:a'],
        limit: 1,
      );
      expect(bankState, isNotEmpty);
      expect(bankState.first['attempts_n'], 1);

      final foundationState = await db.raw.query(
        'foundation_axis_state',
        where: 'engine_id = ? AND axis_id = ?',
        whereArgs: ['eng:1', 'axis:a'],
        limit: 1,
      );
      expect(foundationState, isNotEmpty);
      expect(foundationState.first['total_attempts'], 1);
    },
  );

  test('supports skill_single, leaks, pause and resume flows', () async {
    final skillSession = await service.startSession(
      mode: BankExamModes.skillSingle,
      skillKey: 'geometry',
    );
    expect(skillSession.questionIds, hasLength(1));
    expect(skillSession.questionIds.first, 'q2');

    await service.pauseSession(skillSession.sessionId);
    final paused = await service.listPausedSessions();
    expect(paused.any((s) => s.sessionId == skillSession.sessionId), isTrue);

    final leaksSession = await service.startSession(mode: BankExamModes.leaks);
    expect(leaksSession.questionIds, hasLength(1));
    expect(leaksSession.questionIds.first, 'q2');

    final pausedAfterStart = await service.getSession(skillSession.sessionId);
    expect(pausedAfterStart?.status, 'paused');

    await service.resumeSession(skillSession.sessionId);
    final resumed = await service.getSession(skillSession.sessionId);
    expect(resumed?.status, 'active');
  });
}
