import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BankAttemptsDao {
  BankAttemptsDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<int> insert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankAttempts,
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, Object?>>> listBySessionId(String sessionId) {
    return _raw.query(
      AppTables.bankAttempts,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<List<Map<String, Object?>>> listAll() {
    return _raw.query(AppTables.bankAttempts, orderBy: 'timestamp ASC');
  }
}
