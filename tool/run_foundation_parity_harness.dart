import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/foundation/application/foundation_parity_harness.dart';

Future<void> main() async {
  final manifestFile = File('docs/foundation_manifest.json');
  if (!await manifestFile.exists()) {
    stderr.writeln(
      'Missing manifest: ${manifestFile.path}. '
      'Run tool/export_foundation_manifest.mjs first.',
    );
    exitCode = 2;
    return;
  }

  final manifestJson = await manifestFile.readAsString();
  final harness = const FoundationParityHarness();
  final report = harness.buildReportFromManifestJson(manifestJson);
  report['generated_at_utc'] = DateTime.now().toUtc().toIso8601String();

  final reportFile = File('docs/foundation_parity_report.json');
  await reportFile.writeAsString(
    const JsonEncoder.withIndent('  ').convert(report),
  );

  final missing = (report['missing_engines_in_flutter'] as List?)?.length ?? 0;
  final extra = (report['extra_engines_in_flutter'] as List?)?.length ?? 0;
  final overlap = report['overlap_engines_count'];
  final displayUnique = report['display_order_unique'];

  stdout.writeln(
    'Parity report written: ${reportFile.path} '
    '(missing=$missing, extra=$extra, overlap=$overlap, displayUnique=$displayUnique)',
  );
}
