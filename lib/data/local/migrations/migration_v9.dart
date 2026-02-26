import 'package:sqflite/sqflite.dart';

class MigrationV9 {
  static const int version = 9;

  static Future<void> apply(Database db) async {
    // V9 reserves schema version for adding bank_exam_sessions to reset-based upgrades.
  }
}
