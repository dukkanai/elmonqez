import 'package:sqflite/sqflite.dart';

class MigrationV6 {
  static const int version = 6;

  static Future<void> apply(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS plan_rebalance_events (
        event_id TEXT PRIMARY KEY,
        plan_id TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        reason TEXT NOT NULL,
        details_json TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_plan_rebalance_plan_ts ON plan_rebalance_events(plan_id, timestamp)',
    );
  }
}
