import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_app/app/app.dart';
import 'package:flutter_app/features/home/application/home_controller.dart';
import 'package:flutter_app/features/updates/domain/update_models.dart';

void main() {
  testWidgets('foundation tab golden', (WidgetTester tester) async {
    final fake = HomeDashboardState(
      generatedAt: DateTime(2026, 2, 22, 8, 30),
      activePlan: null,
      planProgress: null,
      weeklyInsights: null,
      weeklyGoal: null,
      todayBlocksCount: 0,
      foundationEngineId: 'eng:foundation:quant:maaser_core',
      foundationEngineTitle: 'عمليات أولية 1',
      foundationState: null,
      updatesMeta: UpdatesMetaLite(
        enabled: true,
        url: '/updates/update.json',
        lastCheckedAt: null,
        currentVersion: null,
        failCount: 0,
        backoffUntil: null,
      ),
      updateDecision: UpdateCheckDecision(allowed: true, reason: 'ok'),
    );

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [homeDashboardProvider.overrideWith(() => _FakeHome(fake))],
        child: const ElmonqezApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.auto_graph));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/foundation_tab.png'),
    );
  });
}

class _FakeHome extends HomeDashboardController {
  _FakeHome(this.value);

  final HomeDashboardState value;

  @override
  Future<HomeDashboardState> build() async => value;
}
