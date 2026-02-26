import 'package:sqflite/sqflite.dart';

class MigrationV5 {
  static const int version = 5;

  static Future<void> apply(Database db) async {
    await db.execute(
      "ALTER TABLE plans ADD COLUMN plan_mode TEXT NOT NULL DEFAULT 'axis_learning'",
    );
    await db.execute(
      "ALTER TABLE plans ADD COLUMN plan_config_json TEXT NOT NULL DEFAULT '{}'",
    );
  }
}
