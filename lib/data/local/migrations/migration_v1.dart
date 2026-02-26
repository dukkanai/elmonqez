import 'package:sqflite/sqflite.dart';

class MigrationV1 {
  static const int version = 1;

  static Future<void> apply(Database db) async {
    // Core bank and telemetry.
    await db.execute('''
      CREATE TABLE questions (
        question_id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        skill_tags_json TEXT NOT NULL,
        is_high_frequency INTEGER,
        prompt TEXT NOT NULL,
        figure_url TEXT,
        figure_alt TEXT,
        choices_json TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        is_leak INTEGER,
        added_in_version TEXT NOT NULL,
        exposure_count INTEGER NOT NULL DEFAULT 0,
        avg_time_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_questions_is_leak ON questions(is_leak)',
    );

    await db.execute('''
      CREATE TABLE attempts (
        attempt_id TEXT PRIMARY KEY,
        question_id TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        local_ymd TEXT,
        mode TEXT NOT NULL,
        plan_id TEXT,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        chosen_index INTEGER NOT NULL,
        session_id TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_attempts_question_id ON attempts(question_id)',
    );
    await db.execute(
      'CREATE INDEX idx_attempts_plan_ts ON attempts(plan_id, timestamp)',
    );
    await db.execute(
      'CREATE INDEX idx_attempts_plan_local_day ON attempts(plan_id, local_ymd)',
    );

    await db.execute('''
      CREATE TABLE skills (
        skill_id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        section TEXT NOT NULL,
        theta REAL NOT NULL,
        speed_index REAL NOT NULL,
        stability REAL NOT NULL,
        mastery_score REAL NOT NULL,
        last_practiced_at TEXT,
        review_stage INTEGER,
        next_review_at TEXT,
        attempts_n INTEGER NOT NULL,
        correct_n INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_skills_section_kind ON skills(section, kind)',
    );

    await db.execute('''
      CREATE TABLE updates_meta (
        id TEXT PRIMARY KEY,
        enabled INTEGER NOT NULL,
        url TEXT NOT NULL,
        last_checked_at TEXT,
        current_version TEXT,
        fail_count INTEGER NOT NULL,
        backoff_until TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE update_audit (
        audit_id TEXT PRIMARY KEY,
        timestamp TEXT NOT NULL,
        event TEXT NOT NULL,
        url TEXT,
        version TEXT,
        inserted INTEGER,
        rejected INTEGER,
        reason TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_update_audit_timestamp ON update_audit(timestamp)',
    );

    // Planner.
    await db.execute('''
      CREATE TABLE plans (
        plan_id TEXT PRIMARY KEY,
        strategy_id TEXT NOT NULL,
        preset_id TEXT NOT NULL,
        plan_type TEXT,
        target_id TEXT,
        title TEXT,
        study_days_json TEXT NOT NULL,
        daily_minutes INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        duration_days INTEGER,
        end_date TEXT,
        weekly_goal_min INTEGER,
        target INTEGER,
        state TEXT NOT NULL,
        created_at TEXT NOT NULL,
        rebalance_policy TEXT
      )
    ''');

    await db.execute('CREATE INDEX idx_plans_state ON plans(state)');

    await db.execute('''
      CREATE TABLE blocks (
        block_id TEXT PRIMARY KEY,
        plan_id TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        intent TEXT NOT NULL,
        duration_min INTEGER NOT NULL,
        task_kind TEXT,
        target_questions INTEGER,
        completed_questions INTEGER,
        current_question_id TEXT,
        task_session_id TEXT,
        engine_id TEXT,
        engine_policy TEXT,
        engine_session_id TEXT,
        engine_seed INTEGER,
        engine_step_index INTEGER,
        status TEXT NOT NULL,
        generated_by TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_blocks_plan_date ON blocks(plan_id, date)',
    );

    // Foundation.
    await db.execute('''
      CREATE TABLE foundation_engines (
        engine_id TEXT PRIMARY KEY,
        title_ar TEXT NOT NULL,
        description_ar TEXT NOT NULL,
        version TEXT NOT NULL,
        ordering INTEGER NOT NULL,
        section TEXT NOT NULL,
        is_active INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE foundation_axes (
        axis_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        title_ar TEXT NOT NULL,
        description_ar TEXT NOT NULL,
        ordering INTEGER NOT NULL,
        kpi_label_ar TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (engine_id, axis_id)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_foundation_axes_engine_order ON foundation_axes(engine_id, ordering)',
    );

    await db.execute('''
      CREATE TABLE foundation_axis_state (
        axis_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        mastery_score REAL NOT NULL,
        stability_days INTEGER NOT NULL,
        difficulty_level INTEGER NOT NULL,
        total_attempts INTEGER NOT NULL,
        correct_attempts INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        last_practiced_at TEXT,
        last_mastered_at TEXT,
        is_mastered INTEGER NOT NULL,
        PRIMARY KEY (engine_id, axis_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE foundation_sessions (
        session_id TEXT PRIMARY KEY,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        mode TEXT NOT NULL,
        policy TEXT,
        seed INTEGER NOT NULL,
        step_index INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        status TEXT NOT NULL,
        plan_id TEXT,
        block_id TEXT,
        target_questions INTEGER,
        completed_questions INTEGER
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_foundation_sessions_engine_started ON foundation_sessions(engine_id, started_at)',
    );

    await db.execute('''
      CREATE TABLE foundation_attempts (
        attempt_id TEXT PRIMARY KEY,
        timestamp_iso TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        session_id TEXT NOT NULL,
        template_id TEXT NOT NULL,
        params_json TEXT NOT NULL,
        chosen_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        difficulty INTEGER NOT NULL,
        error_code TEXT,
        scratch_text TEXT,
        source TEXT NOT NULL,
        plan_id TEXT,
        block_id TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_foundation_attempts_engine_axis_ts ON foundation_attempts(engine_id, axis_id, timestamp_iso)',
    );
    await db.execute(
      'CREATE INDEX idx_foundation_attempts_plan ON foundation_attempts(plan_id)',
    );

    await db.execute('''
      CREATE TABLE bank_question_axis (
        question_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (question_id, engine_id, axis_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_bank_question_axis_engine_axis ON bank_question_axis(engine_id, axis_id)',
    );

    await db.execute('''
      CREATE TABLE bank_axis_state (
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        attempts_n INTEGER NOT NULL,
        correct_n INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        mastery_score REAL NOT NULL,
        error_streak INTEGER NOT NULL,
        last_attempt_at TEXT,
        PRIMARY KEY (engine_id, axis_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE bank_exam_sessions (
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
      'CREATE INDEX idx_bank_exam_sessions_status_updated ON bank_exam_sessions(status, updated_at)',
    );

    await db.execute('''
      CREATE TABLE foundation_engine_state (
        engine_id TEXT PRIMARY KEY,
        mastery_score REAL NOT NULL,
        axes_mastered INTEGER NOT NULL,
        axes_total INTEGER NOT NULL,
        is_mastered INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE foundation_daily_rollup (
        rollup_id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        attempts INTEGER NOT NULL,
        correct INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        mastered_today INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_foundation_daily_rollup_axis_date ON foundation_daily_rollup(axis_id, date)',
    );
    await db.execute(
      'CREATE INDEX idx_foundation_daily_rollup_engine_date ON foundation_daily_rollup(engine_id, date)',
    );

    await db.execute('''
      CREATE TABLE foundation_misconceptions (
        id TEXT PRIMARY KEY,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        error_code TEXT NOT NULL,
        count INTEGER NOT NULL,
        last_seen_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_foundation_misconceptions_axis_error ON foundation_misconceptions(axis_id, error_code)',
    );

    await db.execute('''
      CREATE TABLE mock_sessions (
        mock_id TEXT PRIMARY KEY,
        preset_id TEXT NOT NULL,
        pattern TEXT NOT NULL,
        section_minutes INTEGER NOT NULL,
        sections_count INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        status TEXT NOT NULL,
        current_section_index INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_mock_sessions_status_started ON mock_sessions(status, started_at)',
    );

    await db.execute('''
      CREATE TABLE mock_sections (
        section_id TEXT PRIMARY KEY,
        mock_id TEXT NOT NULL,
        section_index INTEGER NOT NULL,
        section TEXT NOT NULL,
        duration_min INTEGER NOT NULL,
        questions_total INTEGER NOT NULL,
        started_at TEXT,
        ended_at TEXT,
        status TEXT NOT NULL,
        question_ids_json TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_mock_sections_mock ON mock_sections(mock_id)',
    );

    await db.execute('''
      CREATE TABLE app_events (
        event_id TEXT PRIMARY KEY,
        timestamp TEXT NOT NULL,
        category TEXT NOT NULL,
        event TEXT NOT NULL,
        ref_id TEXT,
        details TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_app_events_timestamp ON app_events(timestamp)',
    );

    await db.execute('''
      CREATE TABLE question_shape_bookmarks (
        shape_id TEXT PRIMARY KEY,
        section TEXT NOT NULL,
        question_type TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        marked_count INTEGER NOT NULL,
        first_marked_at TEXT NOT NULL,
        last_marked_at TEXT NOT NULL,
        source TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_question_shape_bookmarks_engine_axis ON question_shape_bookmarks(engine_id, axis_id)',
    );
    await db.execute(
      'CREATE INDEX idx_question_shape_bookmarks_marked ON question_shape_bookmarks(last_marked_at)',
    );

    await db.execute('''
      CREATE TABLE placement_sessions (
        session_id TEXT PRIMARY KEY,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        status TEXT NOT NULL,
        question_ids_json TEXT NOT NULL,
        screening_count INTEGER NOT NULL,
        current_index INTEGER NOT NULL,
        stage2_built INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_placement_sessions_status_started ON placement_sessions(status, started_at)',
    );

    await db.execute('''
      CREATE TABLE placement_attempts (
        attempt_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        chosen_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_placement_attempts_session ON placement_attempts(session_id)',
    );
    await db.execute(
      'CREATE INDEX idx_placement_attempts_session_axis ON placement_attempts(session_id, axis_id)',
    );
    await db.execute(
      'CREATE INDEX idx_placement_attempts_session_engine ON placement_attempts(session_id, engine_id)',
    );

    await db.execute('''
      CREATE TABLE placement_axis_scores (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        engine_id TEXT NOT NULL,
        axis_id TEXT NOT NULL,
        attempts INTEGER NOT NULL,
        correct INTEGER NOT NULL,
        avg_time_ms INTEGER NOT NULL,
        score REAL NOT NULL,
        confidence TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_placement_axis_scores_session_score ON placement_axis_scores(session_id, score)',
    );
    await db.execute(
      'CREATE INDEX idx_placement_axis_scores_session_axis ON placement_axis_scores(session_id, axis_id)',
    );

    await db.execute('''
      CREATE TABLE placement_reports (
        report_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        overall_score REAL NOT NULL,
        weak_axes_json TEXT NOT NULL,
        strong_axes_json TEXT NOT NULL,
        summary_json TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_placement_reports_session_created ON placement_reports(session_id, created_at)',
    );
  }
}
