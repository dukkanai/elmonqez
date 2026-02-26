import 'package:sqflite/sqflite.dart';

import '../contracts/app_tables.dart';
import '../../features/foundation/domain/foundation_registry.dart';
import 'app_database.dart';

class AxisQuestionLink {
  AxisQuestionLink({
    required this.questionId,
    required this.engineId,
    required this.axisId,
  });

  final String questionId;
  final String engineId;
  final String axisId;
}

class MockQuerySupport {
  MockQuerySupport(this._db);

  final AppDatabase _db;
  static final Map<String, String> _registryEngineTitles = {
    for (final engine in getAllFoundationEngines())
      engine.engineId: engine.titleAr,
  };
  static final Map<String, String> _registryAxisTitles = {
    for (final engine in getAllFoundationEngines())
      for (final axis in getFoundationAxes(engine.engineId))
        '${engine.engineId}::${axis.axisId}': axis.titleAr,
  };

  Database get _raw => _db.raw;

  Future<List<AxisQuestionLink>> listAxisQuestionLinks() async {
    final rows = await _raw.query(
      AppTables.axisEvalQuestionLinks,
      orderBy: 'engine_id ASC, axis_id ASC',
    );
    return rows
        .map(
          (r) => AxisQuestionLink(
            questionId: r['question_id'] as String,
            engineId: r['engine_id'] as String,
            axisId: r['axis_id'] as String,
          ),
        )
        .toList(growable: false);
  }

  Future<List<AxisQuestionLink>> getLinksByQuestionId(String questionId) async {
    final rows = await _raw.query(
      AppTables.axisEvalQuestionLinks,
      where: 'question_id = ?',
      whereArgs: [questionId],
      orderBy: 'engine_id ASC, axis_id ASC',
    );
    return rows
        .map(
          (r) => AxisQuestionLink(
            questionId: r['question_id'] as String,
            engineId: r['engine_id'] as String,
            axisId: r['axis_id'] as String,
          ),
        )
        .toList(growable: false);
  }

  Future<Map<String, String>> listAxisDisplayNames() async {
    final rows = await _raw.rawQuery('''
      SELECT
        bqa.engine_id AS engine_id,
        bqa.axis_id AS axis_id,
        fe.title_ar AS engine_title_ar,
        fa.title_ar AS axis_title_ar
      FROM axis_eval_question_links bqa
      LEFT JOIN foundation_engines fe
        ON fe.engine_id = bqa.engine_id
      LEFT JOIN foundation_axes fa
        ON fa.axis_id = bqa.axis_id
       AND fa.engine_id = bqa.engine_id
      GROUP BY
        bqa.engine_id,
        bqa.axis_id,
        fe.title_ar,
        fa.title_ar
      ORDER BY bqa.engine_id ASC, bqa.axis_id ASC
    ''');
    final out = <String, String>{};
    for (final row in rows) {
      final engineId = (row['engine_id'] as String?) ?? '';
      final axisId = (row['axis_id'] as String?) ?? '';
      if (engineId.isEmpty || axisId.isEmpty) continue;
      final key = '$engineId::$axisId';
      final registryEngineTitle = (_registryEngineTitles[engineId] ?? '')
          .trim();
      final registryAxisTitle = (_registryAxisTitles[key] ?? '').trim();
      if (registryEngineTitle.isNotEmpty && registryAxisTitle.isNotEmpty) {
        out[key] = '$registryEngineTitle - $registryAxisTitle';
        continue;
      }
      final engineTitle = ((row['engine_title_ar'] as String?) ?? '').trim();
      final axisTitle = ((row['axis_title_ar'] as String?) ?? '').trim();
      if (engineTitle.isNotEmpty && axisTitle.isNotEmpty) {
        out[key] = '$engineTitle - $axisTitle';
      } else if (axisTitle.isNotEmpty) {
        out[key] = axisTitle;
      } else if (engineTitle.isNotEmpty) {
        out[key] = '$engineTitle - محور تدريبي';
      }
    }
    return out;
  }
}
