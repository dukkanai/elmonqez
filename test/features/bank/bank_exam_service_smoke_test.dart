import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/bank_attempts_dao.dart';
import 'package:flutter_app/data/local/dao/bank_exam_dao.dart';
import 'package:flutter_app/data/local/dao/bank_progress_dao.dart';
import 'package:flutter_app/data/local/dao/bank_questions_dao.dart';
import 'package:flutter_app/features/bank/application/bank_exam_service.dart';
import 'package:flutter_app/features/bank/application/bank_progress_service.dart';
import 'package:flutter_app/features/bank/domain/bank_exam_models.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late BankExamService service;
  late BankQuestionsDao bankQuestionsDao;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    bankQuestionsDao = BankQuestionsDao(db);
    service = BankExamService(
      bankExamDao: BankExamDao(db),
      bankQuestionsDao: bankQuestionsDao,
      bankAttemptsDao: BankAttemptsDao(db),
      bankProgressService: BankProgressService(BankProgressDao(db)),
    );

    await bankQuestionsDao.upsertMany([
      {
        'question_id': 'bq1',
        'skill_key': 'arith',
        'difficulty_level': 2,
        'image_asset_path': 'assets/bank/questions/placeholder.png',
        'choices_json': '["3","4","5","6"]',
        'correct_index': 1,
        'is_leak': 0,
        'is_high_frequency': 1,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
        'is_active': 1,
        'updated_at': '2026-02-23T00:00:00.000Z',
      },
      {
        'question_id': 'bq2',
        'skill_key': 'geometry',
        'difficulty_level': 3,
        'image_asset_path': 'assets/bank/questions/placeholder.png',
        'choices_json': '["90","180","270","360"]',
        'correct_index': 1,
        'is_leak': 1,
        'is_high_frequency': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
        'is_active': 1,
        'updated_at': '2026-02-23T00:00:00.000Z',
      },
      {
        'question_id': 'bq3-invalid',
        'skill_key': 'algebra',
        'difficulty_level': 2,
        'image_asset_path': 'assets/bank/questions/placeholder.png',
        'choices_json': '["1","2","3"]',
        'correct_index': 1,
        'is_leak': 0,
        'is_high_frequency': 1,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
        'is_active': 1,
        'updated_at': '2026-02-23T00:00:00.000Z',
      },
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'runs full skills_all session, persists report, and updates standalone bank state',
    () async {
      final session = await service.startSession(mode: BankExamModes.skillsAll);
      expect(session.questionIds, hasLength(2));
      expect(session.questionIds.first, 'bq1');

      var current = await service.getCurrentQuestion(session.sessionId);
      expect(current?.questionId, 'bq1');
      await service.submitAnswer(sessionId: session.sessionId, chosenIndex: 1);

      current = await service.getCurrentQuestion(session.sessionId);
      expect(current?.questionId, 'bq2');
      await service.submitAnswer(sessionId: session.sessionId, chosenIndex: 0);

      final completed = await service.getSession(session.sessionId);
      expect(completed, isNotNull);
      expect(completed?.status, 'completed');

      final report = await service.getReport(session.sessionId);
      expect(report, isNotNull);
      expect(report?.totalQuestions, 2);
      expect(report?.answeredQuestions, 2);
      expect(report?.correctAnswers, 1);
      expect(report?.bankLevel, isNotEmpty);

      final summary = jsonDecode(report!.summaryJson) as Map<String, dynamic>;
      expect(summary['mode'], BankExamModes.skillsAll);
      expect((summary['skill_breakdown'] as List<dynamic>).length, 4);

      final skillStateRows = await db.raw.query(
        'bank_skill_state',
        where: 'skill_key = ?',
        whereArgs: ['arith'],
        limit: 1,
      );
      expect(skillStateRows, isNotEmpty);
      expect(skillStateRows.first['attempts_n'], 1);

      final studentState = await db.raw.query(
        'bank_student_state',
        where: 'id = ?',
        whereArgs: const ['singleton'],
        limit: 1,
      );
      expect(studentState, isNotEmpty);
      expect(studentState.first['total_attempts'], 2);
    },
  );

  test('supports skill_single, leaks, pause and resume flows', () async {
    final skillSession = await service.startSession(
      mode: BankExamModes.skillSingle,
      skillKey: 'geometry',
    );
    expect(skillSession.questionIds, hasLength(1));
    expect(skillSession.questionIds.first, 'bq2');

    await service.pauseSession(skillSession.sessionId);
    final paused = await service.listPausedSessions();
    expect(paused.any((s) => s.sessionId == skillSession.sessionId), isTrue);

    final leaksSession = await service.startSession(mode: BankExamModes.leaks);
    expect(leaksSession.questionIds, hasLength(1));
    expect(leaksSession.questionIds.first, 'bq2');

    final pausedAfterStart = await service.getSession(skillSession.sessionId);
    expect(pausedAfterStart?.status, 'paused');

    await service.resumeSession(skillSession.sessionId);
    final resumed = await service.getSession(skillSession.sessionId);
    expect(resumed?.status, 'active');
  });
}
