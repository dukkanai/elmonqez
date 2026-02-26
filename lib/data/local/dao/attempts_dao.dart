import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class AttemptsDao {
  AttemptsDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> insert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.attempts,
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, Object?>>> listBySessionId(String sessionId) {
    return _raw.query(
      AppTables.attempts,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<List<Map<String, Object?>>> listByPlanAndLocalRange({
    required String planId,
    required String startYmd,
    required String endYmd,
  }) {
    return _raw.query(
      AppTables.attempts,
      where: 'plan_id = ? AND local_ymd >= ? AND local_ymd <= ?',
      whereArgs: [planId, startYmd, endYmd],
      orderBy: 'local_ymd ASC, timestamp ASC',
    );
  }

  Future<List<Map<String, Object?>>> listByPlanId(String planId) {
    return _raw.query(
      AppTables.attempts,
      where: 'plan_id = ?',
      whereArgs: [planId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<int> deleteByQuestionIds(List<String> questionIds) async {
    if (questionIds.isEmpty) return 0;
    final placeholders = List.filled(questionIds.length, '?').join(',');
    return _raw.delete(
      AppTables.attempts,
      where: 'question_id IN ($placeholders)',
      whereArgs: questionIds,
    );
  }
}
