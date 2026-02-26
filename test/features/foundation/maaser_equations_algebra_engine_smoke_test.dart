import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('equations_algebra adapter supports all declared axes', () {
    final adapter = getFoundationEngineAdapter(kEquationsAlgebraEngineId);
    expect(adapter, isNotNull);

    final axes = getFoundationAxes(kEquationsAlgebraEngineId);
    expect(axes.length, 15);

    for (final axis in axes) {
      final item = adapter!.generateItem(
        FoundationGenerationContext(
          engineId: kEquationsAlgebraEngineId,
          axisId: axis.axisId,
          seed: 20260223,
          stepIndex: 7,
        ),
      );
      expect(item.engineId, kEquationsAlgebraEngineId);
      expect(item.axisId, axis.axisId);
      expect(item.choicesAr.length, 4);
      expect(item.correctIndex, inInclusiveRange(0, 3));
      expect(item.promptAr, isNotEmpty);
      expect(item.explanationAr, isNotEmpty);
      expect(item.contractViolations(), isEmpty);
    }
  });
}
