import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_generation_policy.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

Map<String, Object?> _canonicalize(Object? value) {
  if (value == null) return <String, Object?>{'v': null};
  if (value is num || value is String || value is bool) {
    return <String, Object?>{'v': value};
  }
  if (value is List) {
    return <String, Object?>{
      'v': value.map((e) => _canonicalize(e)['v']).toList(growable: false),
    };
  }
  if (value is Map) {
    final raw = Map<String, Object?>.from(value.cast<Object?, Object?>());
    final keys = raw.keys.toList()..sort();
    final out = <String, Object?>{};
    for (final k in keys) {
      out[k] = _canonicalize(raw[k])['v'];
    }
    return <String, Object?>{'v': out};
  }
  return <String, Object?>{'v': '$value'};
}

void main() {
  final engines = getAllFoundationEngines();
  final disabledAxes = <String>{};
  final allAxes = <Map<String, String>>[];

  for (final engine in engines) {
    final axes = getFoundationAxes(engine.engineId);
    for (final axis in axes) {
      allAxes.add(<String, String>{
        'engine_id': engine.engineId,
        'axis_id': axis.axisId,
      });
      disabledAxes.add(axis.axisId);
      disabledAxes.add('${engine.engineId}::${axis.axisId}');
    }
  }

  setFoundationReplayDisabledAxesDebugOverride(disabledAxes);

  final failures = <Map<String, Object?>>[];
  final warnings = <Map<String, Object?>>[];
  var totalChecks = 0;
  final seeds = <int>[7, 101, 100000];
  final steps = <int>[0, 1, 2, 3];

  try {
    for (final axis in allAxes) {
      final engineId = axis['engine_id']!;
      final axisId = axis['axis_id']!;
      final adapter = getFoundationEngineAdapter(engineId);
      if (adapter == null) {
        failures.add(<String, Object?>{
          'type': 'missing_adapter',
          'engine_id': engineId,
          'axis_id': axisId,
        });
        continue;
      }

      final promptSet = <String>{};
      final templateSet = <String>{};

      for (final seed in seeds) {
        for (final step in steps) {
          totalChecks += 1;
          final context = FoundationGenerationContext(
            engineId: engineId,
            axisId: axisId,
            seed: seed,
            stepIndex: step,
          );

          late FoundationGeneratedItem first;
          late FoundationGeneratedItem second;
          try {
            first = adapter.generateItem(context);
            second = adapter.generateItem(context);
          } catch (e) {
            failures.add(<String, Object?>{
              'type': 'generation_exception',
              'engine_id': engineId,
              'axis_id': axisId,
              'seed': seed,
              'step_index': step,
              'error': '$e',
            });
            continue;
          }

          final violations = first.contractViolations();
          if (violations.isNotEmpty) {
            failures.add(<String, Object?>{
              'type': 'contract_violations',
              'engine_id': engineId,
              'axis_id': axisId,
              'seed': seed,
              'step_index': step,
              'violations': violations,
            });
          }

          if (first.templateId == 'foundation:golden_replay') {
            failures.add(<String, Object?>{
              'type': 'replay_template_detected',
              'engine_id': engineId,
              'axis_id': axisId,
              'seed': seed,
              'step_index': step,
            });
          }

          final firstMap = _canonicalize(first.toMap())['v'];
          final secondMap = _canonicalize(second.toMap())['v'];
          if (jsonEncode(firstMap) != jsonEncode(secondMap)) {
            failures.add(<String, Object?>{
              'type': 'non_deterministic',
              'engine_id': engineId,
              'axis_id': axisId,
              'seed': seed,
              'step_index': step,
            });
          }

          promptSet.add(first.promptAr.trim());
          templateSet.add(first.templateId.trim());
        }
      }

      if (promptSet.length < 2) {
        warnings.add(<String, Object?>{
          'type': 'low_prompt_diversity',
          'engine_id': engineId,
          'axis_id': axisId,
          'unique_prompts': promptSet.length,
        });
      }
      if (templateSet.isEmpty) {
        warnings.add(<String, Object?>{
          'type': 'no_templates',
          'engine_id': engineId,
          'axis_id': axisId,
        });
      }
    }
  } finally {
    setFoundationReplayDisabledAxesDebugOverride(null);
  }

  final report = <String, Object?>{
    'schema_version': 'foundation-generator-integrity-v1',
    'generated_at_utc': DateTime.now().toUtc().toIso8601String(),
    'totals': <String, Object?>{
      'engines': engines.length,
      'axes': allAxes.length,
      'checks': totalChecks,
      'failures': failures.length,
      'warnings': warnings.length,
    },
    'summary': <String, Object?>{'all_axes_generator_safe': failures.isEmpty},
    'failures': failures,
    'warnings': warnings,
  };

  final outFile = File('docs/generator_integrity_report.json');
  outFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
  stdout.writeln(
    'Generator integrity report written: ${outFile.path} '
    '(axes=${allAxes.length}, failures=${failures.length}, warnings=${warnings.length})',
  );
}
