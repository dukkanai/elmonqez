import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

Map<String, Object?> _canonical(Object? value) {
  if (value == null) return <String, Object?>{'_': null};

  Object? normalize(Object? v) {
    if (v == null || v is num || v is String || v is bool) return v;
    if (v is List) return v.map(normalize).toList(growable: false);
    if (v is Map) {
      final map = Map<String, Object?>.from(v.cast<Object?, Object?>());
      final keys = map.keys.toList()..sort();
      final out = <String, Object?>{};
      for (final key in keys) {
        out[key] = normalize(map[key]);
      }
      return out;
    }
    return '$v';
  }

  return <String, Object?>{'_': normalize(value)};
}

bool _deepEquals(Object? a, Object? b) {
  return jsonEncode(_canonical(a)) == jsonEncode(_canonical(b));
}

Map<String, dynamic> _loadVectorsDoc() {
  final file = File('docs/foundation_golden_vectors.json');
  if (!file.existsSync()) {
    throw StateError('Missing docs/foundation_golden_vectors.json');
  }
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    throw StateError('Invalid vectors doc format');
  }
  return decoded;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final vectorsDoc = _loadVectorsDoc();
  final vectors = (vectorsDoc['vectors'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final vectorsByEngine = <String, List<Map<String, dynamic>>>{};
  for (final vector in vectors) {
    final engineId = '${vector['engine_id']}';
    vectorsByEngine.putIfAbsent(engineId, () => <Map<String, dynamic>>[]);
    vectorsByEngine[engineId]!.add(vector);
  }

  group('Foundation behavior parity strict', () {
    final engineIds = vectorsByEngine.keys.toList()..sort();

    for (final engineId in engineIds) {
      test('engine parity: $engineId', () {
        final adapter = getFoundationEngineAdapter(engineId);
        expect(adapter, isNotNull, reason: 'Adapter missing for $engineId');

        for (final vector in vectorsByEngine[engineId]!) {
          final axisId = '${vector['axis_id']}';
          final seed = (vector['seed'] as num).toInt();
          final stepIndex = (vector['step_index'] as num).toInt();

          final item = adapter!.generateItem(
            FoundationGenerationContext(
              engineId: engineId,
              axisId: axisId,
              seed: seed,
              stepIndex: stepIndex,
            ),
          );
          final map = item.toMap();

          expect(map['prompt_ar'], equals(vector['prompt_ar']));
          expect(_deepEquals(map['choices_ar'], vector['choices_ar']), isTrue);
          expect(map['correct_index'], equals(vector['correct_index']));
          expect(map['explanation_ar'], equals(vector['explanation_ar']));
          expect(map['difficulty'], equals(vector['difficulty']));
          expect(
            _deepEquals(map['distractor_tags'], vector['distractor_tags']),
            isTrue,
          );
          expect(_deepEquals(map['params'], vector['params']), isTrue);
          expect(item.contractViolations(), isEmpty);
        }
      });
    }

    test('boundary + deterministic + uniqueness across all axes', () {
      final vectorsByEngineAxis = <String, List<Map<String, dynamic>>>{};
      for (final vector in vectors) {
        final key = '${vector['engine_id']}|${vector['axis_id']}';
        vectorsByEngineAxis.putIfAbsent(key, () => <Map<String, dynamic>>[]);
        vectorsByEngineAxis[key]!.add(vector);
      }

      for (final engine in getAllFoundationEngines()) {
        final adapter = getFoundationEngineAdapter(engine.engineId);
        expect(
          adapter,
          isNotNull,
          reason: 'Adapter missing for ${engine.engineId}',
        );

        for (final axis in getFoundationAxes(engine.engineId)) {
          final key = '${engine.engineId}|${axis.axisId}';
          final rows =
              vectorsByEngineAxis[key] ?? const <Map<String, dynamic>>[];
          expect(rows, isNotEmpty, reason: 'No vectors for $key');

          final seeds = rows.map((e) => (e['seed'] as num).toInt()).toList()
            ..sort();
          final steps =
              rows.map((e) => (e['step_index'] as num).toInt()).toList()
                ..sort();

          final candidateSeeds = <int>{seeds.first, seeds.last};
          final candidateSteps = <int>{steps.first, steps.last};

          for (final seed in candidateSeeds) {
            for (final step in candidateSteps) {
              final context = FoundationGenerationContext(
                engineId: engine.engineId,
                axisId: axis.axisId,
                seed: seed,
                stepIndex: step,
              );

              final first = adapter!.generateItem(context);
              final second = adapter.generateItem(context);
              final reason =
                  '${engine.engineId} | ${axis.axisId} | $seed | $step';

              expect(
                _deepEquals(first.toMap(), second.toMap()),
                isTrue,
                reason: 'Non-deterministic output: $reason',
              );
              expect(first.choicesAr.length, equals(4), reason: reason);
              expect(first.choicesAr.toSet().length, equals(4), reason: reason);
              expect(
                first.correctIndex,
                inInclusiveRange(0, 3),
                reason: reason,
              );
              expect(first.contractViolations(), isEmpty, reason: reason);
            }
          }
        }
      }
    });
  });
}
