import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/app/app.dart';
import 'package:flutter_app/app/bootstrap/app_providers.dart';
import 'package:flutter_app/features/home/application/home_controller.dart';
import 'package:flutter_app/features/foundation/presentation/foundation_session_screen.dart';
import 'package:flutter_app/features/updates/domain/update_models.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<ProviderContainer> pumpHarness(
    WidgetTester tester, {
    required bool darkMode,
  }) async {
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

    final overrides = [
      homeDashboardProvider.overrideWith(() => _FakeHome(fake)),
      if (darkMode)
        appThemeModeProvider.overrideWith(_DarkThemeModeNotifier.new)
      else
        appThemeModeProvider.overrideWith(_LightThemeModeNotifier.new),
    ];
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ElmonqezApp(),
      ),
    );
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);
    return container;
  }

  testWidgets('qa acceptance: light narrow navigation is stable', (
    WidgetTester tester,
  ) async {
    await pumpHarness(tester, darkMode: false);

    await tester.tap(find.text('الخطة'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.text('قيمني'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.text('البنك'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.byIcon(Icons.auto_graph));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.byIcon(Icons.settings));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);
  });

  testWidgets('qa acceptance: dark narrow navigation is stable', (
    WidgetTester tester,
  ) async {
    await pumpHarness(tester, darkMode: true);

    await tester.tap(find.text('الخطة'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.text('قيمني'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.text('البنك'));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.byIcon(Icons.auto_graph));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);

    await tester.tap(find.byIcon(Icons.settings));
    await _pumpUi(tester);
    _expectNoAsyncUiException(tester);
  });

  testWidgets('qa acceptance: dark narrow can run one foundation answer', (
    WidgetTester tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        appThemeModeProvider.overrideWith(_DarkThemeModeNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: FoundationSessionScreen(),
          ),
        ),
      ),
    );
    await _pumpUi(tester, frames: 80);
    _expectNoAsyncUiException(tester);

    expect(find.text('جلسة تأسيس'), findsOneWidget);
    final answerButtons = find.byType(FilledButton);
    if (answerButtons.evaluate().isNotEmpty) {
      await tester.tap(answerButtons.first);
      await _pumpUi(tester, frames: 20);
      _expectNoAsyncUiException(tester);
    }
  });
}

void _expectNoAsyncUiException(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

Future<void> _pumpUi(WidgetTester tester, {int frames = 20}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class _FakeHome extends HomeDashboardController {
  _FakeHome(this.value);

  final HomeDashboardState value;

  @override
  Future<HomeDashboardState> build() async => value;
}

class _DarkThemeModeNotifier extends AppThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}

class _LightThemeModeNotifier extends AppThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.light;
}
