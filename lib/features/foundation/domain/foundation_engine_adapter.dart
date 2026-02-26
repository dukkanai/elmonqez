class FoundationGenerationContext {
  FoundationGenerationContext({
    required this.engineId,
    required this.axisId,
    required this.seed,
    required this.stepIndex,
  });

  final String engineId;
  final String axisId;
  final int seed;
  final int stepIndex;
}

class FoundationGeneratedItem {
  FoundationGeneratedItem({
    required this.itemId,
    required this.engineId,
    required this.axisId,
    required this.templateId,
    required this.promptAr,
    required this.choicesAr,
    required this.correctIndex,
    required this.explanationAr,
    required this.difficulty,
    this.params,
    this.distractorTags,
    this.figureSvg,
    this.figureAltAr,
    this.figureMeta,
  });

  final String itemId;
  final String engineId;
  final String axisId;
  final String templateId;
  final String promptAr;
  final List<String> choicesAr;
  final int correctIndex;
  final String explanationAr;
  final int difficulty;
  final Map<String, Object?>? params;
  final List<String>? distractorTags;
  final String? figureSvg;
  final String? figureAltAr;
  final Map<String, Object?>? figureMeta;

  Map<String, Object?> toMap() {
    return {
      'item_id': itemId,
      'engine_id': engineId,
      'axis_id': axisId,
      'template_id': templateId,
      'prompt_ar': promptAr,
      'choices_ar': choicesAr,
      'correct_index': correctIndex,
      'explanation_ar': explanationAr,
      'difficulty': difficulty,
      'params': params,
      'distractor_tags': distractorTags,
      'figure_svg': figureSvg,
      'figure_alt_ar': figureAltAr,
      'figure_meta': figureMeta,
    };
  }

  static FoundationGeneratedItem fromMap(Map<String, Object?> map) {
    final rawChoices = map['choices_ar'];
    final choices = rawChoices is List
        ? rawChoices.map((e) => '$e').toList(growable: false)
        : const <String>[];
    final rawParams = map['params'];
    final params = rawParams is Map
        ? Map<String, Object?>.from(rawParams.cast<Object?, Object?>())
        : null;
    final rawTags = map['distractor_tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => '$e').toList(growable: false)
        : null;
    final rawFigureMeta = map['figure_meta'];
    final figureMeta = rawFigureMeta is Map
        ? Map<String, Object?>.from(rawFigureMeta.cast<Object?, Object?>())
        : null;
    return FoundationGeneratedItem(
      itemId: map['item_id'] as String,
      engineId: map['engine_id'] as String,
      axisId: map['axis_id'] as String,
      templateId: map['template_id'] as String,
      promptAr: map['prompt_ar'] as String,
      choicesAr: choices,
      correctIndex: map['correct_index'] as int,
      explanationAr: map['explanation_ar'] as String,
      difficulty: map['difficulty'] as int,
      params: params,
      distractorTags: tags,
      figureSvg: map['figure_svg'] as String?,
      figureAltAr: map['figure_alt_ar'] as String?,
      figureMeta: figureMeta,
    );
  }

  List<String> contractViolations() {
    final errors = <String>[];
    if (itemId.trim().isEmpty) errors.add('item_id_empty');
    if (engineId.trim().isEmpty) errors.add('engine_id_empty');
    if (axisId.trim().isEmpty) errors.add('axis_id_empty');
    if (templateId.trim().isEmpty) errors.add('template_id_empty');
    if (promptAr.trim().isEmpty) errors.add('prompt_ar_empty');
    if (choicesAr.length != 4) {
      errors.add('choices_count_not_4');
    } else if (choicesAr.toSet().length != 4) {
      errors.add('choices_not_unique');
    }
    if (correctIndex < 0 || correctIndex >= 4) errors.add('correct_index_oob');
    if (explanationAr.trim().isEmpty) errors.add('explanation_ar_empty');
    if (difficulty < 1 || difficulty > 10) {
      errors.add('difficulty_out_of_range');
    }
    if (distractorTags != null) {
      if (distractorTags!.length != 4) {
        errors.add('distractor_tags_count_not_4');
      }
      final okCount = distractorTags!.where((e) => e == 'OK').length;
      if (okCount > 0 && okCount != 1) {
        errors.add('distractor_tags_ok_count_invalid');
      }
      if (okCount == 1 &&
          (correctIndex < 0 ||
              correctIndex >= distractorTags!.length ||
              distractorTags![correctIndex] != 'OK')) {
        errors.add('distractor_tags_ok_position_mismatch');
      }
    }
    return errors;
  }
}

abstract class FoundationEngineAdapter {
  FoundationGeneratedItem generateItem(FoundationGenerationContext context);
}
