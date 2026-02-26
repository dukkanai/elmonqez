import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BankDao {
  BankDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<List<Map<String, Object?>>> getLinksByQuestionId(String questionId) {
    return _raw.query(
      AppTables.bankQuestionAxis,
      where: 'question_id = ?',
      whereArgs: [questionId],
    );
  }

  Future<List<Map<String, Object?>>> listQuestionAxisLinks() {
    return _raw.query(
      AppTables.bankQuestionAxis,
      orderBy: 'question_id ASC, engine_id ASC, axis_id ASC',
    );
  }

  Future<Map<String, Object?>?> getAxisState({
    required String engineId,
    required String axisId,
  }) async {
    final rows = await _raw.query(
      AppTables.bankAxisState,
      where: 'engine_id = ? AND axis_id = ?',
      whereArgs: [engineId, axisId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertAxisState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankAxisState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> listAxisStates() {
    return _raw.query(AppTables.bankAxisState);
  }
}
