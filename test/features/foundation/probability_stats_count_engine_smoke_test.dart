import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('probability stats adapter is registered and deterministic', () {
    final adapter = getFoundationEngineAdapter(kProbabilityStatsEngineId);
    expect(adapter, isNotNull);

    final ctx = FoundationGenerationContext(
      engineId: kProbabilityStatsEngineId,
      axisId: 'a_sample_space',
      seed: 20260222,
      stepIndex: 2,
    );
    final first = adapter!.generateItem(ctx);
    final second = adapter.generateItem(ctx);

    expect(first.promptAr, second.promptAr);
    expect(first.choicesAr, second.choicesAr);
    expect(first.correctIndex, inInclusiveRange(0, 3));
    expect(first.choicesAr.length, 4);
  });

  test('probability stats adapter supports core axes', () {
    final adapter = getFoundationEngineAdapter(kProbabilityStatsEngineId)!;
    final a = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_prob_basics',
        seed: 7,
        stepIndex: 1,
      ),
    );
    final b = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_statistics',
        seed: 7,
        stepIndex: 2,
      ),
    );
    final c = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_prob_compound',
        seed: 8,
        stepIndex: 1,
      ),
    );
    final d = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_counting_principle',
        seed: 9,
        stepIndex: 1,
      ),
    );
    final e = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_perm_comb',
        seed: 10,
        stepIndex: 1,
      ),
    );

    expect(a.axisId, 'a_prob_basics');
    expect(a.templateId, startsWith('pb_'));
    expect(b.axisId, 'a_statistics');
    expect(b.templateId, startsWith('st_'));
    expect(c.templateId, startsWith('pc_'));
    expect(d.templateId, startsWith('cp_'));
    expect(e.templateId, startsWith('pc_'));
  });

  test('probability stats adapter keeps 4 unique choices across seeds', () {
    final adapter = getFoundationEngineAdapter(kProbabilityStatsEngineId)!;
    const axes = [
      'a_sample_space',
      'a_prob_basics',
      'a_statistics',
      'a_prob_compound',
      'a_counting_principle',
      'a_perm_comb',
    ];

    for (final axis in axes) {
      for (var seed = 1; seed <= 60; seed++) {
        final item = adapter.generateItem(
          FoundationGenerationContext(
            engineId: kProbabilityStatsEngineId,
            axisId: axis,
            seed: seed,
            stepIndex: seed % 7,
          ),
        );
        expect(item.choicesAr.length, 4);
        expect(item.choicesAr.toSet().length, 4);
        expect(item.correctIndex, inInclusiveRange(0, 3));
      }
    }
  });

  test('statistics axis keeps textual params contract', () {
    final adapter = getFoundationEngineAdapter(kProbabilityStatsEngineId)!;
    final item = adapter.generateItem(
      FoundationGenerationContext(
        engineId: kProbabilityStatsEngineId,
        axisId: 'a_statistics',
        seed: 77,
        stepIndex: 3,
      ),
    );

    expect(item.axisId, 'a_statistics');
    final params = item.params ?? const <String, Object?>{};
    expect(params, isNotEmpty);
    expect(params['mode'], isA<int>());
  });
}
