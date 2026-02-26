import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/foundation/application/foundation_behavior_parity.dart';
import 'package:flutter_app/features/foundation/domain/foundation_generation_policy.dart';

Future<void> main(List<String> args) async {
  final maxKeys = _parseIntArg(args, '--max') ?? 20;
  final vectorsFile = File('docs/foundation_golden_vectors.json');
  if (!await vectorsFile.exists()) {
    stderr.writeln(
      'Missing vectors: ${vectorsFile.path}. '
      'Run tool/export_foundation_golden_vectors.sh first.',
    );
    exitCode = 2;
    return;
  }

  final vectorsJson = await vectorsFile.readAsString();
  final decoded = jsonDecode(vectorsJson);
  if (decoded is! Map) {
    throw const FormatException('Vectors root must be object');
  }
  final vectorsDoc = Map<String, Object?>.from(
    decoded.cast<Object?, Object?>(),
  );
  final vectorsRaw = vectorsDoc['vectors'];
  if (vectorsRaw is! List) {
    throw const FormatException('Vectors document missing vectors list');
  }

  final axisKeys = <String>{};
  for (final raw in vectorsRaw) {
    if (raw is! Map) continue;
    final row = Map<String, Object?>.from(raw.cast<Object?, Object?>());
    final engineId = '${row['engine_id'] ?? ''}'.trim();
    final axisId = '${row['axis_id'] ?? ''}'.trim();
    if (engineId.isEmpty || axisId.isEmpty) continue;
    axisKeys.add('$engineId::$axisId');
  }

  final selected = axisKeys.take(maxKeys).toList(growable: false);
  final harness = const FoundationBehaviorParityHarness();
  final rows = <Map<String, Object?>>[];

  try {
    for (var i = 0; i < selected.length; i++) {
      final key = selected[i];
      setFoundationReplayDisabledAxesDebugOverride({key});
      final report = harness.compare(vectorsDoc);
      final severity = Map<String, Object?>.from(
        (report['severity'] as Map).cast<Object?, Object?>(),
      );
      final critical = (severity['critical'] as num?)?.toInt() ?? 0;
      final major = (severity['major'] as num?)?.toInt() ?? 0;
      final minor = (severity['minor'] as num?)?.toInt() ?? 0;
      final ready = critical == 0 && major == 0;
      stdout.writeln(
        '[${i + 1}/${selected.length}] $key -> '
        'critical=$critical major=$major minor=$minor ready=$ready',
      );
      rows.add({
        'key': key,
        'critical': critical,
        'major': major,
        'minor': minor,
        'ready': ready,
      });
    }
  } finally {
    setFoundationReplayDisabledAxesDebugOverride(null);
  }

  final readyKeys = rows
      .where((row) => row['ready'] == true)
      .map((row) => row['key'])
      .toList(growable: false);
  final out = <String, Object?>{
    'schema_version': 'foundation-replay-readiness-v1',
    'generated_at_utc': DateTime.now().toUtc().toIso8601String(),
    'total_unique_axes': axisKeys.length,
    'tested_axes': selected.length,
    'ready_axes': readyKeys.length,
    'ready_keys': readyKeys,
    'rows': rows,
  };

  const encoder = JsonEncoder.withIndent('  ');
  final outFile = File('docs/replay_disable_readiness_report.json');
  await outFile.writeAsString(encoder.convert(out));
  stdout.writeln('Readiness report written: ${outFile.path}');
}

int? _parseIntArg(List<String> args, String name) {
  for (var i = 0; i < args.length; i++) {
    if (args[i] == name && i + 1 < args.length) {
      return int.tryParse(args[i + 1]);
    }
    if (args[i].startsWith('$name=')) {
      return int.tryParse(args[i].substring(name.length + 1));
    }
  }
  return null;
}
