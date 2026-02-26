import 'package:sqflite/sqflite.dart';

class MigrationV8 {
  static const int version = 8;

  static Future<void> apply(Database db) async {
    // V8 reserves schema version for reset-based upgrades.
  }
}
