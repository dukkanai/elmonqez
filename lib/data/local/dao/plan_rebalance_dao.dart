import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class PlanRebalanceDao {
  PlanRebalanceDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> insertEvent(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.planRebalanceEvents,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getLatestEventByPlanReason({
    required String planId,
    required String reason,
  }) async {
    final rows = await _raw.query(
      AppTables.planRebalanceEvents,
      where: 'plan_id = ? AND reason = ?',
      whereArgs: [planId, reason],
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getLatestEventByReason(String reason) async {
    final rows = await _raw.query(
      AppTables.planRebalanceEvents,
      where: 'reason = ?',
      whereArgs: [reason],
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
