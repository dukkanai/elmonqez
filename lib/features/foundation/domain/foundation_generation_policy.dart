const bool kFoundationReplayEnabled = bool.fromEnvironment(
  'FOUNDATION_REPLAY_ENABLED',
  defaultValue: true,
);

const String kFoundationReplayDisabledAxesCsv = String.fromEnvironment(
  'FOUNDATION_REPLAY_DISABLED_AXES',
  defaultValue: '',
);

const bool kFoundationGeneratorContractEnforced = bool.fromEnvironment(
  'FOUNDATION_GENERATOR_CONTRACT_ENFORCED',
  defaultValue: true,
);

bool shouldUseFoundationReplay() => kFoundationReplayEnabled;

bool shouldUseFoundationReplayForAxis(
  String engineId,
  String axisId, {
  Set<String>? disabledAxesOverride,
}) {
  if (!kFoundationReplayEnabled) return false;
  final disabledAxes =
      disabledAxesOverride ??
      _foundationReplayDisabledAxesDebugOverride ??
      _foundationReplayDisabledAxes;
  if (disabledAxes.isEmpty) return true;
  final scopedAxisKey = '$engineId::$axisId';
  return !disabledAxes.contains(axisId) &&
      !disabledAxes.contains(scopedAxisKey);
}

Set<String> _parseDisabledAxes(String csv) {
  final values = <String>{};
  for (final raw in csv.split(',')) {
    final value = raw.trim();
    if (value.isNotEmpty) values.add(value);
  }
  return values;
}

final Set<String> _foundationReplayDisabledAxes = _parseDisabledAxes(
  kFoundationReplayDisabledAxesCsv,
);

Set<String>? _foundationReplayDisabledAxesDebugOverride;

void setFoundationReplayDisabledAxesDebugOverride(Set<String>? value) {
  _foundationReplayDisabledAxesDebugOverride = value;
}
