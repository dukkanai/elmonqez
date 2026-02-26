/// Early contract constants that map to source Foundation schema names.
/// These names are kept stable to simplify parity tracking during migration.
class AppTables {
  static const String questions = 'questions';
  static const String attempts = 'attempts';
  static const String skills = 'skills';
  static const String updatesMeta = 'updates_meta';
  static const String updateAudit = 'update_audit';
  static const String plans = 'plans';
  static const String blocks = 'blocks';

  static const String mockSessions = 'mock_sessions';
  static const String mockSections = 'mock_sections';
  static const String appEvents = 'app_events';
  static const String questionShapeBookmarks = 'question_shape_bookmarks';
  static const String planRebalanceEvents = 'plan_rebalance_events';

  static const String placementSessions = 'placement_sessions';
  static const String placementAttempts = 'placement_attempts';
  static const String placementAxisScores = 'placement_axis_scores';
  static const String placementReports = 'placement_reports';
  static const String axisEvalSessions = 'axis_eval_sessions';
  static const String axisEvalAttempts = 'axis_eval_attempts';
  static const String axisEvalAxisState = 'axis_eval_axis_state';
  static const String axisEvalReports = 'axis_eval_reports';
  static const String axisEvalRecommendations = 'axis_eval_recommendations';
  static const String axisEvalQuestionLinks = 'axis_eval_question_links';

  static const String bankQuestions = 'bank_questions';
  static const String bankSessions = 'bank_sessions';
  static const String bankAttempts = 'bank_attempts';
  static const String bankSkillState = 'bank_skill_state';
  static const String bankStudentState = 'bank_student_state';

  static const String foundationSessions = 'foundation_sessions';
  static const String foundationSessionItems = 'foundation_session_items';
  static const String foundationAttempts = 'foundation_attempts';
  static const String foundationEngines = 'foundation_engines';
  static const String foundationAxes = 'foundation_axes';
  static const String foundationAxisState = 'foundation_axis_state';
  static const String foundationEngineState = 'foundation_engine_state';
  static const String foundationDailyRollup = 'foundation_daily_rollup';
  static const String foundationMisconceptions = 'foundation_misconceptions';
}
