import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bootstrap/app_providers.dart';
import '../core/config/app_constants.dart';
import '../features/bank/presentation/bank_tab_screen.dart';
import '../features/exam/presentation/qayemni_tab_screen.dart';
import '../features/foundation/presentation/foundation_tab_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/planner/presentation/planner_tab_screen.dart';
import '../features/settings/presentation/settings_tab_screen.dart';
import 'theme/app_theme.dart';

class ElmonqezApp extends ConsumerWidget {
  const ElmonqezApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appNameAr,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: _MainShell(),
      ),
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell();

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeScreen(
        onOpenPlannerTab: () {
          setState(() {
            _index = 1;
          });
        },
      ),
      const PlannerTabScreen(),
      const QayemniTabScreen(),
      const BankTabScreen(),
      const FoundationTabScreen(),
      const SettingsTabScreen(),
    ];

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final destinations = const <NavigationDestination>[
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
      NavigationDestination(icon: Icon(Icons.event_note), label: 'الخطة'),
      NavigationDestination(icon: Icon(Icons.quiz_outlined), label: 'قيمني'),
      NavigationDestination(icon: Icon(Icons.account_balance), label: 'البنك'),
      NavigationDestination(icon: Icon(Icons.auto_graph), label: 'التأسيس'),
      NavigationDestination(icon: Icon(Icons.settings), label: 'الإعدادات'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 900;
        final compactNav =
            constraints.maxWidth < 390 || textScale > 1.15;

        if (useRail) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (value) {
                    setState(() {
                      _index = value;
                    });
                  },
                  labelType: NavigationRailLabelType.all,
                  minWidth: 88,
                  minExtendedWidth: 160,
                  destinations: const <NavigationRailDestination>[
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      label: Text('الرئيسية'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.event_note),
                      label: Text('الخطة'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.quiz_outlined),
                      label: Text('قيمني'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.account_balance),
                      label: Text('البنك'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.auto_graph),
                      label: Text('التأسيس'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings),
                      label: Text('الإعدادات'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(index: _index, children: screens),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(index: _index, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            labelBehavior: compactNav
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) {
              setState(() {
                _index = value;
              });
            },
            destinations: destinations,
          ),
        );
      },
    );
  }
}
