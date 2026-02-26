import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class UpdatesDao {
  UpdatesDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<Map<String, Object?>?> getMeta() async {
    final rows = await _raw.query(
      AppTables.updatesMeta,
      where: 'id = ?',
      whereArgs: ['singleton'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertMeta(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.updatesMeta,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateMeta(Map<String, Object?> patch) {
    return _raw.update(
      AppTables.updatesMeta,
      patch,
      where: 'id = ?',
      whereArgs: ['singleton'],
    );
  }

  Future<int> addAudit(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.updateAudit,
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }
}
