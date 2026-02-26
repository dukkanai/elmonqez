import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class AxisEvalDao {
  AxisEvalDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> upsertSession(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.axisEvalSessions,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getSession(String sessionId) async {
    final rows = await _raw.query(
      AppTables.axisEvalSessions,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getActiveSession() async {
    final rows = await _raw.query(
      AppTables.axisEvalSessions,
      where: 'status = ?',
      whereArgs: ['active'],
      orderBy: 'started_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getLatestCompletedSession() async {
    final rows = await _raw.query(
      AppTables.axisEvalSessions,
      where: 'status = ?',
      whereArgs: ['completed'],
      orderBy: 'completed_at DESC, started_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insertAttempt(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.axisEvalAttempts,
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, Object?>>> listAttempts(String sessionId) {
    return _raw.query(
      AppTables.axisEvalAttempts,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<Map<String, Object?>?> getAxisState({
    required String engineId,
    required String axisId,
  }) async {
    final rows = await _raw.query(
      AppTables.axisEvalAxisState,
      where: 'engine_id = ? AND axis_id = ?',
      whereArgs: [engineId, axisId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertAxisState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.axisEvalAxisState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> listAxisStates() {
    return _raw.query(AppTables.axisEvalAxisState);
  }

  Future<int> upsertReport(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.axisEvalReports,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getReportBySessionId(String sessionId) async {
    final rows = await _raw.query(
      AppTables.axisEvalReports,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getLatestReport() async {
    final rows = await _raw.query(
      AppTables.axisEvalReports,
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> replaceRecommendations(
    String reportId,
    List<Map<String, Object?>> rows,
  ) async {
    await _raw.transaction((txn) async {
      await txn.delete(
        AppTables.axisEvalRecommendations,
        where: 'report_id = ?',
        whereArgs: [reportId],
      );
      if (rows.isEmpty) return;
      final batch = txn.batch();
      for (final row in rows) {
        batch.insert(
          AppTables.axisEvalRecommendations,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, Object?>>> listRecommendations(String reportId) {
    return _raw.query(
      AppTables.axisEvalRecommendations,
      where: 'report_id = ?',
      whereArgs: [reportId],
      orderBy: 'priority ASC, recommendation_id ASC',
    );
  }
}
