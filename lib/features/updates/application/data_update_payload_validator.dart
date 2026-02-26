import 'dart:convert';

import '../../../data/contracts/app_tables.dart';
import '../../bank/domain/bank_skill_matcher.dart';
import '../../foundation/domain/foundation_registry.dart';
import '../domain/update_models.dart';

class DataUpdatePayloadValidator {
  const DataUpdatePayloadValidator();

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
  static final Set<String> _validEngineIds = getAllFoundationEngines()
      .map((engine) => engine.engineId)
      .toSet();

  Future<void> validateOrThrow({
    required String payload,
    required DataUpdatePackageRef packageRef,
    Future<Set<String>> Function(Set<String> questionIds)?
    findExistingAxisLinkedQuestionIds,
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

    final questionIds = <String>{};
    final payloadAxisLinkedQuestionIds = <String>{};
    for (final table in tables) {
      if (!packageRef.tables.contains(table.name)) continue;
      if (table.name == AppTables.questions) {
        _validateQuestionsTable(table);
        questionIds.addAll(
          table.rows
              .map((row) => _asText(row['question_id']))
              .whereType<String>()
              .toSet(),
        );
      } else if (table.name == AppTables.bankQuestionAxis) {
        _validateBankQuestionAxisTable(table);
        payloadAxisLinkedQuestionIds.addAll(
          table.rows
              .map((row) => _asText(row['question_id']))
              .whereType<String>()
              .toSet(),
        );
      }
    }
    if (questionIds.isNotEmpty) {
      final linked = <String>{...payloadAxisLinkedQuestionIds};
      final resolver = findExistingAxisLinkedQuestionIds;
      if (resolver != null) {
        final unresolved = questionIds.difference(linked);
        if (unresolved.isNotEmpty) {
          linked.addAll(await resolver(unresolved));
        }
      }
      if (!linked.containsAll(questionIds)) {
        final missing = questionIds.difference(linked).toList(growable: false)
          ..sort();
        throw FormatException(
          'missing_axis_link_for_question:${missing.join(",")}',
        );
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
    if (!payloadSet.containsAll(declaredSet) || !declaredSet.containsAll(payloadSet)) {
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

  void _validateQuestionsTable(_ParsedTable table) {
    final columns = table.columns.toSet();
    if (!columns.containsAll(_requiredQuestionColumns)) {
      throw const FormatException('questions_columns_missing');
    }
    for (final row in table.rows) {
      if (!_isValidQuestionRow(row)) {
        final id = _asText(row['question_id']) ?? 'unknown';
        throw FormatException('questions_row_invalid:$id');
      }
    }
  }

  void _validateBankQuestionAxisTable(_ParsedTable table) {
    for (final row in table.rows) {
      final questionId = _asText(row['question_id']);
      final axisId = _asText(row['axis_id']);
      final engineId = _asText(row['engine_id']);
      if (questionId == null ||
          axisId == null ||
          engineId == null ||
          !_validEngineIds.contains(engineId)) {
        throw FormatException(
          'bank_question_axis_row_invalid:${questionId ?? "unknown"}',
        );
      }
    }
  }

  bool _isValidQuestionRow(Map<String, Object?> row) {
    for (final key in _requiredQuestionColumns) {
      if (!row.containsKey(key)) return false;
    }
    final questionId = _asText(row['question_id']);
    final type = _asText(row['type']);
    final prompt = _asText(row['prompt']);
    final addedInVersion = _asText(row['added_in_version']);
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

    final choices = _decodeStringList(row['choices_json']);
    if (choices == null || choices.length != 4) {
      return false;
    }

    final tags = _decodeStringList(row['skill_tags_json']);
    if (tags == null || tags.isEmpty) {
      return false;
    }
    final hasKnownSkill = tags.any(_matchesKnownSkillAlias);
    if (!hasKnownSkill) {
      return false;
    }

    return true;
  }

  static bool _matchesKnownSkillAlias(String rawTag) {
    return BankSkillMatcher.hasKnownSkillAlias(rawTag);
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
