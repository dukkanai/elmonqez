import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_registry.dart';

class FoundationBehaviorParityHarness {
  const FoundationBehaviorParityHarness();

  Map<String, Object?> compareFromVectorsJson(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) {
      throw const FormatException('Vectors root must be an object');
    }
    return compare(Map<String, Object?>.from(decoded.cast<Object?, Object?>()));
  }

  Map<String, Object?> compare(Map<String, Object?> vectorsDoc) {
    final vectorsRaw = vectorsDoc['vectors'];
    if (vectorsRaw is! List) {
      throw const FormatException('Vectors document missing `vectors` list');
    }

    final gaps = <Map<String, Object?>>[];
    var critical = 0;
    var major = 0;
    var minor = 0;
    var totalCompared = 0;
    var matched = 0;

    for (final raw in vectorsRaw) {
      if (raw is! Map) continue;
      final v = Map<String, Object?>.from(raw.cast<Object?, Object?>());
      final engineId = '${v['engine_id'] ?? ''}'.trim();
      final axisId = '${v['axis_id'] ?? ''}'.trim();
      final seed = _asInt(v['seed']);
      final stepIndex = _asInt(v['step_index']);
      if (engineId.isEmpty ||
          axisId.isEmpty ||
          seed == null ||
          stepIndex == null) {
        continue;
      }

      totalCompared += 1;

      final adapter = getFoundationEngineAdapter(engineId);
      if (adapter == null) {
        critical += 1;
        gaps.add({
          'severity': 'critical',
          'field': 'engine',
          'engine_id': engineId,
          'axis_id': axisId,
          'seed': seed,
          'step_index': stepIndex,
          'reason': 'missing_flutter_adapter',
        });
        continue;
      }

      final flutterItem = adapter.generateItem(
        FoundationGenerationContext(
          engineId: engineId,
          axisId: axisId,
          seed: seed,
          stepIndex: stepIndex,
        ),
      );

      final rowGaps = _compareItem(
        v,
        flutterItem.toMap(),
        engineId,
        axisId,
        seed,
        stepIndex,
      );
      if (rowGaps.isEmpty) {
        matched += 1;
        continue;
      }
      for (final gap in rowGaps) {
        switch (gap['severity']) {
          case 'critical':
            critical += 1;
            break;
          case 'major':
            major += 1;
            break;
          default:
            minor += 1;
        }
      }
      gaps.addAll(rowGaps);
    }

    final gapsByEngine = <String, int>{};
    for (final gap in gaps) {
      final engineId = '${gap['engine_id'] ?? ''}';
      gapsByEngine[engineId] = (gapsByEngine[engineId] ?? 0) + 1;
    }

    return {
      'schema_version': 'flutter-foundation-behavior-report-v1',
      'generated_at_utc': DateTime.now().toUtc().toIso8601String(),
      'vectors_schema': vectorsDoc['schema'],
      'totals': {
        'vectors': totalCompared,
        'matched': matched,
        'gaps': gaps.length,
      },
      'severity': {'critical': critical, 'major': major, 'minor': minor},
      'gaps_by_engine': gapsByEngine,
      'gaps': gaps,
      'summary': {'ready_for_close': critical == 0 && major == 0},
    };
  }

  List<Map<String, Object?>> _compareItem(
    Map<String, Object?> reference,
    Map<String, Object?> flutter,
    String engineId,
    String axisId,
    int seed,
    int stepIndex,
  ) {
    final out = <Map<String, Object?>>[];
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'prompt_ar',
      referenceValue: reference['prompt_ar'],
      flutterValue: flutter['prompt_ar'],
      severity: 'major',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'choices_ar',
      referenceValue: _normalizeList(reference['choices_ar']),
      flutterValue: _normalizeList(flutter['choices_ar']),
      severity: 'major',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'correct_index',
      referenceValue: reference['correct_index'],
      flutterValue: flutter['correct_index'],
      severity: 'critical',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'explanation_ar',
      referenceValue: reference['explanation_ar'],
      flutterValue: flutter['explanation_ar'],
      severity: 'major',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'difficulty',
      referenceValue: reference['difficulty'],
      flutterValue: flutter['difficulty'],
      severity: 'major',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'distractor_tags',
      referenceValue: _normalizeList(reference['distractor_tags']),
      flutterValue: _normalizeList(flutter['distractor_tags']),
      severity: 'major',
    );
    _addDiff(
      out: out,
      engineId: engineId,
      axisId: axisId,
      seed: seed,
      stepIndex: stepIndex,
      field: 'params',
      referenceValue: _canonical(reference['params']),
      flutterValue: _canonical(flutter['params']),
      severity: 'major',
    );
    return out;
  }

  void _addDiff({
    required List<Map<String, Object?>> out,
    required String engineId,
    required String axisId,
    required int seed,
    required int stepIndex,
    required String field,
    required Object? referenceValue,
    required Object? flutterValue,
    required String severity,
  }) {
    final left = _canonical(referenceValue);
    final right = _canonical(flutterValue);
    if (_deepEquals(left, right)) return;
    out.add({
      'severity': severity,
      'field': field,
      'engine_id': engineId,
      'axis_id': axisId,
      'seed': seed,
      'step_index': stepIndex,
      'reference': left,
      'flutter': right,
    });
  }

  bool _deepEquals(Object? a, Object? b) {
    if (a == null || b == null) return a == b;
    if (a is num || a is String || a is bool) return a == b;
    return jsonEncode(a) == jsonEncode(b);
  }

  List<Object?> _normalizeList(Object? value) {
    if (value is List) return value.map((e) => e).toList(growable: false);
    return const <Object?>[];
  }

  Object? _canonical(Object? value) {
    if (value == null) return null;
    if (value is num || value is String || value is bool) return value;
    if (value is List) {
      return value.map(_canonical).toList(growable: false);
    }
    if (value is Map) {
      final map = Map<String, Object?>.from(value.cast<Object?, Object?>());
      final keys = map.keys.toList()..sort();
      final out = <String, Object?>{};
      for (final key in keys) {
        out[key] = _canonical(map[key]);
      }
      return out;
    }
    return '$value';
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
