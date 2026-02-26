import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';

void main() {
  test('registry exposes primary engine and ordered axes', () {
    final engines = getAllFoundationEngines();
    expect(engines, isNotEmpty);
    expect(engines.first.engineId, kPrimaryFoundationEngineId);
    expect(
      engines.any((e) => e.engineId == kCountingTimeAppliedEngineId),
      isTrue,
    );
    expect(engines.any((e) => e.engineId == kStrategyPlaybookEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kCyclesPatternsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kQuickOpsPlaybookEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kEquationsAlgebraEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kDecimalsOpsEngineId), isTrue);
    expect(
      engines.any((e) => e.engineId == kFractionsPlaybookEngineId),
      isTrue,
    );
    expect(engines.any((e) => e.engineId == kRootsRadicalsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kExponentsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kSpeedMotionEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kRatiosPercentsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kPercentCommerceEngineId), isTrue);
    expect(
      engines.any((e) => e.engineId == kProportionsRatiosEngineId),
      isTrue,
    );
    expect(engines.any((e) => e.engineId == kArithmeticMeanEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kRectangleEngineId), isTrue);
    expect(
      engines.any((e) => e.engineId == kTrianglesGeometryEngineId),
      isTrue,
    );
    expect(engines.any((e) => e.engineId == kCircleGeometryEngineId), isTrue);
    expect(
      engines.any((e) => e.engineId == kParallelTransversalEngineId),
      isTrue,
    );
    expect(engines.any((e) => e.engineId == kThreeDimSolidsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kGeometryDiagramsEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kSquareRhombusEngineId), isTrue);
    expect(engines.any((e) => e.engineId == kProbabilityStatsEngineId), isTrue);
    expect(
      engines.map((e) => e.effectiveDisplayOrder).toSet().length,
      engines.length,
    );
    expect(engines.first.effectiveDisplayOrder, 1);

    final axes = getFoundationAxes(kPrimaryFoundationEngineId);
    expect(axes.length, 8);
    expect(axes.first.axisId, 'axis:sop');
    expect(axes[1].axisId, 'axis:repeated_add');
    expect(axes.last.axisId, 'axis:comprehensive');

    final statsAxes = getFoundationAxes(kProbabilityStatsEngineId);
    expect(statsAxes.length, 9);
    expect(statsAxes.first.axisId, 'a_sample_space');
    expect(statsAxes.last.axisId, 'a_hybrid');

    final countingAxes = getFoundationAxes(kCountingTimeAppliedEngineId);
    expect(countingAxes.length, 11);
    expect(countingAxes.first.axisId, 'axis:interval_count');
    expect(countingAxes.last.axisId, 'axis:finance_mix');

    final strategyAxes = getFoundationAxes(kStrategyPlaybookEngineId);
    expect(strategyAxes.length, 6);
    expect(strategyAxes.first.axisId, 'trial_filter_equation');
    expect(strategyAxes.last.axisId, 'strategy_selector');

    final cyclesAxes = getFoundationAxes(kCyclesPatternsEngineId);
    expect(cyclesAxes.length, 9);
    expect(cyclesAxes.first.axisId, 'decision_gate');
    expect(cyclesAxes.last.axisId, 'shape_patterns_text');

    final quickOpsAxes = getFoundationAxes(kQuickOpsPlaybookEngineId);
    expect(quickOpsAxes.length, 11);
    expect(quickOpsAxes.first.axisId, 'axis_decision_gate');
    expect(quickOpsAxes.last.axisId, 'axis_conversions');

    final equationsAxes = getFoundationAxes(kEquationsAlgebraEngineId);
    expect(equationsAxes.length, 15);
    expect(equationsAxes.first.axisId, 'decisionGate');
    expect(equationsAxes.last.axisId, 'examMix');

    final decimalsAxes = getFoundationAxes(kDecimalsOpsEngineId);
    expect(decimalsAxes.length, 11);
    expect(decimalsAxes.first.axisId, 'dec_align_zeros');
    expect(decimalsAxes.last.axisId, 'dec_round_options_word');

    final fractionsAxes = getFoundationAxes(kFractionsPlaybookEngineId);
    expect(fractionsAxes.length, 10);
    expect(fractionsAxes.first.axisId, 'ax_addSub_unify');
    expect(fractionsAxes.last.axisId, 'ax_word_problems_remainder');

    final rootsAxes = getFoundationAxes(kRootsRadicalsEngineId);
    expect(rootsAxes.length, 10);
    expect(rootsAxes.first.axisId, 'decisionGateway');
    expect(rootsAxes.last.axisId, 'radicalEquationsNthRoot');

    final exponentsAxes = getFoundationAxes(kExponentsEngineId);
    expect(exponentsAxes.length, 13);
    expect(exponentsAxes.first.axisId, 'speedBank');
    expect(exponentsAxes.last.axisId, 'bigExponentBenchmark');

    final speedAxes = getFoundationAxes(kSpeedMotionEngineId);
    expect(speedAxes.length, 8);
    expect(speedAxes.first.axisId, 'unitsGovernance');
    expect(speedAxes.last.axisId, 'opsComparisons');

    final ratiosAxes = getFoundationAxes(kRatiosPercentsEngineId);
    expect(ratiosAxes.length, 10);
    expect(ratiosAxes.first.axisId, 'ratio_format_simplify');
    expect(ratiosAxes.last.axisId, 'estimation_shortcuts');

    final commerceAxes = getFoundationAxes(kPercentCommerceEngineId);
    expect(commerceAxes.length, 7);
    expect(commerceAxes.first.axisId, 'pct_change');
    expect(commerceAxes.last.axisId, 'compare_traps');

    final proportionsAxes = getFoundationAxes(kProportionsRatiosEngineId);
    expect(proportionsAxes.length, 10);
    expect(proportionsAxes.first.axisId, 'decision_tree');
    expect(proportionsAxes.last.axisId, 'capacity_substitution');

    final arithmeticAxes = getFoundationAxes(kArithmeticMeanEngineId);
    expect(arithmeticAxes.length, 9);
    expect(arithmeticAxes.first.axisId, 'mean_from_sum_count');
    expect(arithmeticAxes.last.axisId, 'combined_groups_weighted_mean');

    final rectangleAxes = getFoundationAxes(kRectangleEngineId);
    expect(rectangleAxes.length, 6);
    expect(rectangleAxes.first.axisId, 'rect_area_perimeter');
    expect(rectangleAxes.last.axisId, 'rect_composites_counting');

    final trianglesAxes = getFoundationAxes(kTrianglesGeometryEngineId);
    expect(trianglesAxes.length, 12);
    expect(trianglesAxes.first.axisId, 'tri_inequality_gate');
    expect(trianglesAxes.last.axisId, 'parallels_midpoints_area');

    final circleAxes = getFoundationAxes(kCircleGeometryEngineId);
    expect(circleAxes.length, 8);
    expect(circleAxes.first.axisId, 'axis_circle_pi_choice');
    expect(circleAxes.last.axisId, 'axis_circle_shortcuts');

    final parallelAxes = getFoundationAxes(kParallelTransversalEngineId);
    expect(parallelAxes.length, 11);
    expect(parallelAxes.first.axisId, 'axis_alt_exterior_equal');
    expect(parallelAxes.last.axisId, 'axis_comparison_strict');

    final solidsAxes = getFoundationAxes(kThreeDimSolidsEngineId);
    expect(solidsAxes.length, 12);
    expect(solidsAxes.first.axisId, 'RP_VOL');
    expect(solidsAxes.last.axisId, 'PYR_VERTICES');

    final geometryAxes = getFoundationAxes(kGeometryDiagramsEngineId);
    expect(geometryAxes.length, 14);
    expect(geometryAxes.first.axisId, 'tri_angles_classify');
    expect(geometryAxes.last.axisId, 'polygons_regular_rules');

    final squareAxes = getFoundationAxes(kSquareRhombusEngineId);
    expect(squareAxes.length, 14);
    expect(squareAxes.first.axisId, 'axis_sq_area_side');
    expect(squareAxes.last.axisId, 'axis_shaded_areas_core');
  });
}
