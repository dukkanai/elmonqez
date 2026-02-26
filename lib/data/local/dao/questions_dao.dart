import 'package:sqflite/sqflite.dart';

import '../../contracts/app_tables.dart';
import '../app_database.dart';

class QuestionsDao {
  QuestionsDao(this._db);

  final AppDatabase _db;

  Database get _raw => _db.raw;

  static const Set<String> _allowedColumns = <String>{
    'question_id',
    'type',
    'skill_tags_json',
    'is_high_frequency',
    'prompt',
    'figure_url',
    'figure_alt',
    'choices_json',
    'correct_index',
    'is_leak',
    'added_in_version',
    'exposure_count',
    'avg_time_ms',
  };

  Future<int> upsert(Map<String, Object?> row) {
    return _raw.insert(
      AppTables.questions,
      _normalizeRow(row),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    final batch = _raw.batch();
    for (final row in rows) {
      batch.insert(
        AppTables.questions,
        _normalizeRow(row),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Map<String, Object?>?> getById(String questionId) async {
    final rows = await _raw.query(
      AppTables.questions,
      where: 'question_id = ?',
      whereArgs: [questionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> countAll() async {
    final result = await _raw.rawQuery(
      'SELECT COUNT(*) AS c FROM ${AppTables.questions}',
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> countBySection(String section) async {
    return countAll();
  }

  Future<List<Map<String, Object?>>> listBySection(String section) {
    return listAll();
  }

  Future<List<Map<String, Object?>>> listByIds(List<String> questionIds) async {
    if (questionIds.isEmpty) return const <Map<String, Object?>>[];
    final placeholders = List.filled(questionIds.length, '?').join(',');
    return _raw.query(
      AppTables.questions,
      where: 'question_id IN ($placeholders)',
      whereArgs: questionIds,
      orderBy: 'question_id ASC',
    );
  }

  Future<List<Map<String, Object?>>> listAll() {
    return _raw.query(AppTables.questions, orderBy: 'question_id ASC');
  }

  Future<int> updateProgress({
    required String questionId,
    required int nextExposureCount,
    required int nextAvgTimeMs,
  }) {
    return _raw.update(
      AppTables.questions,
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
