import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/domain/foundation_generation_policy.dart';

void main() {
  test('replay stays enabled by default when no axis is disabled', () {
    expect(
      shouldUseFoundationReplayForAxis(
        'eng:foundation:quant:maaser_core',
        'axis:sop',
      ),
      isTrue,
    );
  });

  test('disables replay when axis id is listed', () {
    expect(
      shouldUseFoundationReplayForAxis(
        'eng:foundation:quant:maaser_core',
        'axis:sop',
        disabledAxesOverride: {'axis:sop'},
      ),
      isFalse,
    );
    expect(
      shouldUseFoundationReplayForAxis(
        'eng:foundation:quant:maaser_core',
        'axis:big_mul_div',
        disabledAxesOverride: {'axis:sop'},
      ),
      isTrue,
    );
  });

  test('disables replay only for scoped axis key when provided', () {
    const engineA = 'eng:foundation:quant:maaser_core';
    const engineB = 'eng:foundation:quant:counting_time_applied';
    const axisId = 'axis:sop';

    expect(
      shouldUseFoundationReplayForAxis(
        engineA,
        axisId,
        disabledAxesOverride: {'$engineA::$axisId'},
      ),
      isFalse,
    );
    expect(
      shouldUseFoundationReplayForAxis(
        engineB,
        axisId,
        disabledAxesOverride: {'$engineA::$axisId'},
      ),
      isTrue,
    );
  });

  test('debug override is applied when explicit override is absent', () {
    const engine = 'eng:foundation:quant:maaser_core';
    const axisId = 'axis:sop';
    setFoundationReplayDisabledAxesDebugOverride({'$engine::$axisId'});
    addTearDown(() => setFoundationReplayDisabledAxesDebugOverride(null));

    expect(shouldUseFoundationReplayForAxis(engine, axisId), isFalse);
    expect(shouldUseFoundationReplayForAxis(engine, 'axis:factor'), isTrue);
  });
}
