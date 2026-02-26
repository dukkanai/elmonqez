import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class FoundationDao {
  FoundationDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> upsertEngine(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationEngines,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> upsertAxis(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationAxes,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> upsertAxisState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationAxisState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertAxisStatesBatch(List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    final batch = _raw.batch();
    for (final row in rows) {
      batch.insert(
        AppTables.foundationAxisState,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true, continueOnError: false);
  }

  Future<List<Map<String, Object?>>> listAxisStatesByEngine(String engineId) {
    return _raw.query(
      AppTables.foundationAxisState,
      where: 'engine_id = ?',
      whereArgs: [engineId],
    );
  }

  Future<Map<String, Object?>?> getAxisState({
    required String engineId,
    required String axisId,
  }) async {
    final rows = await _raw.query(
      AppTables.foundationAxisState,
      where: 'engine_id = ? AND axis_id = ?',
      whereArgs: [engineId, axisId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertEngineState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationEngineState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getEngineState(String engineId) async {
    final rows = await _raw.query(
      AppTables.foundationEngineState,
      where: 'engine_id = ?',
      whereArgs: [engineId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertSession(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationSessions,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getSession(String sessionId) async {
    final rows = await _raw.query(
      AppTables.foundationSessions,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> updateSession(String sessionId, Map<String, Object?> patch) {
    return _raw.update(
      AppTables.foundationSessions,
      patch,
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<int> upsertSessionItem(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationSessionItems,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getSessionItem({
    required String sessionId,
    required int stepIndex,
  }) async {
    final rows = await _raw.query(
      AppTables.foundationSessionItems,
      where: 'session_id = ? AND step_index = ?',
      whereArgs: [sessionId, stepIndex],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insertAttempt(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.foundationAttempts,
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, Object?>>> listAttemptsBySessionId(String sessionId) {
    return _raw.query(
      AppTables.foundationAttempts,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp_iso ASC',
    );
  }

  Future<List<Map<String, Object?>>> listRecentAttemptsByAxis({
    required String engineId,
    required String axisId,
    int limit = 2,
  }) {
    return _raw.query(
      AppTables.foundationAttempts,
      where: 'engine_id = ? AND axis_id = ?',
      whereArgs: [engineId, axisId],
      orderBy: 'timestamp_iso DESC',
      limit: limit,
    );
  }
}
