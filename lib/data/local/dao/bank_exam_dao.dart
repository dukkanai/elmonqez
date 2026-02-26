import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BankExamDao {
  BankExamDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> upsertSession(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankExamSessions,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getSession(String sessionId) async {
    final rows = await _raw.query(
      AppTables.bankExamSessions,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> listSessionsByStatus(String status) {
    return _raw.query(
      AppTables.bankExamSessions,
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'updated_at DESC',
    );
  }

  Future<Map<String, Object?>?> getLatestByStatuses(
    List<String> statuses,
  ) async {
    if (statuses.isEmpty) return null;
    final placeholders = List.filled(statuses.length, '?').join(',');
    final rows = await _raw.query(
      AppTables.bankExamSessions,
      where: 'status IN ($placeholders)',
      whereArgs: statuses,
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getLatestCompleted() async {
    final rows = await _raw.query(
      AppTables.bankExamSessions,
      where: 'status = ?',
      whereArgs: const ['completed'],
      orderBy: 'completed_at DESC, updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
