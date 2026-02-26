import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/axis_eval_dao.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/data/local/mock_query_support.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';
import 'package:flutter_app/features/exam/application/qayemni_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late QuestionsDao questionsDao;
  late QayemniService service;
  late AxisEvalDao axisEvalDao;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    questionsDao = QuestionsDao(db);
    axisEvalDao = AxisEvalDao(db);
    service = QayemniService(
      axisEvalDao: axisEvalDao,
      questionsDao: questionsDao,
      querySupport: MockQuerySupport(db),
      bankAxisService: BankAxisService(BankDao(db)),
    );

    await questionsDao.upsertMany([
      {
        'question_id': 'q-a-1',
        'section': 'quant',
        'type': 'Arithmetic',
        'skill_tags_json': '["a"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': '1+1=?',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["1","2","3","4"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
      {
        'question_id': 'q-b-1',
        'section': 'quant',
        'type': 'Probability',
        'skill_tags_json': '["b"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': '2+3=?',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["4","5","6","7"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
      {
        'question_id': 'q-b-2',
        'section': 'quant',
        'type': 'Probability',
        'skill_tags_json': '["b"]',
        'importance': 1,
        'is_high_frequency': 0,
        'prompt': '3+3=?',
        'figure_url': null,
        'figure_alt': null,
        'choices_json': '["5","6","7","8"]',
        'correct_index': 1,
        'is_leak': 0,
        'added_in_version': 'seed-1',
        'exposure_count': 0,
        'avg_time_ms': 0,
      },
    ]);

    await db.raw.insert('bank_question_axis', {
      'question_id': 'q-a-1',
      'engine_id': 'eng:1',
      'axis_id': 'axis:a',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('bank_question_axis', {
      'question_id': 'q-b-1',
      'engine_id': 'eng:1',
      'axis_id': 'axis:b',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('bank_question_axis', {
      'question_id': 'q-b-2',
      'engine_id': 'eng:1',
      'axis_id': 'axis:b',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_engines', {
      'engine_id': 'eng:1',
      'title_ar': 'الجبر',
      'description_ar': 'محور الجبر',
      'version': 'seed-1',
      'ordering': 1,
      'section': 'quant',
      'is_active': 1,
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_axes', {
      'axis_id': 'axis:a',
      'engine_id': 'eng:1',
      'title_ar': 'جمع بسيط',
      'description_ar': 'أساسيات الجمع',
      'ordering': 1,
      'kpi_label_ar': 'الدقة',
      'updated_at': 'seed-1',
    });
    await db.raw.insert('foundation_axes', {
      'axis_id': 'axis:b',
      'engine_id': 'eng:1',
      'title_ar': 'الاحتمالات',
      'description_ar': 'أساسيات الاحتمالات',
      'ordering': 2,
      'kpi_label_ar': 'الدقة',
      'updated_at': 'seed-1',
    });
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'runs initial evaluation, builds round2 for wrong axis, and follows up',
    () async {
      final started = await service.startSession(
        now: DateTime.utc(2026, 2, 23, 9),
      );
      expect(started.mode, 'initial');
      expect(started.plannedItems.length, 2);

      var session = started;
      while (true) {
        final current = await service.getCurrentQuestion(session.sessionId);
        if (current == null) break;
        final q = await questionsDao.getById(current.questionId);
        expect(q, isNotNull);
        final correctIndex = (q!['correct_index'] as int?) ?? 0;

        // Intentionally fail all axis:b attempts to trigger difficulty up.
        final chosen = current.axisId == 'axis:b' ? 0 : correctIndex;
        final result = await service.recordAnswer(
          sessionId: session.sessionId,
          chosenIndex: chosen,
          timeMs: 12000,
        );
        session = result.session;
        if (result.finished) break;
      }

      expect(session.status, 'completed');
      expect(session.plannedItems.length, 3);

      final cachedReport = await service.getReport(session.sessionId);
      expect(cachedReport, isNotNull);
      expect(cachedReport?.weakAxes, contains('eng:1::axis:b'));

      final report = await service.buildReport(session.sessionId);
      expect(report.weakAxes, contains('eng:1::axis:b'));
      expect(report.insufficientAxes, contains('eng:1::axis:a'));
      final summary = jsonDecode(report.summaryJson) as Map<String, dynamic>;
      expect(summary['decisive_axes'], 1);
      expect(summary['insufficient_axes'], 1);
      expect(summary['min_attempts_for_classification'], 2);

      final latestCompleted = await service.getLatestCompletedSession();
      expect(latestCompleted, isNotNull);
      expect(latestCompleted?.sessionId, session.sessionId);

      final latestReport = await service.getLatestReport();
      expect(latestReport, isNotNull);
      expect(latestReport?.sessionId, session.sessionId);

      final axisLabels = await service.getAxisDisplayNames();
      expect(axisLabels['eng:1::axis:a'], 'الجبر - جمع بسيط');
      expect(axisLabels['eng:1::axis:b'], 'الجبر - الاحتمالات');

      final axisB = await axisEvalDao.getAxisState(
        engineId: 'eng:1',
        axisId: 'axis:b',
      );
      expect(axisB, isNotNull);
      expect(axisB?['difficulty_level'], 4);

      final followup = await service.startSession(
        now: DateTime.utc(2026, 2, 24, 9),
      );
      expect(followup.mode, 'followup');
      final axisBCount = followup.plannedItems
          .where((item) => item.axisId == 'axis:b')
          .length;
      expect(axisBCount, 2);
    },
  );

  test('keeps axis label thresholds stable on strict boundaries', () {
    expect(
      QayemniService.classifyAxisLabel(attempts: 1, mastery: 100),
      'insufficient_data',
    );
    expect(QayemniService.classifyAxisLabel(attempts: 2, mastery: 39), 'weak');
    expect(QayemniService.classifyAxisLabel(attempts: 2, mastery: 40), 'hard');
    expect(QayemniService.classifyAxisLabel(attempts: 5, mastery: 79), 'hard');
    expect(
      QayemniService.classifyAxisLabel(attempts: 5, mastery: 80),
      'mastered',
    );
  });

  test('rejects non-positive answer time to protect quality metrics', () async {
    final started = await service.startSession(
      now: DateTime.utc(2026, 2, 23, 9),
    );
    expect(
      () => service.recordAnswer(
        sessionId: started.sessionId,
        chosenIndex: 0,
        timeMs: 0,
      ),
      throwsArgumentError,
    );
  });
}
