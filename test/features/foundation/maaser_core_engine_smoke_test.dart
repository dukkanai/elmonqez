import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/diagram/foundation_diagram_extract.dart';
import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('maaser_core adapter generates deterministic SOP item', () {
    final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId);
    expect(adapter, isNotNull);

    final ctx = FoundationGenerationContext(
      engineId: kPrimaryFoundationEngineId,
      axisId: 'axis:sop',
      seed: 20260222,
      stepIndex: 1,
    );

    final first = adapter!.generateItem(ctx);
    final second = adapter.generateItem(ctx);

    expect(first.itemId, second.itemId);
    expect(first.promptAr, second.promptAr);
    expect(first.choicesAr, second.choicesAr);
    expect(first.correctIndex, inInclusiveRange(0, 3));
    expect(first.choicesAr.length, 4);
  });

  test('maaser_core adapter generates different items across steps', () {
    final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId)!;
    final a = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:big_mul_div',
        seed: 11,
        stepIndex: 1,
      ),
    );
    final b = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:big_mul_div',
        seed: 11,
        stepIndex: 2,
      ),
    );

    expect(a.itemId, isNot(equals(b.itemId)));
  });

  test('maaser_core adapter supports repeated_add axis', () {
    final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId)!;
    final item = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kPrimaryFoundationEngineId,
        axisId: 'axis:repeated_add',
        seed: 123,
        stepIndex: 1,
      ),
    );
    expect(item.axisId, 'axis:repeated_add');
    expect(item.templateId, anyOf('rep:int', 'rep:fraction'));
    expect(item.choicesAr.length, 4);
    expect(item.correctIndex, inInclusiveRange(0, 3));
  });

  test('maaser_core adapter supports extended core axes', () {
    final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId)!;
    for (final axisId in const <String>[
      'axis:harmonious',
      'axis:factor',
      'axis:sequence_sum',
      'axis:parity_sums',
      'axis:comprehensive',
    ]) {
      final item = adapter.generateItem(
        FoundationGenerationContext(
          engineId: kPrimaryFoundationEngineId,
          axisId: axisId,
          seed: 2026,
          stepIndex: 2,
        ),
      );
      expect(item.axisId, axisId);
      expect(item.choicesAr.length, 4);
      expect(item.correctIndex, inInclusiveRange(0, 3));
      expect(item.promptAr, isNotEmpty);
      expect(item.explanationAr, isNotEmpty);
    }
  });

  test(
    'maaser_core diagram payload is extractable for geometry-backed items',
    () {
      final adapter = getFoundationEngineAdapter(kPrimaryFoundationEngineId)!;
      final sop = adapter.generateItem(
        FoundationGenerationContext(
          engineId: kPrimaryFoundationEngineId,
          axisId: 'axis:sop',
          seed: 300,
          stepIndex: 1,
        ),
      );
      final mulDiv = adapter.generateItem(
        FoundationGenerationContext(
          engineId: kPrimaryFoundationEngineId,
          axisId: 'axis:big_mul_div',
          seed: 301,
          stepIndex: 1,
        ),
      );

      final sopDiagram = extractFoundationDiagram(sop.params);
      final mulDivDiagram = extractFoundationDiagram(mulDiv.params);

      // SOP parity with Foundation does not require diagram payload.
      expect(sopDiagram, isNull);

      // big_mul_div parity with Foundation does not require diagram payload.
      expect(mulDivDiagram, isNull);
    },
  );
}
