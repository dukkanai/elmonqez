import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BankProgressDao {
  BankProgressDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  Future<Map<String, Object?>?> getSkillState(String skillKey) async {
    final rows = await _raw.query(
      AppTables.bankSkillState,
      where: 'skill_key = ?',
      whereArgs: [skillKey],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertSkillState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankSkillState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> listSkillStates() {
    return _raw.query(AppTables.bankSkillState, orderBy: 'skill_key ASC');
  }

  Future<Map<String, Object?>?> getStudentState() async {
    final rows = await _raw.query(
      AppTables.bankStudentState,
      where: 'id = ?',
      whereArgs: const ['singleton'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> upsertStudentState(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankStudentState,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
