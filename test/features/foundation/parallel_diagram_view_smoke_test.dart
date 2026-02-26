import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/foundation/diagram/parallel_diagram_spec.dart';
import 'package:flutter_app/features/foundation/presentation/widgets/parallel_diagram_view.dart';

void main() {
  testWidgets('renders parallel diagram view with labels', (tester) async {
    final spec = ParallelDiagramSpec(
      width: 320,
      height: 220,
      points: [
        ParallelDiagramPoint(id: 'a', x: 40, y: 40, labelAr: 'أ'),
        ParallelDiagramPoint(id: 'b', x: 280, y: 40, labelAr: 'ب'),
        ParallelDiagramPoint(id: 'c', x: 70, y: 180, labelAr: 'ج'),
      ],
      lines: [
        ParallelDiagramLine(from: 'a', to: 'b', kind: 'line'),
        ParallelDiagramLine(from: 'a', to: 'c', kind: 'transversal'),
      ],
      textLabels: [ParallelDiagramTextLabel(x: 150, y: 120, textAr: 'قاطع')],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: ParallelDiagramView(spec: spec, altAr: 'رسم اختبار'),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ParallelDiagramView), findsOneWidget);
    expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    expect(find.text('قاطع'), findsOneWidget);
  });
}
