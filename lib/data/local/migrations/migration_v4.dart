import 'package:sqflite/sqflite.dart';

class MigrationV4 {
  static const int version = 4;

  static Future<void> apply(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_sessions (
        session_id TEXT PRIMARY KEY,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        status TEXT NOT NULL,
        round_index INTEGER NOT NULL,
        current_item_index INTEGER NOT NULL,
        total_items_planned INTEGER NOT NULL,
        planned_items_json TEXT NOT NULL,
        mode TEXT NOT NULL,
        source TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_sessions_status_started ON axis_eval_sessions(status, started_at)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_attempts (
        attempt_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        round_index INTEGER NOT NULL,
        difficulty_level INTEGER NOT NULL,
        chosen_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_attempts_session ON axis_eval_attempts(session_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_attempts_session_axis ON axis_eval_attempts(session_id, axis_id)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_axis_state (
        id TEXT PRIMARY KEY,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        attempts_n INTEGER NOT NULL,
        correct_n INTEGER NOT NULL,
        consecutive_correct INTEGER NOT NULL,
        consecutive_wrong INTEGER NOT NULL,
        difficulty_level INTEGER NOT NULL,
        mastery_score REAL NOT NULL,
        trend TEXT NOT NULL,
        final_label TEXT NOT NULL,
        last_session_id TEXT,
        last_attempt_at TEXT
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_axis_eval_axis_state_unique ON axis_eval_axis_state(engine_id, axis_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_axis_state_label ON axis_eval_axis_state(final_label)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_reports (
        report_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        weak_axes_json TEXT NOT NULL,
        hard_axes_json TEXT NOT NULL,
        mastered_axes_json TEXT NOT NULL,
        insufficient_axes_json TEXT NOT NULL,
        summary_json TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_reports_session_created ON axis_eval_reports(session_id, created_at)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_recommendations (
        recommendation_id TEXT PRIMARY KEY,
        report_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        priority INTEGER NOT NULL,
        title_ar TEXT NOT NULL,
        body_ar TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_recommendations_report_priority ON axis_eval_recommendations(report_id, priority)',
    );
  }
}
