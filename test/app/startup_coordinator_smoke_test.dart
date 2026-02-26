import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/app/bootstrap/startup_coordinator.dart';
import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/foundation_dao.dart';
import 'package:flutter_app/data/local/dao/updates_dao.dart';
import 'package:flutter_app/features/backup/application/backup_service.dart';
import 'package:flutter_app/features/foundation/application/foundation_service.dart';
import 'package:flutter_app/features/updates/application/update_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late StartupCoordinator coordinator;

  setUp(() {
    db = AppDatabase(factory: databaseFactoryFfi, inMemory: true);
    coordinator = StartupCoordinator(
      db: db,
      updateService: UpdateService(UpdatesDao(db)),
      foundationService: FoundationService(FoundationDao(db)),
      backupService: BackupService(db),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('initializes update defaults and foundation seed', () async {
    await coordinator.run();

    final updates = await db.raw.query(
      'updates_meta',
      where: 'id = ?',
      whereArgs: ['singleton'],
    );
    expect(updates, isNotEmpty);

    final engines = await db.raw.query('foundation_engines');
    final axes = await db.raw.query('foundation_axes');
    final engineState = await db.raw.query('foundation_engine_state');

    expect(engines, isNotEmpty);
    expect(axes.length, greaterThanOrEqualTo(2));
    expect(engineState, isNotEmpty);
  });
}
