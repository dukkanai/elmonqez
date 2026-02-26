import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('arithmetic_mean adapter supports all declared axes', () {
    final adapter = getFoundationEngineAdapter(kArithmeticMeanEngineId);
    expect(adapter, isNotNull);

    final axes = getFoundationAxes(kArithmeticMeanEngineId);
    expect(axes.length, 9);

    for (final axis in axes) {
      final item = adapter!.generateItem(
        FoundationGenerationContext(
          engineId: kArithmeticMeanEngineId,
          axisId: axis.axisId,
          seed: 20260223,
          stepIndex: 2,
        ),
      );
      expect(item.engineId, kArithmeticMeanEngineId);
      expect(item.axisId, axis.axisId);
      expect(item.choicesAr.length, 4);
      expect(item.correctIndex, inInclusiveRange(0, 3));
      expect(item.promptAr, isNotEmpty);
      expect(item.explanationAr, isNotEmpty);
      expect(item.contractViolations(), isEmpty);
    }
  });
}
