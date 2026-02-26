import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/contracts/app_tables.dart';
import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/attempts_dao.dart';
import 'package:flutter_app/data/local/dao/blocks_dao.dart';
import 'package:flutter_app/data/local/dao/plans_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/data/local/migrations/migration_runner.dart';
import 'package:flutter_app/features/backup/application/backup_service.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late QuestionsDao questionsDao;
  late AttemptsDao attemptsDao;
  late PlansDao plansDao;
  late BlocksDao blocksDao;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();
    questionsDao = QuestionsDao(db);
    attemptsDao = AttemptsDao(db);
    plansDao = PlansDao(db);
    blocksDao = BlocksDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('migration creates core tables', () async {
    final rows = await db.raw.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name ASC",
    );
    final names = rows.map((e) => e['name'] as String).toSet();

    expect(names.contains(AppTables.questions), isTrue);
    expect(names.contains(AppTables.attempts), isTrue);
    expect(names.contains(AppTables.plans), isTrue);
    expect(names.contains(AppTables.blocks), isTrue);
    expect(names.contains(AppTables.bankSessions), isTrue);
    expect(names.contains(AppTables.foundationAttempts), isTrue);
    expect(names.contains(AppTables.placementSessions), isTrue);
  });

  test(
    'schema uses composite keys for foundation axes and axis-eval links',
    () async {
      final foundationAxesCols = await db.raw.rawQuery(
        'PRAGMA table_info(${AppTables.foundationAxes})',
      );
      final foundationPk = <String, int>{};
      for (final row in foundationAxesCols) {
        final name = (row['name'] as String?) ?? '';
        final pk = (row['pk'] as int?) ?? 0;
        foundationPk[name] = pk;
      }
      expect(foundationPk['engine_id'], 1);
      expect(foundationPk['axis_id'], 2);

      final bankLinkCols = await db.raw.rawQuery(
        'PRAGMA table_info(${AppTables.axisEvalQuestionLinks})',
      );
      final bankPk = <String, int>{};
      for (final row in bankLinkCols) {
        final name = (row['name'] as String?) ?? '';
        final pk = (row['pk'] as int?) ?? 0;
        bankPk[name] = pk;
      }
      expect(bankPk['question_id'], 1);
      expect(bankPk['engine_id'], 2);
      expect(bankPk['axis_id'], 3);
    },
  );

  test('questions DAO upsert/get/count works', () async {
    await questionsDao.upsert({
      'question_id': 'q1',
      'section': 'quant',
      'type': 'Arithmetic',
      'skill_tags_json': '["arithmetic"]',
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
    });

    final row = await questionsDao.getById('q1');
    final countAll = await questionsDao.countAll();
    final countQuant = await questionsDao.countBySection('quant');

    expect(row, isNotNull);
    expect(row?['type'], 'Arithmetic');
    expect(countAll, 1);
    expect(countQuant, 1);
  });

  test('plans and blocks DAO basic flow works', () async {
    await plansDao.upsert({
      'plan_id': 'p1',
      'strategy_id': 'bank',
      'preset_id': 'default',
      'plan_type': 'general',
      'target_id': null,
      'title': 'plan',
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
        'block_id': 'b1',
        'plan_id': 'p1',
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
        'block_id': 'b2',
        'plan_id': 'p1',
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

    final active = await plansDao.getActivePlan();
    final allBlocks = await blocksDao.listByPlanId('p1');
    await blocksDao.updateStatus('b1', 'done');
    final ranged = await blocksDao.listByPlanDateRange(
      planId: 'p1',
      startDate: '2026-02-22',
      endDate: '2026-02-22',
    );

    expect(active, isNotNull);
    expect(active?['plan_id'], 'p1');
    expect(allBlocks.length, 2);
    expect(ranged.length, 1);
    expect(ranged.first['status'], 'done');
  });

  test('attempts DAO insert/list works', () async {
    await attemptsDao.insert({
      'attempt_id': 'a1',
      'question_id': 'q1',
      'timestamp': '2026-02-22T10:00:00.000Z',
      'local_ymd': '2026-02-22',
      'mode': 'drill',
      'plan_id': 'p1',
      'is_correct': 1,
      'time_ms': 12000,
      'chosen_index': 1,
      'session_id': 's1',
    });

    await attemptsDao.insert({
      'attempt_id': 'a2',
      'question_id': 'q2',
      'timestamp': '2026-02-23T10:00:00.000Z',
      'local_ymd': '2026-02-23',
      'mode': 'drill',
      'plan_id': 'p1',
      'is_correct': 0,
      'time_ms': 15000,
      'chosen_index': 0,
      'session_id': 's1',
    });

    final bySession = await attemptsDao.listBySessionId('s1');
    final byPlanRange = await attemptsDao.listByPlanAndLocalRange(
      planId: 'p1',
      startYmd: '2026-02-22',
      endYmd: '2026-02-22',
    );

    expect(bySession.length, 2);
    expect(byPlanRange.length, 1);
    expect(byPlanRange.first['attempt_id'], 'a1');
  });

  test('upgrade to latest resets schema and removes legacy rows', () async {
    final factory = databaseFactoryFfi;
    final path =
        '${await factory.getDatabasesPath()}/migration_v7_cleanup_${DateTime.now().microsecondsSinceEpoch}.db';

    final legacy = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, version) async {
          await MigrationRunner.onCreate(db, version);
        },
      ),
    );

    await legacy.insert(AppTables.foundationEngines, {
      'engine_id': 'legacy_engine_x',
      'title_ar': 'قديم',
      'description_ar': 'قديم',
      'version': '0',
      'ordering': 999,
      'section': 'quant',
      'is_active': 1,
      'updated_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert(AppTables.foundationAxes, {
      'axis_id': 'legacy_axis_x',
      'engine_id': 'legacy_engine_x',
      'title_ar': 'قديم',
      'description_ar': 'قديم',
      'ordering': 1,
      'kpi_label_ar': 'قديم',
      'updated_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert(AppTables.foundationAxisState, {
      'axis_id': 'legacy_axis_x',
      'engine_id': 'legacy_engine_x',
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
    await legacy.insert(AppTables.foundationSessions, {
      'session_id': 'legacy_sess_x',
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'mode': 'free',
      'policy': null,
      'seed': 1,
      'step_index': 0,
      'started_at': '2026-02-23T00:00:00.000Z',
      'ended_at': null,
      'status': 'active',
      'plan_id': null,
      'block_id': null,
      'target_questions': 1,
      'completed_questions': 0,
    });
    await legacy.insert(AppTables.foundationSessionItems, {
      'session_id': 'legacy_sess_x',
      'step_index': 0,
      'item_id': 'legacy_item_x',
      'item_json': '{}',
      'created_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert(AppTables.foundationAttempts, {
      'attempt_id': 'legacy_att_x',
      'timestamp_iso': '2026-02-23T00:00:00.000Z',
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'session_id': 'legacy_sess_x',
      'template_id': 't',
      'params_json': '{}',
      'chosen_index': 0,
      'correct_index': 0,
      'is_correct': 1,
      'time_ms': 1000,
      'difficulty': 1,
      'error_code': null,
      'scratch_text': null,
      'source': 'session',
      'plan_id': null,
      'block_id': null,
    });
    await legacy.insert(AppTables.foundationEngineState, {
      'engine_id': 'legacy_engine_x',
      'mastery_score': 0,
      'axes_mastered': 0,
      'axes_total': 1,
      'is_mastered': 0,
    });
    await legacy.insert(AppTables.foundationDailyRollup, {
      'rollup_id': 'legacy_rollup_x',
      'date': '2026-02-23',
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'attempts': 1,
      'correct': 1,
      'avg_time_ms': 1000,
      'mastered_today': 0,
    });
    await legacy.insert(AppTables.foundationMisconceptions, {
      'id': 'legacy_misc_x',
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'error_code': 'ERR',
      'count': 1,
      'last_seen_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert('bank_question_axis', {
      'question_id': 'q-legacy',
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'updated_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert('bank_axis_state', {
      'engine_id': 'legacy_engine_x',
      'axis_id': 'legacy_axis_x',
      'attempts_n': 1,
      'correct_n': 1,
      'avg_time_ms': 1000,
      'mastery_score': 100,
      'error_streak': 0,
      'last_attempt_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.insert(AppTables.blocks, {
      'block_id': 'legacy_block_x',
      'plan_id': 'p_legacy',
      'date': '2026-02-23',
      'type': 'foundation',
      'intent': 'learn',
      'duration_min': 10,
      'task_kind': 'new',
      'target_questions': 5,
      'completed_questions': 0,
      'current_question_id': null,
      'task_session_id': null,
      'engine_id': 'legacy_engine_x',
      'engine_policy': 'new',
      'engine_session_id': null,
      'engine_seed': 1,
      'engine_step_index': 0,
      'status': 'planned',
      'generated_by': 'engine',
      'created_at': '2026-02-23T00:00:00.000Z',
    });
    await legacy.close();

    final upgraded = AppDatabase(
      factory: factory,
      explicitPath: path,
      inMemory: false,
    );
    await upgraded.open();

    final leftInFoundation = await upgraded.raw.query(
      AppTables.foundationEngines,
      where: 'engine_id = ?',
      whereArgs: ['legacy_engine_x'],
      limit: 1,
    );
    expect(leftInFoundation, isEmpty);

    final leftInAxes = await upgraded.raw.query(
      AppTables.foundationAxes,
      where: 'engine_id = ?',
      whereArgs: ['legacy_engine_x'],
      limit: 1,
    );
    expect(leftInAxes, isEmpty);

    final leftInSessions = await upgraded.raw.query(
      AppTables.foundationSessions,
      where: 'engine_id = ?',
      whereArgs: ['legacy_engine_x'],
      limit: 1,
    );
    expect(leftInSessions, isEmpty);

    final legacyBankStateTable = await upgraded.raw.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='bank_axis_state'",
    );
    expect(legacyBankStateTable, isEmpty);

    final leftInBankState = await upgraded.raw.query(
      AppTables.bankSkillState,
      limit: 1,
    );
    expect(leftInBankState, isEmpty);

    final cleanedBlock = await upgraded.raw.query(
      AppTables.blocks,
      where: 'block_id = ?',
      whereArgs: ['legacy_block_x'],
      limit: 1,
    );
    expect(cleanedBlock, isEmpty);

    await upgraded.close();
    await factory.deleteDatabase(path);
  });

  test(
    'pre-reset backup can be restored after latest upgrade without reintroducing legacy engines',
    () async {
      final factory = databaseFactoryFfi;
      final path =
          '${await factory.getDatabasesPath()}/migration_v7_backup_restore_${DateTime.now().microsecondsSinceEpoch}.db';

      final legacy = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, version) async {
            await MigrationRunner.onCreate(db, version);
          },
        ),
      );

      await legacy.insert(AppTables.foundationEngines, {
        'engine_id': kPrimaryFoundationEngineId,
        'title_ar': 'معتبر',
        'description_ar': 'معتبر',
        'version': '1',
        'ordering': 1,
        'section': 'quant',
        'is_active': 1,
        'updated_at': '2026-02-23T00:00:00.000Z',
      });
      await legacy.insert(AppTables.foundationEngines, {
        'engine_id': 'legacy_engine_x',
        'title_ar': 'قديم',
        'description_ar': 'قديم',
        'version': '0',
        'ordering': 999,
        'section': 'quant',
        'is_active': 1,
        'updated_at': '2026-02-23T00:00:00.000Z',
      });
      await legacy.insert(AppTables.foundationSessions, {
        'session_id': 'valid_sess_x',
        'engine_id': kPrimaryFoundationEngineId,
        'axis_id': 'axis:sop',
        'mode': 'free',
        'policy': null,
        'seed': 1,
        'step_index': 0,
        'started_at': '2026-02-23T00:00:00.000Z',
        'ended_at': null,
        'status': 'active',
        'plan_id': null,
        'block_id': null,
        'target_questions': 2,
        'completed_questions': 0,
      });
      await legacy.insert(AppTables.foundationSessions, {
        'session_id': 'legacy_sess_x',
        'engine_id': 'legacy_engine_x',
        'axis_id': 'legacy_axis_x',
        'mode': 'free',
        'policy': null,
        'seed': 2,
        'step_index': 0,
        'started_at': '2026-02-23T00:00:00.000Z',
        'ended_at': null,
        'status': 'active',
        'plan_id': null,
        'block_id': null,
        'target_questions': 1,
        'completed_questions': 0,
      });
      await legacy.insert(AppTables.foundationSessionItems, {
        'session_id': 'valid_sess_x',
        'step_index': 0,
        'item_id': 'valid_item_x',
        'item_json': '{}',
        'created_at': '2026-02-23T00:00:00.000Z',
      });
      await legacy.insert(AppTables.foundationSessionItems, {
        'session_id': 'legacy_sess_x',
        'step_index': 0,
        'item_id': 'legacy_item_x',
        'item_json': '{}',
        'created_at': '2026-02-23T00:00:00.000Z',
      });
      await legacy.insert(AppTables.foundationAttempts, {
        'attempt_id': 'valid_att_x',
        'timestamp_iso': '2026-02-23T00:00:00.000Z',
        'engine_id': kPrimaryFoundationEngineId,
        'axis_id': 'axis:sop',
        'session_id': 'valid_sess_x',
        'template_id': 't',
        'params_json': '{}',
        'chosen_index': 0,
        'correct_index': 0,
        'is_correct': 1,
        'time_ms': 1000,
        'difficulty': 1,
        'error_code': null,
        'scratch_text': null,
        'source': 'session',
        'plan_id': null,
        'block_id': null,
      });
      await legacy.insert(AppTables.foundationAttempts, {
        'attempt_id': 'legacy_att_x',
        'timestamp_iso': '2026-02-23T00:00:00.000Z',
        'engine_id': 'legacy_engine_x',
        'axis_id': 'legacy_axis_x',
        'session_id': 'legacy_sess_x',
        'template_id': 't',
        'params_json': '{}',
        'chosen_index': 0,
        'correct_index': 0,
        'is_correct': 1,
        'time_ms': 1000,
        'difficulty': 1,
        'error_code': null,
        'scratch_text': null,
        'source': 'session',
        'plan_id': null,
        'block_id': null,
      });
      await legacy.insert(AppTables.blocks, {
        'block_id': 'legacy_block_x',
        'plan_id': 'p_legacy',
        'date': '2026-02-23',
        'type': 'foundation',
        'intent': 'learn',
        'duration_min': 10,
        'task_kind': 'new',
        'target_questions': 5,
        'completed_questions': 0,
        'current_question_id': null,
        'task_session_id': null,
        'engine_id': 'legacy_engine_x',
        'engine_policy': 'new',
        'engine_session_id': 'legacy_sess_x',
        'engine_seed': 1,
        'engine_step_index': 0,
        'status': 'planned',
        'generated_by': 'engine',
        'created_at': '2026-02-23T00:00:00.000Z',
      });

      Future<Map<String, Object?>> tableDump(String table) async {
        final columnsInfo = await legacy.rawQuery('PRAGMA table_info($table)');
        final columns = columnsInfo
            .map((c) => c['name'] as String?)
            .whereType<String>()
            .toList(growable: false);
        final rows = await legacy.query(table);
        return <String, Object?>{
          'name': table,
          'columns': columns,
          'rows': rows.map((r) => Map<String, Object?>.from(r)).toList(),
        };
      }

      final preResetPayload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 23).toIso8601String(),
        'tables': [
          await tableDump(AppTables.foundationEngines),
          await tableDump(AppTables.foundationSessions),
          await tableDump(AppTables.foundationSessionItems),
          await tableDump(AppTables.foundationAttempts),
          await tableDump(AppTables.blocks),
        ],
      });

      await legacy.close();

      final upgraded = AppDatabase(
        factory: factory,
        explicitPath: path,
        inMemory: false,
      );
      await upgraded.open();

      final service = BackupService(upgraded);
      await service.importJson(
        preResetPayload,
        strategy: BackupRestoreStrategy.replace,
      );

      final engines = await upgraded.raw.query(
        AppTables.foundationEngines,
        orderBy: 'engine_id ASC',
      );
      expect(
        engines.map((e) => e['engine_id']),
        contains(kPrimaryFoundationEngineId),
      );
      expect(
        engines.map((e) => e['engine_id']),
        isNot(contains('legacy_engine_x')),
      );

      final sessions = await upgraded.raw.query(
        AppTables.foundationSessions,
        orderBy: 'session_id ASC',
      );
      expect(sessions.map((s) => s['session_id']), contains('valid_sess_x'));
      expect(
        sessions.map((s) => s['session_id']),
        isNot(contains('legacy_sess_x')),
      );

      final items = await upgraded.raw.query(
        AppTables.foundationSessionItems,
        orderBy: 'item_id ASC',
      );
      expect(items.map((i) => i['item_id']), contains('valid_item_x'));
      expect(items.map((i) => i['item_id']), isNot(contains('legacy_item_x')));

      final attempts = await upgraded.raw.query(
        AppTables.foundationAttempts,
        orderBy: 'attempt_id ASC',
      );
      expect(attempts.map((a) => a['attempt_id']), contains('valid_att_x'));
      expect(
        attempts.map((a) => a['attempt_id']),
        isNot(contains('legacy_att_x')),
      );

      final legacyBlock = await upgraded.raw.query(
        AppTables.blocks,
        where: 'block_id = ?',
        whereArgs: ['legacy_block_x'],
        limit: 1,
      );
      expect(legacyBlock, isNotEmpty);
      expect(legacyBlock.first['engine_id'], isNull);
      expect(legacyBlock.first['engine_policy'], isNull);
      expect(legacyBlock.first['engine_seed'], isNull);
      expect(legacyBlock.first['engine_step_index'], isNull);

      await upgraded.close();
      await factory.deleteDatabase(path);
    },
  );
}
