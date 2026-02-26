import 'dart:convert';

import 'foundation_engine_adapter.dart';
import 'foundation_generation_policy.dart';

class AxisGeneratorHealth {
  const AxisGeneratorHealth({
    required this.deterministic,
    required this.uniqueChoices,
    required this.contractValid,
    required this.correctIndexInRange,
  });

  final bool deterministic;
  final bool uniqueChoices;
  final bool contractValid;
  final bool correctIndexInRange;

  bool get isHealthy =>
      deterministic && uniqueChoices && contractValid && correctIndexInRange;
}

void assertGeneratorContract(FoundationGeneratedItem item) {
  if (!kFoundationGeneratorContractEnforced) return;
  final violations = item.contractViolations();
  if (violations.isNotEmpty) {
    throw StateError(
      'Generator contract violations for ${item.engineId}/${item.axisId}: '
      '${violations.join(', ')}',
    );
  }
}

AxisGeneratorHealth evaluateAxisGeneratorHealth({
  required FoundationEngineAdapter adapter,
  required FoundationGenerationContext context,
}) {
  final first = adapter.generateItem(context);
  final second = adapter.generateItem(context);

  final deterministic = _deepEquals(first.toMap(), second.toMap());
  final uniqueChoices =
      first.choicesAr.length == 4 && first.choicesAr.toSet().length == 4;
  final contractValid = first.contractViolations().isEmpty;
  final correctIndexInRange =
      first.correctIndex >= 0 && first.correctIndex < first.choicesAr.length;

  return AxisGeneratorHealth(
    deterministic: deterministic,
    uniqueChoices: uniqueChoices,
    contractValid: contractValid,
    correctIndexInRange: correctIndexInRange,
  );
}

bool _deepEquals(Object? a, Object? b) {
  return jsonEncode(_canonical(a)) == jsonEncode(_canonical(b));
}

Object? _canonical(Object? value) {
  if (value == null || value is num || value is String || value is bool) {
    return value;
  }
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
