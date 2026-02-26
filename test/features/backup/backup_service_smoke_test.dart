import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/features/backup/application/backup_service.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late BackupService service;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    await db.open();
    service = BackupService(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('exports and imports json snapshot', () async {
    await db.raw.insert('plans', {
      'plan_id': 'bkp-plan',
      'strategy_id': 'demo',
      'preset_id': 'demo',
      'plan_type': 'general',
      'target_id': null,
      'title': 'backup',
      'study_days_json': '[0,1,2]',
      'daily_minutes': 30,
      'start_date': '2026-02-22',
      'duration_days': 7,
      'end_date': null,
      'weekly_goal_min': null,
      'target': null,
      'state': 'active',
      'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'rebalance_policy': 'balanced',
    });

    final jsonPayload = await service.exportJson();
    final decoded = jsonDecode(jsonPayload) as Map<String, dynamic>;
    expect(decoded['tables'], isA<List<dynamic>>());

    await db.clearAllTables();
    var rows = await db.raw.query('plans');
    expect(rows, isEmpty);

    await service.importJson(jsonPayload);
    rows = await db.raw.query('plans');
    expect(rows.length, 1);
    expect(rows.first['plan_id'], 'bkp-plan');
  });

  test('merge strategy does not delete unrelated tables', () async {
    await db.raw.insert('plans', {
      'plan_id': 'old-plan',
      'strategy_id': 'demo',
      'preset_id': 'demo',
      'plan_type': 'general',
      'target_id': null,
      'title': 'old',
      'study_days_json': '[0,1,2]',
      'daily_minutes': 30,
      'start_date': '2026-02-22',
      'duration_days': 7,
      'end_date': null,
      'weekly_goal_min': null,
      'target': null,
      'state': 'active',
      'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'rebalance_policy': 'balanced',
    });
    await db.raw.insert('updates_meta', {
      'id': 'meta-1',
      'enabled': 1,
      'url': 'https://example.com',
      'last_checked_at': null,
      'current_version': '1.0.0',
      'fail_count': 0,
      'backoff_until': null,
    });

    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'plans',
          'columns': [
            'plan_id',
            'strategy_id',
            'preset_id',
            'plan_type',
            'target_id',
            'title',
            'study_days_json',
            'daily_minutes',
            'start_date',
            'duration_days',
            'end_date',
            'weekly_goal_min',
            'target',
            'state',
            'created_at',
            'rebalance_policy',
          ],
          'rows': [
            {
              'plan_id': 'new-plan',
              'strategy_id': 'demo',
              'preset_id': 'demo',
              'plan_type': 'general',
              'target_id': null,
              'title': 'new',
              'study_days_json': '[0,1,2]',
              'daily_minutes': 60,
              'start_date': '2026-02-22',
              'duration_days': 7,
              'end_date': null,
              'weekly_goal_min': null,
              'target': null,
              'state': 'active',
              'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              'rebalance_policy': 'balanced',
            },
          ],
        },
      ],
    });

    await service.importJson(payload);

    final plans = await db.raw.query('plans');
    final updates = await db.raw.query('updates_meta');
    expect(
      plans.map((r) => r['plan_id']),
      containsAll(<Object?>['old-plan', 'new-plan']),
    );
    expect(updates, hasLength(1));
    expect(updates.first['id'], 'meta-1');
  });

  test('replace strategy deletes only tables present in payload', () async {
    await db.raw.insert('plans', {
      'plan_id': 'old-plan',
      'strategy_id': 'demo',
      'preset_id': 'demo',
      'plan_type': 'general',
      'target_id': null,
      'title': 'old',
      'study_days_json': '[0,1,2]',
      'daily_minutes': 30,
      'start_date': '2026-02-22',
      'duration_days': 7,
      'end_date': null,
      'weekly_goal_min': null,
      'target': null,
      'state': 'active',
      'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'rebalance_policy': 'balanced',
    });
    await db.raw.insert('updates_meta', {
      'id': 'meta-1',
      'enabled': 1,
      'url': 'https://example.com',
      'last_checked_at': null,
      'current_version': '1.0.0',
      'fail_count': 0,
      'backoff_until': null,
    });

    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'plans',
          'columns': [
            'plan_id',
            'strategy_id',
            'preset_id',
            'plan_type',
            'target_id',
            'title',
            'study_days_json',
            'daily_minutes',
            'start_date',
            'duration_days',
            'end_date',
            'weekly_goal_min',
            'target',
            'state',
            'created_at',
            'rebalance_policy',
          ],
          'rows': [
            {
              'plan_id': 'new-plan',
              'strategy_id': 'demo',
              'preset_id': 'demo',
              'plan_type': 'general',
              'target_id': null,
              'title': 'new',
              'study_days_json': '[0,1,2]',
              'daily_minutes': 60,
              'start_date': '2026-02-22',
              'duration_days': 7,
              'end_date': null,
              'weekly_goal_min': null,
              'target': null,
              'state': 'active',
              'created_at': DateTime.utc(2026, 2, 22).toIso8601String(),
              'rebalance_policy': 'balanced',
            },
          ],
        },
      ],
    });

    await service.importJson(payload, strategy: BackupRestoreStrategy.replace);

    final plans = await db.raw.query('plans');
    final updates = await db.raw.query('updates_meta');
    expect(plans, hasLength(1));
    expect(plans.first['plan_id'], 'new-plan');
    expect(updates, hasLength(1));
    expect(updates.first['id'], 'meta-1');
  });

  test('drops unknown columns from payload safely', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'updates_meta',
          'columns': [
            'id',
            'enabled',
            'url',
            'last_checked_at',
            'current_version',
            'fail_count',
            'backoff_until',
            'unknown_column',
          ],
          'rows': [
            {
              'id': 'meta-2',
              'enabled': 1,
              'url': 'https://example.com',
              'last_checked_at': null,
              'current_version': '1.0.1',
              'fail_count': 0,
              'backoff_until': null,
              'unknown_column': 'ignored',
            },
          ],
        },
      ],
    });

    await service.importJson(payload);

    final rows = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['meta-2'],
    );
    expect(rows, hasLength(1));
    expect(rows.first.containsKey('unknown_column'), isFalse);
  });

  test('rejects invalid payload shape before import', () async {
    await expectLater(
      () => service.importJson(
        '{"schema_version":1,"exported_at":"2026-02-22T00:00:00Z","tables":[{"name":"plans","columns":[],"rows":[]}]}',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects payload without known tables', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'exported_at': DateTime.utc(2026, 2, 22).toIso8601String(),
      'tables': [
        {
          'name': 'unknown_table',
          'columns': ['id'],
          'rows': [
            {'id': 1},
          ],
        },
      ],
    });
    await expectLater(
      () => service.importJson(payload),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'keeps only valid question rows that match strict bank contract',
    () async {
      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 23).toIso8601String(),
        'tables': [
          {
            'name': 'questions',
            'columns': [
              'question_id',
              'type',
              'skill_tags_json',
              'is_high_frequency',
              'prompt',
              'figure_url',
              'figure_alt',
              'choices_json',
              'correct_index',
              'is_leak',
              'added_in_version',
              'exposure_count',
              'avg_time_ms',
            ],
            'rows': [
              {
                'question_id': 'q-valid',
                'type': 'mcq',
                'skill_tags_json': '["arithmetic"]',
                'is_high_frequency': 1,
                'prompt': '2 + 2 = ؟',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3","4"]',
                'correct_index': 3,
                'is_leak': 0,
                'added_in_version': 'v1',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
              {
                'question_id': 'q-bad-choices',
                'type': 'mcq',
                'skill_tags_json': '["arithmetic"]',
                'is_high_frequency': 0,
                'prompt': 'سؤال غير صالح',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3"]',
                'correct_index': 2,
                'is_leak': 0,
                'added_in_version': 'v1',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
              {
                'question_id': 'q-bad-skill',
                'type': 'mcq',
                'skill_tags_json': '["legacy_skill"]',
                'is_high_frequency': 0,
                'prompt': 'سؤال غير صالح',
                'figure_url': null,
                'figure_alt': null,
                'choices_json': '["1","2","3","4"]',
                'correct_index': 0,
                'is_leak': 0,
                'added_in_version': 'v1',
                'exposure_count': 0,
                'avg_time_ms': 0,
              },
            ],
          },
        ],
      });

      await service.importJson(
        payload,
        strategy: BackupRestoreStrategy.replace,
      );

      final rows = await db.raw.query('questions', orderBy: 'question_id ASC');
      expect(rows, hasLength(1));
      expect(rows.first['question_id'], 'q-valid');
    },
  );

  test(
    'sanitizes axis_eval_question_links rows with strict identity checks',
    () async {
      final payload = jsonEncode({
        'schema_version': 1,
        'format_version': 2,
        'exported_at': DateTime.utc(2026, 2, 23).toIso8601String(),
        'tables': [
          {
            'name': 'axis_eval_question_links',
            'columns': ['question_id', 'engine_id', 'axis_id', 'updated_at'],
            'rows': [
              {
                'question_id': 'q-valid',
                'engine_id': kPrimaryFoundationEngineId,
                'axis_id': 'axis:arith_numbers',
                'updated_at': DateTime.utc(2026, 2, 23).toIso8601String(),
              },
              {
                'question_id': '',
                'engine_id': kPrimaryFoundationEngineId,
                'axis_id': 'axis:arith_numbers',
                'updated_at': DateTime.utc(2026, 2, 23).toIso8601String(),
              },
              {
                'question_id': 'q-invalid-engine',
                'engine_id': 'legacy_engine_x',
                'axis_id': 'axis:arith_numbers',
                'updated_at': DateTime.utc(2026, 2, 23).toIso8601String(),
              },
            ],
          },
        ],
      });

      await service.importJson(
        payload,
        strategy: BackupRestoreStrategy.replace,
      );

      final rows = await db.raw.query(
        'axis_eval_question_links',
        orderBy: 'question_id ASC',
      );
      expect(rows, hasLength(1));
      expect(rows.first['question_id'], 'q-valid');
    },
  );

  test('sanitizes legacy foundation engine rows during import', () async {
    final payload = jsonEncode({
      'schema_version': 1,
      'format_version': 2,
      'exported_at': DateTime.utc(2026, 2, 23).toIso8601String(),
      'tables': [
        {
          'name': 'foundation_sessions',
          'columns': [
            'session_id',
            'engine_id',
            'axis_id',
            'mode',
            'policy',
            'seed',
            'step_index',
            'started_at',
            'ended_at',
            'status',
            'plan_id',
            'block_id',
            'target_questions',
            'completed_questions',
          ],
          'rows': [
            {
              'session_id': 's-valid',
              'engine_id': kPrimaryFoundationEngineId,
              'axis_id': 'axis:sop',
              'mode': 'free',
              'policy': null,
              'seed': 1,
              'step_index': 0,
              'started_at': DateTime.utc(2026, 2, 23).toIso8601String(),
              'ended_at': null,
              'status': 'active',
              'plan_id': null,
              'block_id': null,
              'target_questions': 5,
              'completed_questions': 0,
            },
            {
              'session_id': 's-legacy',
              'engine_id': 'legacy_engine_x',
              'axis_id': 'legacy_axis_x',
              'mode': 'free',
              'policy': null,
              'seed': 2,
              'step_index': 0,
              'started_at': DateTime.utc(2026, 2, 23).toIso8601String(),
              'ended_at': null,
              'status': 'active',
              'plan_id': null,
              'block_id': null,
              'target_questions': 5,
              'completed_questions': 0,
            },
          ],
        },
        {
          'name': 'foundation_session_items',
          'columns': [
            'session_id',
            'step_index',
            'item_id',
            'item_json',
            'created_at',
          ],
          'rows': [
            {
              'session_id': 's-valid',
              'step_index': 0,
              'item_id': 'item-valid',
              'item_json': '{}',
              'created_at': DateTime.utc(2026, 2, 23).toIso8601String(),
            },
            {
              'session_id': 's-legacy',
              'step_index': 0,
              'item_id': 'item-legacy',
              'item_json': '{}',
              'created_at': DateTime.utc(2026, 2, 23).toIso8601String(),
            },
          ],
        },
        {
          'name': 'foundation_attempts',
          'columns': [
            'attempt_id',
            'timestamp_iso',
            'engine_id',
            'axis_id',
            'session_id',
            'template_id',
            'params_json',
            'chosen_index',
            'correct_index',
            'is_correct',
            'time_ms',
            'difficulty',
            'error_code',
            'scratch_text',
            'source',
            'plan_id',
            'block_id',
          ],
          'rows': [
            {
              'attempt_id': 'a-valid',
              'timestamp_iso': DateTime.utc(2026, 2, 23).toIso8601String(),
              'engine_id': kPrimaryFoundationEngineId,
              'axis_id': 'axis:sop',
              'session_id': 's-valid',
              'template_id': 'tpl',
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
            },
            {
              'attempt_id': 'a-legacy',
              'timestamp_iso': DateTime.utc(2026, 2, 23).toIso8601String(),
              'engine_id': 'legacy_engine_x',
              'axis_id': 'legacy_axis_x',
              'session_id': 's-legacy',
              'template_id': 'tpl',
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
            },
          ],
        },
        {
          'name': 'blocks',
          'columns': [
            'block_id',
            'plan_id',
            'date',
            'type',
            'intent',
            'duration_min',
            'task_kind',
            'target_questions',
            'completed_questions',
            'current_question_id',
            'task_session_id',
            'engine_id',
            'engine_policy',
            'engine_session_id',
            'engine_seed',
            'engine_step_index',
            'status',
            'generated_by',
            'created_at',
          ],
          'rows': [
            {
              'block_id': 'block-valid',
              'plan_id': 'p1',
              'date': '2026-02-23',
              'type': 'foundation',
              'intent': 'learn',
              'duration_min': 10,
              'task_kind': 'new',
              'target_questions': 5,
              'completed_questions': 0,
              'current_question_id': null,
              'task_session_id': null,
              'engine_id': kPrimaryFoundationEngineId,
              'engine_policy': 'new',
              'engine_session_id': 's-valid',
              'engine_seed': 1,
              'engine_step_index': 0,
              'status': 'planned',
              'generated_by': 'engine',
              'created_at': DateTime.utc(2026, 2, 23).toIso8601String(),
            },
            {
              'block_id': 'block-legacy',
              'plan_id': 'p1',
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
              'engine_session_id': 's-legacy',
              'engine_seed': 2,
              'engine_step_index': 0,
              'status': 'planned',
              'generated_by': 'engine',
              'created_at': DateTime.utc(2026, 2, 23).toIso8601String(),
            },
          ],
        },
      ],
    });

    await service.importJson(payload, strategy: BackupRestoreStrategy.replace);

    final sessions = await db.raw.query(
      'foundation_sessions',
      orderBy: 'session_id ASC',
    );
    expect(sessions, hasLength(1));
    expect(sessions.first['session_id'], 's-valid');

    final sessionItems = await db.raw.query(
      'foundation_session_items',
      orderBy: 'item_id ASC',
    );
    expect(sessionItems, hasLength(1));
    expect(sessionItems.first['item_id'], 'item-valid');

    final attempts = await db.raw.query(
      'foundation_attempts',
      orderBy: 'attempt_id ASC',
    );
    expect(attempts, hasLength(1));
    expect(attempts.first['attempt_id'], 'a-valid');

    final legacyBlock = await db.raw.query(
      'blocks',
      where: 'block_id = ?',
      whereArgs: ['block-legacy'],
      limit: 1,
    );
    expect(legacyBlock, hasLength(1));
    expect(legacyBlock.first['engine_id'], isNull);
    expect(legacyBlock.first['engine_policy'], isNull);
    expect(legacyBlock.first['engine_seed'], isNull);
    expect(legacyBlock.first['engine_step_index'], isNull);
  });
}
