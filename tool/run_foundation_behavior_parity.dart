import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/foundation/application/foundation_behavior_parity.dart';

Future<void> main() async {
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
  final harness = const FoundationBehaviorParityHarness();
  final report = harness.compareFromVectorsJson(vectorsJson);

  final reportFile = File('docs/foundation_behavior_parity_report.json');
  await reportFile.writeAsString(
    const JsonEncoder.withIndent('  ').convert(report),
  );

  final gapsFile = File('docs/foundation_behavior_gaps.md');
  await gapsFile.writeAsString(_renderGapsMarkdown(report));

  final severity = Map<String, Object?>.from(
    (report['severity'] as Map).cast<Object?, Object?>(),
  );
  stdout.writeln(
    'Behavior parity report written: ${reportFile.path} '
    '(critical=${severity['critical']}, major=${severity['major']}, minor=${severity['minor']})',
  );
}

String _renderGapsMarkdown(Map<String, Object?> report) {
  final totals = Map<String, Object?>.from(
    (report['totals'] as Map).cast<Object?, Object?>(),
  );
  final severity = Map<String, Object?>.from(
    (report['severity'] as Map).cast<Object?, Object?>(),
  );
  final gapsRaw = report['gaps'];
  final gaps = gapsRaw is List ? gapsRaw.cast<Map>() : const <Map>[];

  final buffer = StringBuffer()
    ..writeln('# Foundation Behavioral Parity Gaps')
    ..writeln()
    ..writeln('## Summary')
    ..writeln('- vectors: ${totals['vectors']}')
    ..writeln('- matched: ${totals['matched']}')
    ..writeln('- gaps: ${totals['gaps']}')
    ..writeln('- critical: ${severity['critical']}')
    ..writeln('- major: ${severity['major']}')
    ..writeln('- minor: ${severity['minor']}')
    ..writeln();

  if (gaps.isEmpty) {
    buffer.writeln('No gaps detected.');
    return buffer.toString();
  }

  buffer
    ..writeln('## Gaps')
    ..writeln('| severity | engine | axis | seed | step | field |')
    ..writeln('|---|---|---|---:|---:|---|');

  for (final gap in gaps) {
    buffer.writeln(
      '| ${gap['severity']} | ${gap['engine_id']} | ${gap['axis_id']} | '
      '${gap['seed']} | ${gap['step_index']} | ${gap['field']} |',
    );
  }

  return buffer.toString();
}
