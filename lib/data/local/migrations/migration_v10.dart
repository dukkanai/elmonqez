import 'package:sqflite/sqflite.dart';

class MigrationV10 {
  static const int version = 10;

  static Future<void> apply(Database db) async {
    // Bank cutover: remove legacy axis/engine-coupled bank tables.
    await db.execute('DROP TABLE IF EXISTS bank_question_axis');
    await db.execute('DROP TABLE IF EXISTS bank_axis_state');
    await db.execute('DROP TABLE IF EXISTS bank_exam_sessions');

    // Keep axis-eval mapping but separate it from bank naming/domain.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_eval_question_links (
        question_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (question_id, engine_id, axis_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_axis_eval_question_links_engine_axis ON axis_eval_question_links(engine_id, axis_id)',
    );

    // Standalone bank questions.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bank_questions (
        question_id TEXT PRIMARY KEY,
        skill_key TEXT NOT NULL,
        difficulty_level INTEGER NOT NULL,
        image_asset_path TEXT NOT NULL,
        choices_json TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        is_leak INTEGER NOT NULL,
        is_high_frequency INTEGER NOT NULL,
        added_in_version TEXT NOT NULL,
        exposure_count INTEGER NOT NULL DEFAULT 0,
        avg_time_ms INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bank_questions_skill_active ON bank_questions(skill_key, is_active)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bank_questions_leak_freq ON bank_questions(is_leak, is_high_frequency, exposure_count)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bank_sessions (
        session_id TEXT PRIMARY KEY,
        mode TEXT NOT NULL,
        skill_key TEXT,
        status TEXT NOT NULL,
        question_ids_json TEXT NOT NULL,
        answers_json TEXT NOT NULL,
        current_index INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        completed_at TEXT,
        summary_json TEXT NOT NULL,
        source TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bank_sessions_status_updated ON bank_sessions(status, updated_at)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bank_attempts (
        attempt_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        skill_key TEXT NOT NULL,
        difficulty_level INTEGER NOT NULL,
        chosen_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bank_attempts_session_ts ON bank_attempts(session_id, timestamp)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bank_attempts_skill_diff ON bank_attempts(skill_key, difficulty_level)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bank_skill_state (
        skill_key TEXT PRIMARY KEY,
        attempts_n INTEGER NOT NULL,
        correct_n INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        mastery_score REAL NOT NULL,
        difficulty_level INTEGER NOT NULL,
        last_attempt_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bank_student_state (
        id TEXT PRIMARY KEY,
        bank_level TEXT NOT NULL,
        progress_pct INTEGER NOT NULL,
        mastery_score REAL NOT NULL,
        total_attempts INTEGER NOT NULL,
        correct_attempts INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        last_updated_at TEXT NOT NULL
      )
    ''');
  }
}
