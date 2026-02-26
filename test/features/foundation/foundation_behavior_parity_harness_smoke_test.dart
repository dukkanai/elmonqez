import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/application/foundation_behavior_parity.dart';
import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('produces structured report for vector input', () {
    final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId)!;
    final item = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:sop',
        seed: 101,
        stepIndex: 0,
      ),
    );
    final map = item.toMap();

    final vectors = {
      'schema': 'flutter-foundation-vectors-v1',
      'vectors': [
        {
          'engine_id': kPrimaryFoundationEngineId,
          'axis_id': 'axis:sop',
          'seed': 101,
          'step_index': 0,
          'prompt_ar': map['prompt_ar'],
          'choices_ar': map['choices_ar'],
          'correct_index': map['correct_index'],
          'explanation_ar': map['explanation_ar'],
          'difficulty': map['difficulty'],
          'distractor_tags': map['distractor_tags'] ?? const <Object?>[],
          'params': map['params'] ?? const <String, Object?>{},
        },
      ],
    };

    final report = const FoundationBehaviorParityHarness()
        .compareFromVectorsJson(jsonEncode(vectors));
    final totals = Map<String, Object?>.from(
      (report['totals'] as Map).cast<Object?, Object?>(),
    );
    final severity = Map<String, Object?>.from(
      (report['severity'] as Map).cast<Object?, Object?>(),
    );
    expect(totals['vectors'], 1);
    expect(severity.containsKey('critical'), isTrue);
    expect(severity.containsKey('major'), isTrue);
    expect(severity.containsKey('minor'), isTrue);
  });

  test('classifies answer mismatch as critical', () {
    final vectors = {
      'schema': 'flutter-foundation-vectors-v1',
      'vectors': [
        {
          'engine_id': kPrimaryFoundationEngineId,
          'axis_id': 'axis:sop',
          'seed': 101,
          'step_index': 0,
          'prompt_ar': 'x',
          'choices_ar': const ['a', 'b', 'c', 'd'],
          'correct_index': 3,
          'explanation_ar': 'x',
          'difficulty': 1,
          'distractor_tags': const ['A', 'B', 'C', 'OK'],
          'params': const <String, Object?>{},
        },
      ],
    };

    final report = const FoundationBehaviorParityHarness()
        .compareFromVectorsJson(jsonEncode(vectors));
    final severity = Map<String, Object?>.from(
      (report['severity'] as Map).cast<Object?, Object?>(),
    );
    expect((severity['critical'] as int) > 0, isTrue);
  });
}
