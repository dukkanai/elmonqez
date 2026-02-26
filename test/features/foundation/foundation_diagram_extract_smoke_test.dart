import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/diagram/foundation_diagram_extract.dart';

void main() {
  test('extracts parallel diagram payload from params', () {
    final payload = extractFoundationDiagram({
      'diagram_alt_ar': 'اختبار',
      'diagram_spec': {
        'kind': 'parallel_geom',
        'w': 320,
        'h': 220,
        'points': [
          {'id': 'a', 'x': 20, 'y': 30, 'label_ar': 'أ'},
          {'id': 'b', 'x': 200, 'y': 30, 'label_ar': 'ب'},
        ],
        'lines': [
          {'from': 'a', 'to': 'b', 'kind': 'line'},
        ],
      },
    });

    expect(payload, isNotNull);
    expect(payload!.altAr, 'اختبار');
    expect(payload.spec.points.length, 2);
    expect(payload.spec.lines.length, 1);
  });

  test('returns null when payload is invalid', () {
    final payload = extractFoundationDiagram({
      'diagram_spec': {'kind': 'unknown', 'points': [], 'lines': []},
    });
    expect(payload, isNull);
  });

  test('maps rect_basic spec into drawable payload', () {
    final payload = extractFoundationDiagram({
      'diagram_spec': {
        'kind': 'rect_basic',
        'width': 320,
        'height': 220,
        'length_ar': '8 سم',
        'width_ar': '5 سم',
        'labels_ar': ['أ', 'ب', 'ج', 'د'],
      },
    });

    expect(payload, isNotNull);
    expect(payload!.spec.points.length, greaterThanOrEqualTo(4));
    expect(payload.spec.lines.length, greaterThanOrEqualTo(4));
    expect(payload.spec.rightAngleMarks, isNotEmpty);
    expect(payload.spec.textLabels, isNotEmpty);
  });
}
