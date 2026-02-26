import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_generator_contract.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('axis generator health is green on boundary golden contexts', () {
    final file = File('docs/foundation_golden_vectors.json');
    expect(
      file.existsSync(),
      isTrue,
      reason: 'Missing docs/foundation_golden_vectors.json',
    );

    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final vectors = (decoded['vectors'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    final byEngineAxis = <String, List<Map<String, dynamic>>>{};
    for (final v in vectors) {
      final key = '${v['engine_id']}|${v['axis_id']}';
      byEngineAxis.putIfAbsent(key, () => <Map<String, dynamic>>[]);
      byEngineAxis[key]!.add(v);
    }

    for (final engine in getAllFoundationEngines()) {
      final adapter = getFoundationEngineAdapter(engine.engineId);
      expect(adapter, isNotNull, reason: 'Missing adapter: ${engine.engineId}');

      for (final axis in getFoundationAxes(engine.engineId)) {
        final key = '${engine.engineId}|${axis.axisId}';
        final rows = byEngineAxis[key] ?? const <Map<String, dynamic>>[];
        expect(rows, isNotEmpty, reason: 'No vectors found for $key');

        final seeds = rows.map((e) => (e['seed'] as num).toInt()).toList()
          ..sort();
        final steps = rows.map((e) => (e['step_index'] as num).toInt()).toList()
          ..sort();

        final context = FoundationGenerationContext(
          engineId: engine.engineId,
          axisId: axis.axisId,
          seed: seeds.first,
          stepIndex: steps.last,
        );

        final health = evaluateAxisGeneratorHealth(
          adapter: adapter!,
          context: context,
        );

        expect(
          health.isHealthy,
          isTrue,
          reason:
              'Unhealthy generator: ${engine.engineId}/${axis.axisId} '
              '(deterministic=${health.deterministic}, '
              'unique=${health.uniqueChoices}, '
              'contract=${health.contractValid}, '
              'index=${health.correctIndexInRange})',
        );
      }
    }
  });
}
