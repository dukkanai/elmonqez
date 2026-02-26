import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class BankQuestionsDao {
  BankQuestionsDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  static const Set<String> _allowedColumns = <String>{
    'question_id',
    'skill_key',
    'difficulty_level',
    'image_asset_path',
    'choices_json',
    'correct_index',
    'is_leak',
    'is_high_frequency',
    'added_in_version',
    'exposure_count',
    'avg_time_ms',
    'is_active',
    'updated_at',
  };

  Future<int> upsert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.bankQuestions,
      _normalizeRow(row),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    final batch = _raw.batch();
    for (final row in rows) {
      batch.insert(
        AppTables.bankQuestions,
        _normalizeRow(row),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Map<String, Object?>?> getById(String questionId) async {
    final rows = await _raw.query(
      AppTables.bankQuestions,
      where: 'question_id = ?',
      whereArgs: [questionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> listAllActive() {
    return _raw.query(
      AppTables.bankQuestions,
      where: 'is_active = ?',
      whereArgs: const [1],
      orderBy: 'question_id ASC',
    );
  }

  Future<int> updateProgress({
    required String questionId,
    required int nextExposureCount,
    required int nextAvgTimeMs,
  }) {
    return _raw.update(
      AppTables.bankQuestions,
      <String, Object?>{
        'exposure_count': nextExposureCount,
        'avg_time_ms': nextAvgTimeMs,
      },
      where: 'question_id = ?',
      whereArgs: [questionId],
    );
  }

  static Map<String, Object?> _normalizeRow(Map<String, Object?> row) {
    final out = <String, Object?>{};
    for (final entry in row.entries) {
      if (_allowedColumns.contains(entry.key)) {
        out[entry.key] = entry.value;
      }
    }
    return out;
  }
}
