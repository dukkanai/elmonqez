import 'package:sqflite/sqflite.dart';

import 'migration_v1.dart';
import 'migration_v2.dart';
import 'migration_v3.dart';
import 'migration_v4.dart';
import 'migration_v5.dart';
import 'migration_v6.dart';
import 'migration_v7.dart';
import 'migration_v8.dart';
import 'migration_v9.dart';
import 'migration_v10.dart';

class MigrationRunner {
  static const int latestVersion = MigrationV10.version;

  static Future<void> onCreate(Database db, int version) async {
    await _applyToVersion(db, version);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await _rebuildFromScratch(db, newVersion);
  }

  static Future<void> _applyToVersion(Database db, int targetVersion) async {
    await _applyRange(db, 1, targetVersion);
  }

  static Future<void> _applyRange(Database db, int from, int to) async {
    for (var v = from; v <= to; v++) {
      switch (v) {
        case 1:
          await MigrationV1.apply(db);
          break;
        case 2:
          await MigrationV2.apply(db);
          break;
        case 3:
          await MigrationV3.apply(db);
          break;
        case 4:
          await MigrationV4.apply(db);
          break;
        case 5:
          await MigrationV5.apply(db);
          break;
        case 6:
          await MigrationV6.apply(db);
          break;
        case 7:
          await MigrationV7.apply(db);
          break;
        case 8:
          await MigrationV8.apply(db);
          break;
        case 9:
          await MigrationV9.apply(db);
          break;
        case 10:
          await MigrationV10.apply(db);
          break;
        default:
          throw UnsupportedError('Unsupported migration version: $v');
      }
    }
  }

  static Future<void> _rebuildFromScratch(
    Database db,
    int targetVersion,
  ) async {
    await db.execute('PRAGMA foreign_keys = OFF');
    try {
      final objects = await db.rawQuery('''
        SELECT type, name
        FROM sqlite_master
        WHERE name NOT LIKE 'sqlite_%'
          AND name != 'android_metadata'
          AND type IN ('view', 'trigger', 'index', 'table')
        ORDER BY CASE type
          WHEN 'view' THEN 1
          WHEN 'trigger' THEN 2
          WHEN 'index' THEN 3
          WHEN 'table' THEN 4
          ELSE 5
        END ASC
      ''');

      for (final row in objects) {
        final type = (row['type'] as String?) ?? '';
        final name = (row['name'] as String?) ?? '';
        if (type.isEmpty || name.isEmpty) continue;
        final normalized = type.toUpperCase();
        await db.execute(
          'DROP $normalized IF EXISTS ${_quoteIdentifier(name)}',
        );
      }
    } finally {
      await db.execute('PRAGMA foreign_keys = ON');
    }

    await _applyToVersion(db, targetVersion);
  }

  static String _quoteIdentifier(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
