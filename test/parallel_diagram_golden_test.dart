import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/app/theme/app_theme.dart';
import 'package:flutter_app/features/foundation/diagram/parallel_diagram_spec.dart';
import 'package:flutter_app/features/foundation/presentation/widgets/parallel_diagram_view.dart';

void main() {
  testWidgets('parallel diagram golden', (WidgetTester tester) async {
    final spec = ParallelDiagramSpec(
      width: 320,
      height: 220,
      points: [
        ParallelDiagramPoint(id: 'a', x: 40, y: 50, labelAr: 'أ'),
        ParallelDiagramPoint(id: 'b', x: 280, y: 50, labelAr: 'ب'),
        ParallelDiagramPoint(id: 'c', x: 40, y: 170, labelAr: 'ج'),
        ParallelDiagramPoint(id: 'd', x: 280, y: 170, labelAr: 'د'),
        ParallelDiagramPoint(id: 'e', x: 130, y: 30, labelAr: 'هـ'),
        ParallelDiagramPoint(id: 'f', x: 190, y: 190, labelAr: 'و'),
      ],
      lines: [
        ParallelDiagramLine(from: 'a', to: 'b', kind: 'line'),
        ParallelDiagramLine(from: 'c', to: 'd', kind: 'line'),
        ParallelDiagramLine(from: 'e', to: 'f', kind: 'transversal'),
      ],
      parallelMarks: [
        ParallelDiagramMark(from: 'a', to: 'b', count: 1),
        ParallelDiagramMark(from: 'c', to: 'd', count: 1),
      ],
      angleArcs: [
        ParallelDiagramAngleArc(
          vertex: 'a',
          from: 'b',
          to: 'e',
          labelAr: 'س',
          radius: 18,
        ),
      ],
      textLabels: [ParallelDiagramTextLabel(x: 160, y: 108, textAr: 'قاطع')],
    );

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    Future<void> pumpWithTheme(ThemeData theme) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ParallelDiagramView(spec: spec, altAr: 'رسم توازي'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpWithTheme(AppTheme.light());

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/parallel_diagram.png'),
    );

    await pumpWithTheme(AppTheme.dark());

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/parallel_diagram_dark.png'),
    );
  });
}
