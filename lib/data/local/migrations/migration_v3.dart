import 'package:sqflite/sqflite.dart';

class MigrationV3 {
  static const int version = 3;

  static Future<void> apply(Database db) async {
    await db.execute(
      'ALTER TABLE updates_meta ADD COLUMN last_data_version TEXT',
    );
    await db.execute(
      'ALTER TABLE updates_meta ADD COLUMN last_data_check_at TEXT',
    );
    await db.execute(
      'ALTER TABLE updates_meta ADD COLUMN last_data_error TEXT',
    );
  }
}
