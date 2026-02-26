import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/application/foundation_parity_harness.dart';

void main() {
  test('builds parity report from manifest and keeps display order unique', () {
    final file = File('docs/foundation_manifest.json');
    expect(file.existsSync(), isTrue);

    final jsonText = file.readAsStringSync();
    final harness = const FoundationParityHarness();
    final report = harness.buildReportFromManifestJson(jsonText);

    expect(report['schema_version'], 'flutter-foundation-parity-report-v1');
    expect(report['display_order_unique'], isTrue);

    final overlap = report['overlap_engines_count'] as int;
    expect(overlap, greaterThan(0));

    final perEngine = report['per_engine'] as List;
    final violations = <Object?>[];
    for (final item in perEngine) {
      if (item is! Map) continue;
      final row = Map<String, Object?>.from(item.cast<Object?, Object?>());
      final sample = row['sample_contract_violations'];
      if (sample is List && sample.isNotEmpty) {
        violations.add({'engine_id': row['engine_id'], 'issues': sample});
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Contract violations found: ${jsonEncode(violations)}',
    );
  });
}
