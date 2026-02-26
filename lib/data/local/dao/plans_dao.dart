import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class PlansDao {
  PlansDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> upsert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.plans,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getById(String planId) async {
    final rows = await _raw.query(
      AppTables.plans,
      where: 'plan_id = ?',
      whereArgs: [planId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getActivePlan() async {
    final rows = await _raw.query(
      AppTables.plans,
      where: 'state = ?',
      whereArgs: ['active'],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> listActivePlans() {
    return _raw.query(
      AppTables.plans,
      where: 'state = ?',
      whereArgs: ['active'],
      orderBy: 'created_at DESC',
    );
  }

  Future<int> deleteById(String planId) {
    return _raw.delete(
      AppTables.plans,
      where: 'plan_id = ?',
      whereArgs: [planId],
    );
  }

  Future<int> updateById(String planId, Map<String, Object?> patch) {
    return _raw.update(
      AppTables.plans,
      patch,
      where: 'plan_id = ?',
      whereArgs: [planId],
    );
  }
}
