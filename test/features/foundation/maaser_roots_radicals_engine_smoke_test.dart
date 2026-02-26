import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('roots_radicals adapter supports all declared axes', () {
    final adapter = getFoundationEngineAdapter(kRootsRadicalsEngineId);
    expect(adapter, isNotNull);

    final axes = getFoundationAxes(kRootsRadicalsEngineId);
    expect(axes.length, 10);

    for (final axis in axes) {
      final item = adapter!.generateItem(
        FoundationGenerationContext(
          engineId: kRootsRadicalsEngineId,
          axisId: axis.axisId,
          seed: 20260223,
          stepIndex: 10,
        ),
      );
      expect(item.engineId, kRootsRadicalsEngineId);
      expect(item.axisId, axis.axisId);
      expect(item.choicesAr.length, 4);
      expect(item.correctIndex, inInclusiveRange(0, 3));
      expect(item.promptAr, isNotEmpty);
      expect(item.explanationAr, isNotEmpty);
      expect(item.contractViolations(), isEmpty);
    }
  });
}
