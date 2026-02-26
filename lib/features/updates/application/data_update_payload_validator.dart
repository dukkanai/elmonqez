import 'dart:convert';

import '../../../data/contracts/app_tables.dart';
import '../../foundation/domain/foundation_registry.dart';
import '../domain/update_models.dart';

class DataUpdatePayloadValidator {
  const DataUpdatePayloadValidator();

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

  static const Set<String> _allowedSkills = <String>{
    'arith',
    'algebra',
    'geometry',
    'stats_prob',
  };

  static final Set<String> _validEngineIds = getAllFoundationEngines()
      .map((engine) => engine.engineId)
      .toSet();

  Future<void> validateOrThrow({
    required String payload,
    required DataUpdatePackageRef packageRef,
  }) async {
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('payload_shape_invalid');
    }
    final tables = _parseTables(decoded['tables']);
    if (tables.isEmpty) {
      return;
    }
    _validateDeclaredTablesMatchPayload(
      payloadTables: tables,
      declaredTables: packageRef.tables,
    );

    for (final table in tables) {
      if (!packageRef.tables.contains(table.name)) continue;
      if (table.name == AppTables.bankQuestions) {
        _validateBankQuestionsTable(table);
      } else if (table.name == AppTables.axisEvalQuestionLinks) {
        _validateAxisEvalQuestionLinksTable(table);
      }
    }
  }

  static void _validateDeclaredTablesMatchPayload({
    required List<_ParsedTable> payloadTables,
    required List<String> declaredTables,
  }) {
    final payloadSet = payloadTables.map((t) => t.name).toSet();
    final declaredSet = declaredTables.map((t) => t.trim()).toSet();
    if (payloadSet.length != payloadTables.length) {
      throw const FormatException('duplicate_table_in_payload');
    }
    if (payloadSet.length != declaredSet.length) {
      throw const FormatException('tables_mismatch');
    }
    if (!payloadSet.containsAll(declaredSet) ||
        !declaredSet.containsAll(payloadSet)) {
      throw const FormatException('tables_mismatch');
    }
  }

  static List<_ParsedTable> _parseTables(Object? tablesNode) {
    if (tablesNode is List) {
      return tablesNode.map(_parseModernTable).toList(growable: false);
    }
    if (tablesNode is Map) {
      return tablesNode.entries.map(_parseLegacyTable).toList(growable: false);
    }
    throw const FormatException('tables_shape_invalid');
  }

  static _ParsedTable _parseModernTable(Object? node) {
    if (node is! Map) {
      throw const FormatException('table_shape_invalid');
    }
    final name = node['name'];
    final columns = node['columns'];
    final rows = node['rows'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('table_name_invalid');
    }
    if (columns is! List || columns.isEmpty) {
      throw const FormatException('table_columns_invalid');
    }
    if (rows is! List) {
      throw const FormatException('table_rows_invalid');
    }

    final cleanColumns = columns
        .map((c) {
          if (c is! String || c.trim().isEmpty) {
            throw const FormatException('column_name_invalid');
          }
          return c.trim();
        })
        .toSet()
        .toList(growable: false);

    final cleanRows = rows.map((row) {
      if (row is! Map) {
        throw const FormatException('row_shape_invalid');
      }
      final out = <String, Object?>{};
      row.forEach((key, value) {
        final keyText = '$key';
        if (!cleanColumns.contains(keyText)) {
          throw const FormatException('unknown_field_in_row');
        }
        out[keyText] = value as Object?;
      });
      return out;
    }).toList(growable: false);

    return _ParsedTable(name: name.trim(), columns: cleanColumns, rows: cleanRows);
  }

  static _ParsedTable _parseLegacyTable(MapEntry<Object?, Object?> entry) {
    final name = '${entry.key}'.trim();
    if (name.isEmpty) {
      throw const FormatException('legacy_table_name_invalid');
    }
    final rowsNode = entry.value;
    if (rowsNode is! List) {
      throw const FormatException('legacy_rows_invalid');
    }
    final rows = <Map<String, Object?>>[];
    final columns = <String>{};
    for (final rowNode in rowsNode) {
      if (rowNode is! Map) {
        throw const FormatException('legacy_row_invalid');
      }
      final out = <String, Object?>{};
      rowNode.forEach((key, value) {
        final keyText = '$key';
        columns.add(keyText);
        out[keyText] = value as Object?;
      });
      rows.add(out);
    }
    return _ParsedTable(
      name: name,
      columns: columns.toList(growable: false),
      rows: rows,
    );
  }

  void _validateBankQuestionsTable(_ParsedTable table) {
    final columns = table.columns.toSet();
    if (!columns.containsAll(_requiredBankQuestionColumns)) {
      throw const FormatException('bank_questions_columns_missing');
    }
    for (final row in table.rows) {
      if (!_isValidBankQuestionRow(row)) {
        final id = _asText(row['question_id']) ?? 'unknown';
        throw FormatException('bank_questions_row_invalid:$id');
      }
    }
  }

  void _validateAxisEvalQuestionLinksTable(_ParsedTable table) {
    for (final row in table.rows) {
      final questionId = _asText(row['question_id']);
      final axisId = _asText(row['axis_id']);
      final engineId = _asText(row['engine_id']);
      if (questionId == null ||
          axisId == null ||
          engineId == null ||
          !_validEngineIds.contains(engineId)) {
        throw FormatException(
          'axis_eval_question_links_row_invalid:${questionId ?? "unknown"}',
        );
      }
    }
  }

  bool _isValidBankQuestionRow(Map<String, Object?> row) {
    for (final key in _requiredBankQuestionColumns) {
      if (!row.containsKey(key)) return false;
    }

    final questionId = _asText(row['question_id']);
    final skillKey = _asText(row['skill_key']);
    final imageAssetPath = _asText(row['image_asset_path']);
    final addedInVersion = _asText(row['added_in_version']);
    final updatedAt = _asText(row['updated_at']);
    if (questionId == null ||
        skillKey == null ||
        imageAssetPath == null ||
        addedInVersion == null ||
        updatedAt == null) {
      return false;
    }

    if (!_allowedSkills.contains(skillKey)) return false;
    if (!imageAssetPath.toLowerCase().endsWith('.png')) return false;
    if (DateTime.tryParse(updatedAt) == null) return false;

    final difficultyLevel = _asInt(row['difficulty_level']);
    final correctIndex = _asInt(row['correct_index']);
    final isLeak = _asInt(row['is_leak']);
    final isHighFrequency = _asInt(row['is_high_frequency']);
    final exposureCount = _asInt(row['exposure_count']);
    final avgTimeMs = _asInt(row['avg_time_ms']);
    final isActive = _asInt(row['is_active']);
    if (difficultyLevel == null ||
        correctIndex == null ||
        isLeak == null ||
        isHighFrequency == null ||
        exposureCount == null ||
        avgTimeMs == null ||
        isActive == null) {
      return false;
    }

    if (difficultyLevel < 1 || difficultyLevel > 5) return false;
    if (correctIndex < 0 || correctIndex > 3) return false;
    if (!(isLeak == 0 || isLeak == 1)) return false;
    if (!(isHighFrequency == 0 || isHighFrequency == 1)) return false;
    if (!(isActive == 0 || isActive == 1)) return false;
    if (exposureCount < 0 || avgTimeMs < 0) return false;

    final choices = _decodeStringList(row['choices_json']);
    if (choices == null || choices.length != 4) {
      return false;
    }

    return true;
  }

  static String? _asText(Object? value) {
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

  static List<String>? _decodeStringList(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return null;
      final out = decoded
          .map((e) => '$e'.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
      return out;
    } catch (_) {
      return null;
    }
  }
}

class _ParsedTable {
  _ParsedTable({
    required this.name,
    required this.columns,
    required this.rows,
  });

  final String name;
  final List<String> columns;
  final List<Map<String, Object?>> rows;
}
