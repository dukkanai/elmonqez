import 'package:sqflite/sqflite.dart';

class MigrationV7 {
  static const int version = 7;

  static const List<String> _validEngineIds = <String>[
    'eng:foundation:quant:maaser_core',
    'eng:foundation:quant:counting_time_applied',
    'foundation_probability_stats_count',
    'eng:foundation:quant:maaser_strategy_playbook',
    'maaserCyclesPatterns',
    'maaserQuickOpsPlaybook',
    'maaserEquationsAlgebra',
    'maaserDecimalsOps',
    'maaserFractionsPlaybook',
    'maaserRootsRadicals',
    'maaserExponents',
    'maaserSpeedMotion',
    'maaserRatiosPercents',
    'maaserPercentCommerce',
    'maaserProportionsRatios',
    'maaserGeometryDiagrams',
    'maaserArithmeticMean',
    'maaserTrianglesGeometry',
    'maaserRectangle',
    'maaserSquareRhombus',
    'maaserCircleGeometry',
    'maaserParallelTransversal',
    'three_dim_solids_v1',
  ];

  static Future<void> apply(Database db) async {
    final placeholders = List.filled(_validEngineIds.length, '?').join(',');
    final whereInvalidEngine =
        'engine_id IS NOT NULL AND engine_id NOT IN ($placeholders)';

    await db.transaction((txn) async {
      // Foundation session-linked tables first to avoid dangling references.
      await txn.rawDelete('''
        DELETE FROM foundation_session_items
        WHERE session_id IN (
          SELECT session_id FROM foundation_sessions
          WHERE $whereInvalidEngine
        )
        ''', _validEngineIds);
      await txn.rawDelete(
        '''
        DELETE FROM foundation_attempts
        WHERE $whereInvalidEngine
           OR session_id IN (
             SELECT session_id FROM foundation_sessions
             WHERE $whereInvalidEngine
           )
        ''',
        <Object?>[..._validEngineIds, ..._validEngineIds],
      );
      await txn.rawDelete(
        'DELETE FROM foundation_sessions WHERE $whereInvalidEngine',
        _validEngineIds,
      );

      // Core foundation snapshots/state/history.
      await txn.rawDelete(
        'DELETE FROM foundation_axis_state WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM foundation_axes WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM foundation_engine_state WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM foundation_daily_rollup WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM foundation_misconceptions WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM foundation_engines WHERE $whereInvalidEngine',
        _validEngineIds,
      );

      // Bank mappings/states linked to foundation engines.
      await txn.rawDelete(
        'DELETE FROM bank_question_axis WHERE $whereInvalidEngine',
        _validEngineIds,
      );
      await txn.rawDelete(
        'DELETE FROM bank_axis_state WHERE $whereInvalidEngine',
        _validEngineIds,
      );

      // Keep plan blocks but detach invalid legacy engine bindings.
      await txn.rawUpdate('''
        UPDATE blocks
        SET
          engine_id = NULL,
          engine_policy = NULL,
          engine_session_id = NULL,
          engine_seed = NULL,
          engine_step_index = NULL
        WHERE $whereInvalidEngine
        ''', _validEngineIds);
    });
  }
}
