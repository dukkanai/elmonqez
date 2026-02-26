import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/foundation/application/foundation_behavior_parity.dart';
import 'package:flutter_app/features/foundation/domain/foundation_generation_policy.dart';

Future<void> main(List<String> args) async {
  final key = args.isNotEmpty ? args.first : 'three_dim_solids_v1::RP_VOL';
  final vectorsFile = File('docs/foundation_golden_vectors.json');
  final vectorsJson = await vectorsFile.readAsString();
  final decoded = jsonDecode(vectorsJson) as Map<String, Object?>;

  setFoundationReplayDisabledAxesDebugOverride({key});
  try {
    final report = const FoundationBehaviorParityHarness().compare(decoded);
    final severity = Map<String, Object?>.from(
      (report['severity'] as Map).cast<Object?, Object?>(),
    );
    stdout.writeln(
      'key=$key severity: critical=${severity['critical']} major=${severity['major']} minor=${severity['minor']}',
    );
    final gaps = (report['gaps'] as List).cast<Map>();
    var count = 0;
    for (final g in gaps) {
      if ('${g['engine_id']}::${g['axis_id']}' == key) {
        count += 1;
        if (count <= 8) {
          stdout.writeln(jsonEncode(g));
        }
      }
    }
    stdout.writeln('axis gaps count=$count');
  } finally {
    setFoundationReplayDisabledAxesDebugOverride(null);
  }
}
