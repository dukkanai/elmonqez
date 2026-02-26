import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BlocksDao {
  BlocksDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> upsert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.blocks,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    final batch = _raw.batch();
    for (final row in rows) {
      batch.insert(
        AppTables.blocks,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, Object?>>> listByPlanId(String planId) {
    return _raw.query(
      AppTables.blocks,
      where: 'plan_id = ?',
      whereArgs: [planId],
      orderBy: 'date ASC',
    );
  }

  Future<List<Map<String, Object?>>> listByPlanDateRange({
    required String planId,
    required String startDate,
    required String endDate,
  }) {
    return _raw.query(
      AppTables.blocks,
      where: 'plan_id = ? AND date >= ? AND date <= ?',
      whereArgs: [planId, startDate, endDate],
      orderBy: 'date ASC',
    );
  }

  Future<int> updateStatus(String blockId, String status) {
    return _raw.update(
      AppTables.blocks,
      <String, Object?>{'status': status},
      where: 'block_id = ?',
      whereArgs: [blockId],
    );
  }

  Future<Map<String, Object?>?> getById(String blockId) async {
    final rows = await _raw.query(
      AppTables.blocks,
      where: 'block_id = ?',
      whereArgs: [blockId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> updateById(String blockId, Map<String, Object?> patch) {
    return _raw.update(
      AppTables.blocks,
      patch,
      where: 'block_id = ?',
      whereArgs: [blockId],
    );
  }

  Future<int> deleteByPlanId(String planId) {
    return _raw.delete(
      AppTables.blocks,
      where: 'plan_id = ?',
      whereArgs: [planId],
    );
  }
}
