import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_registry.dart';

class FoundationParityHarness {
  const FoundationParityHarness();

  Map<String, Object?> buildReportFromManifestJson(String manifestJson) {
    final decoded = jsonDecode(manifestJson);
    if (decoded is! Map) {
      throw FormatException('Manifest root must be an object.');
    }
    final manifest = Map<String, Object?>.from(
      decoded.cast<Object?, Object?>(),
    );
    return buildReport(manifest);
  }

  Map<String, Object?> buildReport(Map<String, Object?> manifest) {
    final manifestEnginesRaw = manifest['engines'];
    if (manifestEnginesRaw is! List) {
      throw FormatException('Manifest must contain "engines" list.');
    }

    final manifestEngines = <String, Map<String, Object?>>{};
    final manifestAxesByEngine = <String, Set<String>>{};
    for (final entry in manifestEnginesRaw) {
      if (entry is! Map) continue;
      final map = Map<String, Object?>.from(entry.cast<Object?, Object?>());
      final engineId = map['engine_id'] as String?;
      if (engineId == null || engineId.isEmpty) continue;
      manifestEngines[engineId] = map;
      final axesRaw = map['axes'];
      final axes = <String>{};
      if (axesRaw is List) {
        for (final axisEntry in axesRaw) {
          if (axisEntry is! Map) continue;
          final axisId = axisEntry['axis_id'] as String?;
          if (axisId != null && axisId.isNotEmpty) axes.add(axisId);
        }
      }
      manifestAxesByEngine[engineId] = axes;
    }

    final flutterEngines = getAllFoundationEngines();
    final flutterById = <String, FoundationEngineMeta>{
      for (final engine in flutterEngines) engine.engineId: engine,
    };
    final flutterAxesByEngine = <String, Set<String>>{
      for (final engine in flutterEngines)
        engine.engineId: getFoundationAxes(
          engine.engineId,
        ).map((e) => e.axisId).toSet(),
    };

    final manifestIds = manifestEngines.keys.toSet();
    final flutterIds = flutterById.keys.toSet();
    final missingEnginesInFlutter = manifestIds.difference(flutterIds).toList()
      ..sort();
    final extraEnginesInFlutter = flutterIds.difference(manifestIds).toList()
      ..sort();
    final overlap = manifestIds.intersection(flutterIds).toList()..sort();

    final perEngine = <Map<String, Object?>>[];
    for (final engineId in overlap) {
      final manifestAxes = manifestAxesByEngine[engineId] ?? const <String>{};
      final flutterAxes = flutterAxesByEngine[engineId] ?? const <String>{};
      final missingAxes = manifestAxes.difference(flutterAxes).toList()..sort();
      final extraAxes = flutterAxes.difference(manifestAxes).toList()..sort();

      final sampleViolations = <Map<String, Object?>>[];
      final adapter = getFoundationEngineAdapter(engineId);
      if (adapter != null && flutterAxes.isNotEmpty) {
        final axisIds = flutterAxes.toList()..sort();
        final sampleAxisIds = axisIds.take(2);
        for (final axisId in sampleAxisIds) {
          for (final seed in const <int>[7, 101]) {
            for (final stepIndex in const <int>[0, 1]) {
              final item = adapter.generateItem(
                FoundationGenerationContext(
                  engineId: engineId,
                  axisId: axisId,
                  seed: seed,
                  stepIndex: stepIndex,
                ),
              );
              final errors = item.contractViolations();
              if (item.engineId != engineId) {
                errors.add('engine_id_mismatch');
              }
              if (item.axisId != axisId) {
                errors.add('axis_id_mismatch');
              }
              if (errors.isNotEmpty) {
                sampleViolations.add({
                  'axis_id': axisId,
                  'seed': seed,
                  'step_index': stepIndex,
                  'violations': errors,
                });
              }
            }
          }
        }
      }

      perEngine.add({
        'engine_id': engineId,
        'manifest_axes': manifestAxes.length,
        'flutter_axes': flutterAxes.length,
        'missing_axes_in_flutter': missingAxes,
        'extra_axes_in_flutter': extraAxes,
        'sample_contract_violations': sampleViolations,
      });
    }

    final displayOrders = flutterEngines.map((e) => e.effectiveDisplayOrder);
    final uniqueDisplayOrders = displayOrders.toSet().length;
    final displayOrderUnique = uniqueDisplayOrders == flutterEngines.length;

    return {
      'schema_version': 'flutter-foundation-parity-report-v1',
      'manifest_totals': manifest['totals'],
      'flutter_totals': {
        'engines': flutterEngines.length,
        'axes': flutterAxesByEngine.values.fold<int>(0, (s, v) => s + v.length),
      },
      'display_order_unique': displayOrderUnique,
      'display_order_count': flutterEngines.length,
      'display_order_unique_count': uniqueDisplayOrders,
      'missing_engines_in_flutter': missingEnginesInFlutter,
      'extra_engines_in_flutter': extraEnginesInFlutter,
      'overlap_engines_count': overlap.length,
      'per_engine': perEngine,
      'summary': {
        'ready_for_strict_parity':
            missingEnginesInFlutter.isEmpty &&
            extraEnginesInFlutter.isEmpty &&
            displayOrderUnique,
      },
    };
  }
}
