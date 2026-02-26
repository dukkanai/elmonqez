import 'package:sqflite/sqflite.dart';

class MigrationV2 {
  static const int version = 2;

  static Future<void> apply(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS foundation_session_items (
        session_id TEXT NOT NULL,
        step_index INTEGER NOT NULL,
        item_id TEXT NOT NULL,
        item_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (session_id, step_index)
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_foundation_session_items_session ON foundation_session_items(session_id)',
    );
  }
}
