import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/local/dao/attempts_dao.dart';
import '../../data/local/dao/axis_eval_dao.dart';
import '../../data/local/dao/bank_attempts_dao.dart';
import '../../data/local/dao/bank_exam_dao.dart';
import '../../data/local/dao/bank_progress_dao.dart';
import '../../data/local/dao/bank_questions_dao.dart';
import '../../data/local/dao/blocks_dao.dart';
import '../../data/local/dao/foundation_dao.dart';
import '../../data/local/dao/plan_rebalance_dao.dart';
import '../../data/local/dao/plans_dao.dart';
import '../../data/local/dao/questions_dao.dart';
import '../../data/local/dao/updates_dao.dart';
import '../../data/local/mock_query_support.dart';
import '../../data/repositories/planner_repository.dart';
import '../../features/backup/application/backup_service.dart';
import '../../features/bank/application/bank_exam_service.dart';
import '../../features/bank/application/bank_progress_service.dart';
import '../../features/exam/application/qayemni_service.dart';
import '../../features/foundation/application/foundation_service.dart';
import '../../features/planner/application/planner_service.dart';
import '../../features/updates/application/update_service.dart';

class AppThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

class ProfileNameNotifier extends Notifier<String> {
  @override
  String build() => 'طالب المنقذ';

  void setName(String next) {
    state = next;
  }
}

final appThemeModeProvider = NotifierProvider<AppThemeModeNotifier, ThemeMode>(
  AppThemeModeNotifier.new,
);
final profileNameProvider = NotifierProvider<ProfileNameNotifier, String>(
  ProfileNameNotifier.new,
);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    unawaited(db.close());
  });
  return db;
});

final plansDaoProvider = Provider<PlansDao>((ref) {
  return PlansDao(ref.watch(appDatabaseProvider));
});

final blocksDaoProvider = Provider<BlocksDao>((ref) {
  return BlocksDao(ref.watch(appDatabaseProvider));
});

final attemptsDaoProvider = Provider<AttemptsDao>((ref) {
  return AttemptsDao(ref.watch(appDatabaseProvider));
});

final updatesDaoProvider = Provider<UpdatesDao>((ref) {
  return UpdatesDao(ref.watch(appDatabaseProvider));
});

final foundationDaoProvider = Provider<FoundationDao>((ref) {
  return FoundationDao(ref.watch(appDatabaseProvider));
});

final bankExamDaoProvider = Provider<BankExamDao>((ref) {
  return BankExamDao(ref.watch(appDatabaseProvider));
});

final bankQuestionsDaoProvider = Provider<BankQuestionsDao>((ref) {
  return BankQuestionsDao(ref.watch(appDatabaseProvider));
});

final bankAttemptsDaoProvider = Provider<BankAttemptsDao>((ref) {
  return BankAttemptsDao(ref.watch(appDatabaseProvider));
});

final bankProgressDaoProvider = Provider<BankProgressDao>((ref) {
  return BankProgressDao(ref.watch(appDatabaseProvider));
});

final questionsDaoProvider = Provider<QuestionsDao>((ref) {
  return QuestionsDao(ref.watch(appDatabaseProvider));
});

final axisEvalDaoProvider = Provider<AxisEvalDao>((ref) {
  return AxisEvalDao(ref.watch(appDatabaseProvider));
});

final planRebalanceDaoProvider = Provider<PlanRebalanceDao>((ref) {
  return PlanRebalanceDao(ref.watch(appDatabaseProvider));
});

final mockQuerySupportProvider = Provider<MockQuerySupport>((ref) {
  return MockQuerySupport(ref.watch(appDatabaseProvider));
});

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) {
  return PlannerRepository(
    plansDao: ref.watch(plansDaoProvider),
    blocksDao: ref.watch(blocksDaoProvider),
    attemptsDao: ref.watch(attemptsDaoProvider),
  );
});

final plannerServiceProvider = Provider<PlannerService>((ref) {
  return PlannerService(
    ref.watch(plannerRepositoryProvider),
    planRebalanceDao: ref.watch(planRebalanceDaoProvider),
    axisEvalDao: ref.watch(axisEvalDaoProvider),
  );
});

final updateServiceProvider = Provider<UpdateService>((ref) {
  return UpdateService(ref.watch(updatesDaoProvider));
});

final foundationServiceProvider = Provider<FoundationService>((ref) {
  return FoundationService(ref.watch(foundationDaoProvider));
});

final bankProgressServiceProvider = Provider<BankProgressService>((ref) {
  return BankProgressService(ref.watch(bankProgressDaoProvider));
});

final bankExamServiceProvider = Provider<BankExamService>((ref) {
  return BankExamService(
    bankExamDao: ref.watch(bankExamDaoProvider),
    bankQuestionsDao: ref.watch(bankQuestionsDaoProvider),
    bankAttemptsDao: ref.watch(bankAttemptsDaoProvider),
    bankProgressService: ref.watch(bankProgressServiceProvider),
  );
});

final qayemniServiceProvider = Provider<QayemniService>((ref) {
  return QayemniService(
    axisEvalDao: ref.watch(axisEvalDaoProvider),
    questionsDao: ref.watch(questionsDaoProvider),
    querySupport: ref.watch(mockQuerySupportProvider),
  );
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});
