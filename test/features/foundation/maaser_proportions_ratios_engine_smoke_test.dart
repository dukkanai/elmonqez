import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('proportions_ratios adapter supports all declared axes', () {
    final adapter = getFoundationEngineAdapter(kProportionsRatiosEngineId);
    expect(adapter, isNotNull);

    final axes = getFoundationAxes(kProportionsRatiosEngineId);
    expect(axes.length, 10);

    for (final axis in axes) {
      final item = adapter!.generateItem(
        FoundationGenerationContext(
          engineId: kProportionsRatiosEngineId,
          axisId: axis.axisId,
          seed: 20260223,
          stepIndex: 15,
        ),
      );
      expect(item.engineId, kProportionsRatiosEngineId);
      expect(item.axisId, axis.axisId);
      expect(item.choicesAr.length, 4);
      expect(item.correctIndex, inInclusiveRange(0, 3));
      expect(item.promptAr, isNotEmpty);
      expect(item.explanationAr, isNotEmpty);
      expect(item.contractViolations(), isEmpty);
    }
  });
}
