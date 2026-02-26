import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/attempts_dao.dart';
import 'package:flutter_app/data/local/dao/axis_eval_dao.dart';
import 'package:flutter_app/data/local/dao/bank_dao.dart';
import 'package:flutter_app/data/local/dao/blocks_dao.dart';
import 'package:flutter_app/data/local/dao/plan_rebalance_dao.dart';
import 'package:flutter_app/data/local/dao/plans_dao.dart';
import 'package:flutter_app/data/repositories/planner_repository.dart';
import 'package:flutter_app/features/bank/application/bank_axis_service.dart';
import 'package:flutter_app/features/planner/application/planner_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late PlannerService service;
  late PlansDao plansDao;
  late BlocksDao blocksDao;
  late AttemptsDao attemptsDao;
  late AxisEvalDao axisEvalDao;
  late PlanRebalanceDao rebalanceDao;
  late BankDao bankDao;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();

    plansDao = PlansDao(db);
    blocksDao = BlocksDao(db);
    attemptsDao = AttemptsDao(db);
    axisEvalDao = AxisEvalDao(db);
    rebalanceDao = PlanRebalanceDao(db);
    bankDao = BankDao(db);
    service = PlannerService(
      PlannerRepository(
        plansDao: plansDao,
        blocksDao: blocksDao,
        attemptsDao: attemptsDao,
      ),
      bankAxisService: BankAxisService(bankDao),
      planRebalanceDao: rebalanceDao,
      axisEvalDao: axisEvalDao,
    );

    await plansDao.upsert({
      'plan_id': 'plan-1',
      'strategy_id': 'bank',
      'preset_id': 'default',
      'plan_type': 'general',
      'target_id': null,
      'title': 'الخطة الأساسية',
      'study_days_json': '[0,1,2,3,4,5]',
      'daily_minutes': 30,
      'start_date': '2026-02-22',
      'duration_days': 30,
      'end_date': '2026-03-23',
      'weekly_goal_min': null,
      'target': null,
      'state': 'active',
      'created_at': '2026-02-22T00:00:00.000Z',
      'rebalance_policy': 'conservative',
    });

    await blocksDao.upsertMany([
      {
        'block_id': 'blk-1',
        'plan_id': 'plan-1',
        'date': '2026-02-22',
        'type': 'drill',
        'intent': 'learning',
        'duration_min': 15,
        'task_kind': 'new',
        'target_questions': 15,
        'completed_questions': 0,
        'current_question_id': null,
        'task_session_id': null,
        'engine_id': null,
        'engine_policy': null,
        'engine_session_id': null,
        'engine_seed': null,
        'engine_step_index': null,
        'status': 'planned',
        'generated_by': 'engine',
        'created_at': '2026-02-22T00:00:00.000Z',
      },
      {
        'block_id': 'blk-2',
        'plan_id': 'plan-1',
        'date': '2026-02-23',
        'type': 'review',
        'intent': 'confidence',
        'duration_min': 10,
        'task_kind': 'review',
        'target_questions': 10,
        'completed_questions': 0,
        'current_question_id': null,
        'task_session_id': null,
        'engine_id': null,
        'engine_policy': null,
        'engine_session_id': null,
        'engine_seed': null,
        'engine_step_index': null,
        'status': 'planned',
        'generated_by': 'engine',
        'created_at': '2026-02-22T00:00:00.000Z',
      },
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  test('reads active plan and marks a block done', () async {
    final plan = await service.getActivePlan();
    expect(plan, isNotNull);
    expect(plan?.planId, 'plan-1');

    final todayBlocks = await service.getTodayWindow(
      planId: 'plan-1',
      today: '2026-02-22',
    );
    expect(todayBlocks.length, 1);
    expect(todayBlocks.first.status, 'planned');

    await service.completeBlock('blk-1');

    final after = await service.getTodayWindow(
      planId: 'plan-1',
      today: '2026-02-22',
    );
    expect(after.first.status, 'done');
  });

  test('archives plan automatically when all blocks are done', () async {
    await service.completeBlock('blk-1');
    await service.completeBlock('blk-2');

    final active = await service.getActivePlan();
    expect(active, isNull);

    final archived = await plansDao.getById('plan-1');
    expect(archived, isNotNull);
    expect(archived?['state'], 'archived');

    final latestCompleted = await service.getLatestCompletedPlan();
    expect(latestCompleted, isNotNull);
    expect(latestCompleted?.planId, 'plan-1');
    expect(latestCompleted?.title, 'الخطة الأساسية');
  });

  test('computes progress and weekly insights', () async {
    await attemptsDao.insert({
      'attempt_id': 'a1',
      'question_id': 'q1',
      'timestamp': '2026-02-21T10:00:00.000Z',
      'local_ymd': '2026-02-21',
      'mode': 'drill',
      'plan_id': 'plan-1',
      'is_correct': 1,
      'time_ms': 12000,
      'chosen_index': 1,
      'session_id': 's1',
    });
    await attemptsDao.insert({
      'attempt_id': 'a2',
      'question_id': 'q2',
      'timestamp': '2026-02-22T10:00:00.000Z',
      'local_ymd': '2026-02-22',
      'mode': 'drill',
      'plan_id': 'plan-1',
      'is_correct': 0,
      'time_ms': 18000,
      'chosen_index': 0,
      'session_id': 's1',
    });

    await blocksDao.updateStatus('blk-1', 'done');

    final progress = await service.getPlanProgress('plan-1');
    final insights = await service.getWeeklyInsights(
      planId: 'plan-1',
      todayYmd: '2026-02-23',
    );

    expect(progress.attempts, 2);
    expect(progress.accuracyPct, 50);
    expect(progress.avgTimeSec, 15);
    expect(progress.lastActivity, '2026-02-22T10:00:00.000Z');

    expect(insights.last7AccuracyPct, 50);
    expect(insights.trendDeltaPct, 50);
    expect(insights.compliancePct, 60);
  });

  test('builds trend last 7 and weekly goal', () async {
    await attemptsDao.insert({
      'attempt_id': 't1',
      'question_id': 'q1',
      'timestamp': '2026-02-22T08:00:00.000Z',
      'local_ymd': '2026-02-22',
      'mode': 'drill',
      'plan_id': 'plan-1',
      'is_correct': 1,
      'time_ms': 10000,
      'chosen_index': 1,
      'session_id': 's2',
    });
    await attemptsDao.insert({
      'attempt_id': 't2',
      'question_id': 'q2',
      'timestamp': '2026-02-23T08:00:00.000Z',
      'local_ymd': '2026-02-23',
      'mode': 'drill',
      'plan_id': 'plan-1',
      'is_correct': 0,
      'time_ms': 12000,
      'chosen_index': 1,
      'session_id': 's2',
    });

    await blocksDao.updateStatus('blk-1', 'done');

    final trend = await service.getTrendLast7(
      planId: 'plan-1',
      todayYmd: '2026-02-23',
    );
    final goal = await service.getWeeklyGoal(
      planId: 'plan-1',
      todayYmd: '2026-02-22',
      label: 'هدف الأسبوع (اختبار)',
    );

    expect(trend.length, 7);
    expect(trend.last.date, '2026-02-23');
    expect(trend.last.attempts, 1);
    expect(trend.last.accuracyPct, 0);

    expect(goal.label, 'هدف الأسبوع (اختبار)');
    expect(goal.targetQuestions, 25);
    expect(goal.doneQuestions, 15);
    expect(goal.progressPct, 60);
    expect(goal.source, 'computed');
  });

  test(
    'foundation task state and completion increments are persisted',
    () async {
      final block = await service.assertTaskBlockReady('blk-1');
      expect(block.blockId, 'blk-1');
      expect(block.targetQuestions, 15);

      await service.setFoundationTaskState(
        blockId: 'blk-1',
        sessionId: 'f-sess-1',
        seed: 1234,
        stepIndex: 2,
      );

      var after = await service.assertTaskBlockReady('blk-1');
      expect(after.engineSessionId, 'f-sess-1');
      expect(after.engineSeed, 1234);
      expect(after.engineStepIndex, 2);

      await service.incrementBlockCompleted('blk-1', delta: 15);
      after = await service.assertTaskBlockReady('blk-1');
      expect(after.completedQuestions, 15);
      expect(after.status, 'done');
    },
  );

  test(
    'creates axis and bank plans with mode/config and switches active',
    () async {
      final axisPlanId = await service.createPlan(
        title: 'خطة محاور 1',
        planMode: 'axis_learning',
        durationWeeks: 4,
        studyDays: const [0, 2, 4],
        config: const {
          'engine_id': 'eng:foundation:quant:maaser_core',
          'axis_ids': ['axis:sop'],
        },
        now: DateTime.utc(2026, 2, 23, 10),
      );
      expect(axisPlanId, isNotEmpty);

      var active = await service.getActivePlan();
      expect(active, isNotNull);
      expect(active?.planMode, 'axis_learning');
      expect(active?.title, 'خطة محاور 1');
      expect(active?.planConfigJson, contains('axis_ids'));

      final bankPlanId = await service.createPlan(
        title: 'خطة بنك 1',
        planMode: 'bank_training',
        durationWeeks: 2,
        studyDays: const [1, 3, 5],
        config: const {'bank_source': 'leaks'},
        now: DateTime.utc(2026, 2, 24, 10),
      );
      expect(bankPlanId, isNotEmpty);
      expect(bankPlanId == axisPlanId, isFalse);

      active = await service.getActivePlan();
      expect(active, isNotNull);
      expect(active?.planMode, 'bank_training');
      expect(active?.title, 'خطة بنك 1');
      expect(active?.planConfigJson, contains('bank_source'));
    },
  );

  test('generates blocks only on selected study days for axis plan', () async {
    final planId = await service.createPlan(
      title: 'خطة محاور أيام محددة',
      planMode: 'axis_learning',
      durationWeeks: 1,
      studyDays: const [1, 3], // الاثنين + الأربعاء
      config: const {
        'engine_id': 'eng:foundation:quant:maaser_core',
        'axis_ids': ['axis:sop', 'axis:big_mul_div'],
      },
      now: DateTime.utc(2026, 2, 23, 9), // Monday
    );

    final blocks = await blocksDao.listByPlanId(planId);
    expect(blocks.length, 2);
    for (final block in blocks) {
      final date = DateTime.parse(block['date'] as String);
      final day = date.weekday % 7;
      expect([1, 3].contains(day), isTrue);
      expect(block['type'], 'foundation');
      expect(block['task_kind'], 'axis');
      expect(block['current_question_id'], isNotNull);
    }
  });

  test(
    'startBlock moves status to in_progress then completeBlock marks done',
    () async {
      await service.startBlock('blk-1');
      var block = await service.assertTaskBlockReady('blk-1');
      expect(block.status, 'in_progress');

      await service.completeBlock('blk-1');
      block = await service.assertTaskBlockReady('blk-1');
      expect(block.status, 'done');
    },
  );

  test(
    'rebalances axis plan by focusing weak axes in upcoming blocks',
    () async {
      await bankDao.upsertAxisState({
        'engine_id': 'eng:1',
        'axis_id': 'axis:a',
        'attempts_n': 5,
        'correct_n': 1,
        'avg_time_ms': 20000,
        'mastery_score': 20,
        'error_streak': 2,
        'last_attempt_at': '2026-02-23T00:00:00.000Z',
      });

      final planId = await service.createPlan(
        title: 'خطة محاور للتوازن',
        planMode: 'axis_learning',
        durationWeeks: 1,
        studyDays: const [1, 2, 3],
        config: const {
          'engine_id': 'eng:foundation:quant:maaser_core',
          'axis_ids': ['axis:sop'],
        },
        now: DateTime.utc(2026, 2, 23, 9),
      );

      final changed = await service.rebalanceActivePlan(
        now: DateTime.utc(2026, 2, 23, 10),
      );
      expect(changed, isTrue);

      final blocks = await blocksDao.listByPlanId(planId);
      expect(blocks, isNotEmpty);
      for (final block in blocks) {
        expect(block['engine_policy'], 'adaptive_rebalanced');
        expect(block['engine_id'], 'eng:1');
        expect(block['current_question_id'], 'axis:a');
      }
    },
  );

  test(
    'skips axis rebalance when bank data is insufficient for reliable focus',
    () async {
      await bankDao.upsertAxisState({
        'engine_id': 'eng:1',
        'axis_id': 'axis:early',
        'attempts_n': 1,
        'correct_n': 0,
        'avg_time_ms': 20000,
        'mastery_score': 10,
        'error_streak': 1,
        'last_attempt_at': '2026-02-23T00:00:00.000Z',
      });

      final planId = await service.createPlan(
        title: 'خطة محاور ببيانات أولية',
        planMode: 'axis_learning',
        durationWeeks: 1,
        studyDays: const [1, 2, 3],
        config: const {
          'engine_id': 'eng:foundation:quant:maaser_core',
          'axis_ids': ['axis:sop'],
        },
        now: DateTime.utc(2026, 2, 23, 9),
      );

      final changed = await service.rebalanceActivePlan(
        now: DateTime.utc(2026, 2, 23, 10),
      );
      expect(changed, isFalse);

      final event = await rebalanceDao.getLatestEventByPlanReason(
        planId: planId,
        reason: 'axis_learning_insufficient_data',
      );
      expect(event, isNotNull);
    },
  );

  test(
    'rebalances bank plan by boosting target when accuracy is low',
    () async {
      final planId = await service.createPlan(
        title: 'خطة بنك للتوازن',
        planMode: 'bank_training',
        durationWeeks: 1,
        studyDays: const [1, 3, 5],
        config: const {'bank_source': 'all'},
        now: DateTime.utc(2026, 2, 23, 9),
      );

      final before = await blocksDao.listByPlanId(planId);
      expect(before, isNotEmpty);
      expect(before.first['target_questions'], 12);

      final changed = await service.rebalanceActivePlan(
        now: DateTime.utc(2026, 2, 23, 10),
      );
      expect(changed, isTrue);

      final after = await blocksDao.listByPlanId(planId);
      expect(after.first['target_questions'], 15);
      expect(after.first['engine_policy'], 'adaptive_bank_boost');
    },
  );

  test(
    'builds qayemni preview and applies focused axes to upcoming axis blocks',
    () async {
      final planId = await service.createPlan(
        title: 'خطة محاور من قيمني',
        planMode: 'axis_learning',
        durationWeeks: 1,
        studyDays: const [1, 2, 3],
        config: const {
          'engine_id': 'eng:foundation:quant:maaser_core',
          'axis_ids': ['axis:sop'],
        },
        now: DateTime.utc(2026, 2, 23, 9),
      );

      await axisEvalDao.upsertReport({
        'report_id': 'rep-1',
        'session_id': 'sess-1',
        'created_at': '2026-02-23T10:00:00.000Z',
        'weak_axes_json': '["eng:1::axis:a","eng:1::axis:b"]',
        'hard_axes_json': '["eng:1::axis:c"]',
        'mastered_axes_json': '[]',
        'insufficient_axes_json': '[]',
        'summary_json':
            '{"total_axes":3,"total_attempts":10,"accuracy_pct":40}',
      });
      await axisEvalDao.replaceRecommendations('rep-1', <Map<String, Object?>>[
        {
          'recommendation_id': 'rec-1',
          'report_id': 'rep-1',
          'engine_id': 'eng:1',
          'axis_id': 'axis:b',
          'priority': 1,
          'title_ar': 'مراجعة axis:b',
          'body_ar': 'ركّز على axis:b',
        },
        {
          'recommendation_id': 'rec-2',
          'report_id': 'rep-1',
          'engine_id': 'eng:1',
          'axis_id': 'axis:a',
          'priority': 2,
          'title_ar': 'مراجعة axis:a',
          'body_ar': 'ركّز على axis:a',
        },
      ]);

      final preview = await service.getQayemniFocusPreview(limit: 3);
      expect(preview, isNotNull);
      expect(preview?.reportId, 'rep-1');
      expect(preview?.recommendedAxes.first, 'eng:1::axis:b');

      final result = await service.applyQayemniFocus(
        now: DateTime.utc(2026, 2, 23, 11),
      );
      expect(result.applied, isTrue);
      expect(result.reason, 'applied');
      expect(result.touchedBlocks, greaterThan(0));

      final blocks = await blocksDao.listByPlanId(planId);
      expect(blocks, isNotEmpty);
      for (final block in blocks) {
        if ((block['status'] as String?) == 'done') continue;
        expect(block['engine_policy'], 'adaptive_qayemni_focus');
        expect(
          block['current_question_id'],
          anyOf('axis:a', 'axis:b', 'axis:c'),
        );
      }
    },
  );

  test(
    'qayemni re-run after plan creation shows pending update then applies safely',
    () async {
      final planId = await service.createPlan(
        title: 'خطة محاور تتابع قيمني',
        planMode: 'axis_learning',
        durationWeeks: 1,
        studyDays: const [1, 2, 3],
        config: const {
          'engine_id': 'eng:foundation:quant:maaser_core',
          'axis_ids': ['axis:sop'],
        },
        now: DateTime.utc(2026, 2, 23, 9),
      );

      await axisEvalDao.upsertReport({
        'report_id': 'rep-sync-1',
        'session_id': 'sess-sync-1',
        'created_at': '2026-02-23T10:00:00.000Z',
        'weak_axes_json': '["eng:1::axis:a"]',
        'hard_axes_json': '["eng:1::axis:b"]',
        'mastered_axes_json': '[]',
        'insufficient_axes_json': '[]',
        'summary_json': '{"total_axes":2}',
      });
      await axisEvalDao.replaceRecommendations(
        'rep-sync-1',
        <Map<String, Object?>>[
          {
            'recommendation_id': 'rec-sync-1',
            'report_id': 'rep-sync-1',
            'engine_id': 'eng:1',
            'axis_id': 'axis:a',
            'priority': 1,
            'title_ar': 'محور أ',
            'body_ar': 'ابدأ من محور أ',
          },
        ],
      );

      var sync = await service.getQayemniFocusSyncStatus();
      expect(sync.hasActivePlan, isTrue);
      expect(sync.planMode, 'axis_learning');
      expect(sync.latestReportId, 'rep-sync-1');
      expect(sync.hasAppliedBefore, isFalse);
      expect(sync.hasNewerReportThanApplied, isTrue);

      var applied = await service.applyQayemniFocus(
        now: DateTime.utc(2026, 2, 23, 11),
      );
      expect(applied.applied, isTrue);

      sync = await service.getQayemniFocusSyncStatus();
      expect(sync.lastAppliedReportId, 'rep-sync-1');
      expect(sync.hasAppliedBefore, isTrue);
      expect(sync.hasNewerReportThanApplied, isFalse);

      await axisEvalDao.upsertReport({
        'report_id': 'rep-sync-2',
        'session_id': 'sess-sync-2',
        'created_at': '2026-02-24T10:00:00.000Z',
        'weak_axes_json': '["eng:2::axis:c"]',
        'hard_axes_json': '["eng:2::axis:d"]',
        'mastered_axes_json': '[]',
        'insufficient_axes_json': '[]',
        'summary_json': '{"total_axes":2}',
      });
      await axisEvalDao.replaceRecommendations(
        'rep-sync-2',
        <Map<String, Object?>>[
          {
            'recommendation_id': 'rec-sync-2',
            'report_id': 'rep-sync-2',
            'engine_id': 'eng:2',
            'axis_id': 'axis:c',
            'priority': 1,
            'title_ar': 'محور ج',
            'body_ar': 'ركّز على محور ج',
          },
        ],
      );

      sync = await service.getQayemniFocusSyncStatus();
      expect(sync.latestReportId, 'rep-sync-2');
      expect(sync.lastAppliedReportId, 'rep-sync-1');
      expect(sync.hasNewerReportThanApplied, isTrue);

      applied = await service.applyQayemniFocus(
        now: DateTime.utc(2026, 2, 24, 11),
      );
      expect(applied.applied, isTrue);

      sync = await service.getQayemniFocusSyncStatus();
      expect(sync.lastAppliedReportId, 'rep-sync-2');
      expect(sync.hasNewerReportThanApplied, isFalse);

      final plan = await service.getActivePlan();
      expect(plan?.planId, planId);
      expect(plan?.planMode, 'axis_learning');
      final blocks = await blocksDao.listByPlanId(planId);
      expect(blocks, isNotEmpty);
    },
  );

  test('returns clear reason when no qayemni report is available', () async {
    await service.createPlan(
      title: 'خطة محاور بدون تقرير',
      planMode: 'axis_learning',
      durationWeeks: 1,
      studyDays: const [1, 2],
      config: const {
        'engine_id': 'eng:foundation:quant:maaser_core',
        'axis_ids': ['axis:sop'],
      },
      now: DateTime.utc(2026, 2, 23, 9),
    );

    final result = await service.applyQayemniFocus(
      now: DateTime.utc(2026, 2, 23, 10),
    );
    expect(result.applied, isFalse);
    expect(result.reason, 'no_qayemni_report');
    expect(result.touchedBlocks, 0);
  });
}
