import '../../features/planner/domain/planner_models.dart';
import '../local/dao/attempts_dao.dart';
import '../local/dao/blocks_dao.dart';
import '../local/dao/plans_dao.dart';

class PlannerRepository {
  PlannerRepository({
    required PlansDao plansDao,
    required BlocksDao blocksDao,
    required AttemptsDao attemptsDao,
  }) : _plansDao = plansDao,
       _blocksDao = blocksDao,
       _attemptsDao = attemptsDao;

  final PlansDao _plansDao;
  final BlocksDao _blocksDao;
  final AttemptsDao _attemptsDao;

  Future<PlanLite?> getActivePlan() async {
    final row = await _plansDao.getActivePlan();
    if (row == null) return null;
    return _mapPlan(row);
  }

  Future<PlanLite?> getPlanById(String planId) async {
    final row = await _plansDao.getById(planId);
    if (row == null) return null;
    return _mapPlan(row);
  }

  Future<void> deactivateActivePlans() async {
    final rows = await _plansDao.listActivePlans();
    for (final row in rows) {
      final planId = row['plan_id'] as String?;
      if (planId == null || planId.isEmpty) continue;
      await _plansDao.updateById(planId, {'state': 'archived'});
    }
  }

  Future<void> upsertPlan(Map<String, Object?> row) {
    return _plansDao.upsert(row);
  }

  Future<void> setPlanState(String planId, String state) {
    return _plansDao.updateById(planId, {'state': state});
  }

  Future<void> replaceBlocksForPlan(
    String planId,
    List<Map<String, Object?>> blocks,
  ) async {
    await _blocksDao.deleteByPlanId(planId);
    await _blocksDao.upsertMany(blocks);
  }

  Future<List<BlockLite>> getBlocksForRange({
    required String planId,
    required String startDate,
    required String endDate,
  }) async {
    final rows = await _blocksDao.listByPlanDateRange(
      planId: planId,
      startDate: startDate,
      endDate: endDate,
    );

    return rows.map(_mapBlock).toList(growable: false);
  }

  Future<List<BlockLite>> getBlocksByPlanId(String planId) async {
    final rows = await _blocksDao.listByPlanId(planId);
    return rows.map(_mapBlock).toList(growable: false);
  }

  Future<void> markBlockDone(String blockId) async {
    await _blocksDao.updateStatus(blockId, 'done');
  }

  Future<BlockLite?> getBlockById(String blockId) async {
    final row = await _blocksDao.getById(blockId);
    if (row == null) return null;
    return _mapBlock(row);
  }

  Future<void> patchBlock(String blockId, Map<String, Object?> patch) async {
    await _blocksDao.updateById(blockId, patch);
  }

  Future<List<Map<String, Object?>>> listAttemptsByPlan(String planId) {
    return _attemptsDao.listByPlanId(planId);
  }

  Future<List<Map<String, Object?>>> listAttemptsByPlanLocalRange({
    required String planId,
    required String startDate,
    required String endDate,
  }) {
    return _attemptsDao.listByPlanAndLocalRange(
      planId: planId,
      startYmd: startDate,
      endYmd: endDate,
    );
  }

  static BlockLite _mapBlock(Map<String, Object?> row) {
    return BlockLite(
      blockId: row['block_id'] as String,
      planId: row['plan_id'] as String,
      date: row['date'] as String,
      type: row['type'] as String,
      taskKind: (row['task_kind'] as String?) ?? '',
      status: row['status'] as String,
      targetQuestions:
          (row['target_questions'] as int?) ??
          (row['duration_min'] as int? ?? 0),
      completedQuestions: (row['completed_questions'] as int?) ?? 0,
      engineId: row['engine_id'] as String?,
      currentQuestionId: row['current_question_id'] as String?,
      engineSessionId: row['engine_session_id'] as String?,
      engineSeed: row['engine_seed'] as int?,
      engineStepIndex: row['engine_step_index'] as int?,
    );
  }

  static PlanLite _mapPlan(Map<String, Object?> row) {
    return PlanLite(
      planId: row['plan_id'] as String,
      title: (row['title'] as String?) ?? 'بدون عنوان',
      state: row['state'] as String,
      planMode: (row['plan_mode'] as String?) ?? 'axis_learning',
      planConfigJson: (row['plan_config_json'] as String?) ?? '{}',
      startDate: row['start_date'] as String,
      endDate: row['end_date'] as String?,
    );
  }
}
