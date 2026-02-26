import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/logging/app_logger.dart';
import '../../data/local/app_database.dart';
import '../../data/local/dao/foundation_dao.dart';
import '../../data/local/dao/updates_dao.dart';
import '../../features/backup/application/backup_service.dart';
import '../../features/foundation/application/foundation_service.dart';
import '../../features/updates/application/update_service.dart';
import '../app.dart';
import 'app_providers.dart';
import 'startup_coordinator.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();

  try {
    final coordinator = StartupCoordinator(
      db: db,
      updateService: UpdateService(UpdatesDao(db)),
      foundationService: FoundationService(FoundationDao(db)),
      backupService: BackupService(db),
    );
    await coordinator.run();
  } catch (e, st) {
    AppLogger.error('StartupCoordinator failed', e, st);
  }

  FlutterError.onError = (details) {
    AppLogger.error('FlutterError', details.exception, details.stack);
  };

  runZonedGuarded(
    () {
      runApp(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const ElmonqezApp(),
        ),
      );
    },
    (error, stackTrace) {
      AppLogger.error('Uncaught zone error', error, stackTrace);
    },
  );
}
