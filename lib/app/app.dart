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

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          setState(() {
            _index = value;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'الرئيسية',
          ),
          NavigationDestination(icon: Icon(Icons.event_note), label: 'الخطة'),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            label: 'قيمني',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance),
            label: 'البنك',
          ),
          NavigationDestination(icon: Icon(Icons.auto_graph), label: 'التأسيس'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
