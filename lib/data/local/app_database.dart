import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/config/app_constants.dart';
import 'migrations/migration_runner.dart';

class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    String? explicitPath,
    bool inMemory = false,
  }) : _factory = factory ?? databaseFactory,
       _explicitPath = explicitPath,
       _inMemory = inMemory;

  final DatabaseFactory _factory;
  final String? _explicitPath;
  final bool _inMemory;

  Database? _db;

  bool get isOpen => _db != null;

  Database get raw {
    final db = _db;
    if (db == null) {
      throw StateError('Database is not open');
    }
    return db;
  }

  Future<void> open() async {
    if (_db != null) return;

    final dbPath = await _resolvePath();

    _db = await _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: MigrationRunner.latestVersion,
        onCreate: MigrationRunner.onCreate,
        onUpgrade: MigrationRunner.onUpgrade,
      ),
    );
  }

  Future<String> _resolvePath() async {
    if (_inMemory) return inMemoryDatabasePath;
    final explicitPath = _explicitPath;
    if (explicitPath != null && explicitPath.trim().isNotEmpty) {
      return explicitPath;
    }

    final rootPath = await getDatabasesPath();
    return p.join(rootPath, AppConstants.sqliteDbName);
  }

  Future<void> close() async {
    final db = _db;
    if (db == null) return;
    await db.close();
    _db = null;
  }

  Future<void> clearAllTables() async {
    final db = raw;
    await db.transaction((txn) async {
      const tables = [
        'questions',
        'attempts',
        'skills',
        'updates_meta',
        'update_audit',
        'plans',
        'blocks',
        'mock_sessions',
        'mock_sections',
        'app_events',
        'plan_rebalance_events',
        'question_shape_bookmarks',
        'placement_sessions',
        'placement_attempts',
        'placement_axis_scores',
        'placement_reports',
        'axis_eval_sessions',
        'axis_eval_attempts',
        'axis_eval_axis_state',
        'axis_eval_reports',
        'axis_eval_recommendations',
        'axis_eval_question_links',
        'foundation_engines',
        'foundation_axes',
        'foundation_axis_state',
        'bank_questions',
        'bank_sessions',
        'bank_attempts',
        'bank_skill_state',
        'bank_student_state',
        'foundation_engine_state',
        'foundation_sessions',
        'foundation_session_items',
        'foundation_attempts',
        'foundation_daily_rollup',
        'foundation_misconceptions',
      ];
      for (final t in tables) {
        await txn.delete(t);
      }
    });
  }

  String get dbName => AppConstants.sqliteDbName;
  int get schemaVersion => MigrationRunner.latestVersion;
}
