import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/logging/app_logger.dart';
import '../../../data/contracts/app_tables.dart';
import '../../../data/local/app_database.dart';
import '../../bank/domain/bank_skill_matcher.dart';
import '../../foundation/domain/foundation_registry.dart';

enum BackupRestoreStrategy { merge, replace }

class BackupService {
  BackupService(this._db);

  final AppDatabase _db;
  static const int _maxBackupBytes = 8 * 1024 * 1024;
  static const int _maxRowsPerTable = 100000;
  static final Set<String> _validFoundationEngineIds = getAllFoundationEngines()
      .map((engine) => engine.engineId)
      .toSet();
  static const Set<String> _requiredBankQuestionColumns = <String>{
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
  static const Set<String> _allowedBankSkills = <String>{
    'arith',
    'algebra',
    'geometry',
    'stats_prob',
  };
  static const Set<String> _requiredQuestionColumns = <String>{
    'question_id',
    'type',
    'skill_tags_json',
    'is_high_frequency',
    'prompt',
    'choices_json',
    'correct_index',
    'is_leak',
    'added_in_version',
    'exposure_count',
    'avg_time_ms',
  };
  static const Set<String> _knownTables = <String>{
    AppTables.questions,
    AppTables.attempts,
    AppTables.skills,
    AppTables.updatesMeta,
    AppTables.updateAudit,
    AppTables.plans,
    AppTables.blocks,
    AppTables.mockSessions,
    AppTables.mockSections,
    AppTables.appEvents,
    AppTables.planRebalanceEvents,
    AppTables.questionShapeBookmarks,
    AppTables.placementSessions,
    AppTables.placementAttempts,
    AppTables.placementAxisScores,
    AppTables.placementReports,
    AppTables.axisEvalSessions,
    AppTables.axisEvalAttempts,
    AppTables.axisEvalAxisState,
    AppTables.axisEvalReports,
    AppTables.axisEvalRecommendations,
    AppTables.axisEvalQuestionLinks,
    AppTables.bankQuestions,
    AppTables.bankSessions,
    AppTables.bankAttempts,
    AppTables.bankSkillState,
    AppTables.bankStudentState,
    AppTables.foundationSessions,
    AppTables.foundationSessionItems,
    AppTables.foundationAttempts,
    AppTables.foundationEngines,
    AppTables.foundationAxes,
    AppTables.foundationAxisState,
    AppTables.foundationEngineState,
    AppTables.foundationDailyRollup,
    AppTables.foundationMisconceptions,
  };

  Future<String> exportJson() async {
    final sw = Stopwatch()..start();
    if (!_db.isOpen) {
      await _db.open();
    }
    final raw = _db.raw;
    final tables = await _listUserTables(raw);
    final encodedTables = <Map<String, Object?>>[];
    var estimatedBytes = 256;

    for (final table in tables) {
      final schemaColumns = await _tableColumns(raw, table);
      final rows = await raw.query(table);
      if (rows.length > _maxRowsPerTable) {
        throw FormatException(
          'Backup export failed: table `$table` is too large',
        );
      }
      final normalizedRows = rows
          .map(
            (row) => _filterRowByColumns(
              Map<String, Object?>.from(row),
              schemaColumns,
            ),
          )
          .toList(growable: false);
      final entry = <String, Object?>{
        'name': table,
        'columns': schemaColumns,
        'rows': normalizedRows,
      };
      estimatedBytes += utf8.encode(jsonEncode(entry)).length;
      if (estimatedBytes > _maxBackupBytes) {
        throw const FormatException(
          'Backup export failed: payload exceeds maximum supported size',
        );
      }
      encodedTables.add(entry);
    }

    final payload = <String, Object?>{
      'schema_version': _db.schemaVersion,
      'format_version': 2,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': encodedTables,
    };
    final encoded = jsonEncode(payload);
    final size = utf8.encode(encoded).length;
    if (size > _maxBackupBytes) {
      throw const FormatException(
        'Backup export failed: payload exceeds maximum supported size',
      );
    }
    sw.stop();
    AppLogger.info(
      'backup.export tables=${encodedTables.length} bytes=$size duration_ms=${sw.elapsedMilliseconds}',
    );
    return encoded;
  }

  Future<void> importJson(
    String jsonPayload, {
    BackupRestoreStrategy strategy = BackupRestoreStrategy.merge,
    bool wipeKnownTables = false,
  }) async {
    final sw = Stopwatch()..start();
    if (jsonPayload.trim().isEmpty) {
      throw const FormatException('Invalid backup payload: empty');
    }
    if (utf8.encode(jsonPayload).length > _maxBackupBytes) {
      throw const FormatException('Invalid backup payload: too large');
    }
    if (!_db.isOpen) {
      await _db.open();
    }

    final decoded = jsonDecode(jsonPayload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup payload');
    }
    _validateEnvelope(decoded);

    final parsedTables = _parseTablesNode(decoded['tables']);
    final raw = _db.raw;
    final existingTables = (await _listUserTables(raw)).toSet();

    final skipped = <String>[];
    final readyRowsByTable = <String, List<Map<String, Object?>>>{};
    for (final parsed in parsedTables) {
      final table = parsed.name;
      if (!_knownTables.contains(table)) {
        skipped.add(table);
        AppLogger.info('backup.import skip_unknown_table table=$table');
        continue;
      }
      if (!existingTables.contains(table)) {
        skipped.add(table);
        AppLogger.info('backup.import skip_missing_table table=$table');
        continue;
      }

      final actualColumns = (await _tableColumns(raw, table)).toSet();
      final importColumns = parsed.columns
          .where(actualColumns.contains)
          .toList(growable: false);
      if (importColumns.isEmpty) {
        AppLogger.info('backup.import skip_no_valid_columns table=$table');
        continue;
      }

      final filteredRows = parsed.rows
          .map((row) => _filterRowByColumns(row, importColumns))
          .where((row) => row.isNotEmpty)
          .toList(growable: false);
      readyRowsByTable[table] = _sanitizeRowsForTable(table, filteredRows);
    }

    _sanitizeFoundationSessionLinks(readyRowsByTable);

    final readyTables = readyRowsByTable.entries
        .map((e) => _ImportTable(name: e.key, rows: e.value))
        .toList(growable: false);

    if (readyTables.isEmpty && !wipeKnownTables) {
      throw const FormatException('Invalid backup payload: no known tables');
    }

    final importedRowsByTable = <String, int>{};
    await raw.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      try {
        if (wipeKnownTables) {
          final existingKnown = existingTables.where(_knownTables.contains);
          for (final table in existingKnown) {
            await txn.delete(table);
            importedRowsByTable[table] = 0;
          }
        } else if (strategy == BackupRestoreStrategy.replace) {
          for (final table in readyTables) {
            await txn.delete(table.name);
          }
        }

        for (final table in readyTables) {
          if (table.rows.isEmpty) {
            importedRowsByTable[table.name] = 0;
            continue;
          }
          final batch = txn.batch();
          for (final row in table.rows) {
            batch.insert(
              table.name,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
          await batch.commit(noResult: true, continueOnError: false);
          importedRowsByTable[table.name] = table.rows.length;
        }
      } finally {
        await txn.execute('PRAGMA foreign_keys = ON');
      }
    });

    sw.stop();
    AppLogger.info(
      'backup.import strategy=${strategy.name}'
      ' wipe_all=$wipeKnownTables'
      ' tables_imported=${importedRowsByTable.length}'
      ' rows_per_table=$importedRowsByTable'
      ' tables_skipped=$skipped'
      ' duration_ms=${sw.elapsedMilliseconds}',
    );
  }

  Future<Set<String>> findQuestionsWithAxisLinks(Set<String> questionIds) async {
    if (questionIds.isEmpty) return <String>{};
    if (!_db.isOpen) {
      await _db.open();
    }
    final raw = _db.raw;
    final placeholders = List.filled(questionIds.length, '?').join(',');
    final rows = await raw.query(
      AppTables.axisEvalQuestionLinks,
      columns: ['question_id', 'engine_id'],
      where: 'question_id IN ($placeholders)',
      whereArgs: questionIds.toList(growable: false),
    );
    final linked = <String>{};
    for (final row in rows) {
      if (_isValidEngineIdValue(row['engine_id'])) {
        final questionId = row['question_id'];
        if (questionId is String && questionId.isNotEmpty) {
          linked.add(questionId);
        }
      }
    }
    return linked;
  }

  void _validateEnvelope(Map<String, dynamic> decoded) {
    final schemaVersion = decoded['schema_version'];
    if (schemaVersion is! int || schemaVersion <= 0) {
      throw const FormatException('Invalid backup payload: schema_version');
    }
    final exportedAt = decoded['exported_at'];
    if (exportedAt is! String || DateTime.tryParse(exportedAt) == null) {
      throw const FormatException('Invalid backup payload: exported_at');
    }
    if (!decoded.containsKey('tables')) {
      throw const FormatException('Invalid backup payload: missing tables');
    }
  }

  List<_ParsedTablePayload> _parseTablesNode(Object? tablesNode) {
    if (tablesNode is List) {
      return _parseModernTables(tablesNode);
    }
    if (tablesNode is Map<String, dynamic>) {
      return _parseLegacyTables(tablesNode);
    }
    throw const FormatException('Invalid backup payload: tables');
  }

  List<_ParsedTablePayload> _parseModernTables(List<dynamic> tablesNode) {
    final out = <_ParsedTablePayload>[];
    for (final tableNode in tablesNode) {
      if (tableNode is! Map<String, dynamic>) {
        throw const FormatException('Invalid backup payload: table shape');
      }
      final name = tableNode['name'];
      final columns = tableNode['columns'];
      final rows = tableNode['rows'];

      if (name is! String || name.trim().isEmpty) {
        throw const FormatException('Invalid backup payload: table name');
      }
      if (columns is! List || columns.isEmpty) {
        throw FormatException('Invalid backup payload: table `$name` columns');
      }
      if (rows is! List) {
        throw FormatException('Invalid backup payload: table `$name` rows');
      }
      if (rows.length > _maxRowsPerTable) {
        throw FormatException(
          'Invalid backup payload: table `$name` too large',
        );
      }

      final cleanColumns = columns
          .map((c) {
            if (c is! String || c.trim().isEmpty) {
              throw FormatException(
                'Invalid backup payload: table `$name` column',
              );
            }
            return c;
          })
          .toSet()
          .toList(growable: false);

      final cleanRows = <Map<String, Object?>>[];
      for (final row in rows) {
        if (row is! Map) {
          throw FormatException(
            'Invalid backup payload: table `$name` row shape',
          );
        }
        final normalized = <String, Object?>{};
        row.forEach((key, value) {
          final keyText = '$key';
          if (!cleanColumns.contains(keyText)) {
            throw FormatException(
              'Invalid backup payload: table `$name` row has unknown column `$keyText`',
            );
          }
          normalized[keyText] = value as Object?;
        });
        cleanRows.add(normalized);
      }
      out.add(
        _ParsedTablePayload(name: name, columns: cleanColumns, rows: cleanRows),
      );
    }
    return out;
  }

  List<_ParsedTablePayload> _parseLegacyTables(
    Map<String, dynamic> tablesNode,
  ) {
    final out = <_ParsedTablePayload>[];
    for (final entry in tablesNode.entries) {
      final table = entry.key;
      final rows = entry.value;
      if (rows is! List) {
        throw FormatException('Invalid backup payload: table `$table` rows');
      }
      if (rows.length > _maxRowsPerTable) {
        throw FormatException(
          'Invalid backup payload: table `$table` too large',
        );
      }
      final parsedRows = <Map<String, Object?>>[];
      final columns = <String>{};
      for (final row in rows) {
        if (row is! Map) {
          throw FormatException(
            'Invalid backup payload: table `$table` row shape',
          );
        }
        final normalized = <String, Object?>{};
        row.forEach((key, value) {
          final keyText = '$key';
          columns.add(keyText);
          normalized[keyText] = value as Object?;
        });
        parsedRows.add(normalized);
      }
      out.add(
        _ParsedTablePayload(
          name: table,
          columns: columns.toList(growable: false),
          rows: parsedRows,
        ),
      );
    }
    return out;
  }

  Map<String, Object?> _filterRowByColumns(
    Map<String, Object?> row,
    Iterable<String> columns,
  ) {
    final out = <String, Object?>{};
    for (final column in columns) {
      if (row.containsKey(column)) {
        out[column] = row[column];
      }
    }
    return out;
  }

  List<Map<String, Object?>> _sanitizeRowsForTable(
    String table,
    List<Map<String, Object?>> rows,
  ) {
    if (table == AppTables.questions) {
      return rows.where(_isValidQuestionRow).toList(growable: false);
    }

    if (table == AppTables.bankQuestions) {
      return rows.where(_isValidBankQuestionRow).toList(growable: false);
    }

    if (table == AppTables.axisEvalQuestionLinks) {
      return rows.where(_isValidAxisEvalQuestionLinkRow).toList(growable: false);
    }

    if (_engineScopedTables.contains(table)) {
      return rows
          .where((row) => _isValidEngineIdValue(row['engine_id']))
          .toList(growable: false);
    }

    if (table == AppTables.blocks) {
      return rows
          .map((row) {
            final out = Map<String, Object?>.from(row);
            if (!_isValidEngineIdValue(out['engine_id'])) {
              out['engine_id'] = null;
              out['engine_policy'] = null;
              out['engine_session_id'] = null;
              out['engine_seed'] = null;
              out['engine_step_index'] = null;
            }
            return out;
          })
          .toList(growable: false);
    }

    return rows;
  }

  void _sanitizeFoundationSessionLinks(
    Map<String, List<Map<String, Object?>>> rowsByTable,
  ) {
    final sessions = rowsByTable[AppTables.foundationSessions];
    if (sessions == null) return;

    final validSessionIds = sessions
        .map((row) => row['session_id'])
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    if (validSessionIds.isEmpty) {
      rowsByTable[AppTables.foundationSessionItems] = <Map<String, Object?>>[];
      rowsByTable[AppTables.foundationAttempts] = <Map<String, Object?>>[];
      return;
    }

    rowsByTable[AppTables.foundationSessionItems] =
        (rowsByTable[AppTables.foundationSessionItems] ??
                <Map<String, Object?>>[])
            .where((row) => validSessionIds.contains(row['session_id']))
            .toList(growable: false);

    rowsByTable[AppTables.foundationAttempts] =
        (rowsByTable[AppTables.foundationAttempts] ?? <Map<String, Object?>>[])
            .where((row) => validSessionIds.contains(row['session_id']))
            .toList(growable: false);
  }

  bool _isValidEngineIdValue(Object? value) {
    final id = value;
    return id is String &&
        id.isNotEmpty &&
        _validFoundationEngineIds.contains(id);
  }

  bool _isValidQuestionRow(Map<String, Object?> row) {
    for (final column in _requiredQuestionColumns) {
      if (!row.containsKey(column)) return false;
    }

    final questionId = _asNonEmptyText(row['question_id']);
    final type = _asNonEmptyText(row['type']);
    final prompt = _asNonEmptyText(row['prompt']);
    final addedInVersion = _asNonEmptyText(row['added_in_version']);
    if (questionId == null ||
        type == null ||
        prompt == null ||
        addedInVersion == null) {
      return false;
    }

    final isHighFrequency = _asInt(row['is_high_frequency']);
    final correctIndex = _asInt(row['correct_index']);
    final isLeak = _asInt(row['is_leak']);
    final exposureCount = _asInt(row['exposure_count']);
    final avgTimeMs = _asInt(row['avg_time_ms']);
    if (isHighFrequency == null ||
        correctIndex == null ||
        isLeak == null ||
        exposureCount == null ||
        avgTimeMs == null) {
      return false;
    }

    if (correctIndex < 0 || correctIndex > 3) {
      return false;
    }

    final choices = _decodeJsonStringList(row['choices_json']);
    if (choices == null || choices.length != 4) {
      return false;
    }

    final skills = _decodeJsonStringList(row['skill_tags_json']);
    if (skills == null || skills.isEmpty) {
      return false;
    }

    final hasKnownSkill = skills.any(_matchesKnownSkillAlias);
    if (!hasKnownSkill) {
      return false;
    }

    return true;
  }

  bool _isValidAxisEvalQuestionLinkRow(Map<String, Object?> row) {
    final questionId = _asNonEmptyText(row['question_id']);
    final axisId = _asNonEmptyText(row['axis_id']);
    if (questionId == null || axisId == null) return false;
    return _isValidEngineIdValue(row['engine_id']);
  }

  bool _isValidBankQuestionRow(Map<String, Object?> row) {
    for (final column in _requiredBankQuestionColumns) {
      if (!row.containsKey(column)) return false;
    }

    final questionId = _asNonEmptyText(row['question_id']);
    final skillKey = _asNonEmptyText(row['skill_key']);
    final imagePath = _asNonEmptyText(row['image_asset_path']);
    final addedInVersion = _asNonEmptyText(row['added_in_version']);
    final updatedAt = _asNonEmptyText(row['updated_at']);
    if (questionId == null ||
        skillKey == null ||
        imagePath == null ||
        addedInVersion == null ||
        updatedAt == null) {
      return false;
    }
    if (!_allowedBankSkills.contains(skillKey)) return false;
    if (!imagePath.toLowerCase().endsWith('.png')) return false;
    if (DateTime.tryParse(updatedAt) == null) return false;

    final difficulty = _asInt(row['difficulty_level']);
    final correctIndex = _asInt(row['correct_index']);
    final isLeak = _asInt(row['is_leak']);
    final isHighFrequency = _asInt(row['is_high_frequency']);
    final exposureCount = _asInt(row['exposure_count']);
    final avgTimeMs = _asInt(row['avg_time_ms']);
    final isActive = _asInt(row['is_active']);
    if (difficulty == null ||
        correctIndex == null ||
        isLeak == null ||
        isHighFrequency == null ||
        exposureCount == null ||
        avgTimeMs == null ||
        isActive == null) {
      return false;
    }

    if (difficulty < 1 || difficulty > 5) return false;
    if (correctIndex < 0 || correctIndex > 3) return false;
    if (!(isLeak == 0 || isLeak == 1)) return false;
    if (!(isHighFrequency == 0 || isHighFrequency == 1)) return false;
    if (!(isActive == 0 || isActive == 1)) return false;
    if (exposureCount < 0 || avgTimeMs < 0) return false;

    final choices = _decodeJsonStringList(row['choices_json']);
    if (choices == null || choices.length != 4) return false;
    return true;
  }

  static bool _matchesKnownSkillAlias(String rawTag) {
    return BankSkillMatcher.hasKnownSkillAlias(rawTag);
  }

  static String? _asNonEmptyText(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) {
      final asDouble = value.toDouble();
      if (asDouble % 1 != 0) return null;
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static List<String>? _decodeJsonStringList(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return null;
      final out = decoded
          .map((item) => '$item'.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
      return out;
    } catch (_) {
      return null;
    }
  }

  static const Set<String> _engineScopedTables = <String>{
    AppTables.foundationSessions,
    AppTables.foundationAttempts,
    AppTables.foundationEngines,
    AppTables.foundationAxes,
    AppTables.foundationAxisState,
    AppTables.foundationEngineState,
    AppTables.foundationDailyRollup,
    AppTables.foundationMisconceptions,
    AppTables.axisEvalQuestionLinks,
  };

  Future<List<String>> _tableColumns(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows
        .map((row) => row['name'] as String?)
        .whereType<String>()
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<String>> _listUserTables(Database db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name ASC",
    );
    return rows
        .map((r) => (r['name'] as String?) ?? '')
        .where((name) => name.isNotEmpty && name != 'android_metadata')
        .toList(growable: false);
  }
}

class _ParsedTablePayload {
  _ParsedTablePayload({
    required this.name,
    required this.columns,
    required this.rows,
  });

  final String name;
  final List<String> columns;
  final List<Map<String, Object?>> rows;
}

class _ImportTable {
  _ImportTable({required this.name, required this.rows});

  final String name;
  final List<Map<String, Object?>> rows;
}
