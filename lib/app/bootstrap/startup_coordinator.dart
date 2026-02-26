import '../../data/local/app_database.dart';
import '../../features/backup/application/backup_service.dart';
import '../../features/foundation/application/foundation_service.dart';
import '../../features/updates/application/update_service.dart';

class StartupCoordinator {
  StartupCoordinator({
    required AppDatabase db,
    required UpdateService updateService,
    required FoundationService foundationService,
    required BackupService backupService,
  }) : _db = db,
       _updateService = updateService,
       _foundationService = foundationService,
       _backupService = backupService;

  final AppDatabase _db;
  final UpdateService _updateService;
  final FoundationService _foundationService;
  final BackupService _backupService;

  Future<void> run() async {
    await _db.open();
    await _updateService.ensureDefaults();
    await _updateService.tryApplyRemoteDataUpdate(
      force: false,
      applyPayload: (payload, strategy) {
        return _backupService.importJson(payload, strategy: strategy);
      },
      findExistingAxisLinkedQuestionIds: _backupService.findQuestionsWithAxisLinks,
    );
    await _foundationService.ensureSeedFoundation();
  }
}
