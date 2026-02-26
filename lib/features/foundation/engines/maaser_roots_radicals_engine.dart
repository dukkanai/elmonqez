import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_roots_radicals_replay.dart';

class MaaserRootsRadicalsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserRootsRadicals';
  static const List<String> _digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'decisionGateway' => _decisionGateway(context),
      'rootMeaningIndex' => _rootMeaningIndex(context),
      'famousRoots' => _famousRoots(context),
      'approximationRange' => _approximationRange(context),
      'simplifyRoots' => _simplifyRoots(context),
      'addSubtractRoots' => _addSubtractRoots(context),
      'multiplyDivideRoots' => _multiplyDivideRoots(context),
      'rationalizeConjugate' => _rationalizeConjugate(context),
      'decimalRoots' => _decimalRoots(context),
      'radicalEquationsNthRoot' => _radicalEquationsNthRoot(context),
      _ => _decisionGateway(context),
    };
  }

  FoundationGeneratedItem _decisionGateway(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'dg_square_compare',
      'dg_bounds_sum',
      'dg_simplify_first',
    ]);
    final rng = _seededRng(context, [template, 'rng']);

    if (template == 'dg_square_compare') {
      final valuesN = <int>[45, 50, 63];
      final valuesK = <int>[7, 8];
      final n = valuesN[_rngIntRange(rng, 0, 2)];
      final k = valuesK[_rngIntRange(rng, 0, 1)];
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('قرار', 'مقارنة_بتربيع', 'اختيار_طريقة', 2),
          'n': n,
          'k': k,
        },
        promptAr:
            'ما أسرع طريقة للحكم هل ${_sqrtText(n)} أكبر من ${_formatInt(k)} ؟',
        explanationAr:
            'الأسرع هو تربيع ${_formatInt(k)} ومقارنته مع ${_formatInt(n)} بدل تقريب الجذر كاملا',
        choices: const [
          _Choice(
            label: 'قارن مربع العدد الصحيح مع العدد داخل الجذر',
            tag: 'OK',
          ),
          _Choice(
            label: 'حوّل الجذر إلى عدد عشري طويل أولا',
            tag: 'خ_قرار_استراتيجية_خطأ',
          ),
          _Choice(label: 'اضرب الحدين في بعض مباشرة', tag: 'خ_تربيع_طرف_واحد'),
          _Choice(label: 'انطق المقام ثم قارن', tag: 'خ_انطاق_مقام_ناقص'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'dg_bounds_sum') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('قرار', 'حدود_جمع_جذور', 'رينج', 3),
          'a': 18,
          'b': 32,
          'c': 9,
        },
        promptAr:
            'أي استراتيجية أسرع لمقارنة ${_sqrtText(18)} + ${_sqrtText(32)} مع ${_formatInt(9)} ؟',
        explanationAr:
            'الأسرع تبسيط الجذرين إلى مضاعفات الجذرين المشهورين ثم المقارنة',
        choices: const [
          _Choice(label: 'بس ط كل جذر أولا ثم قارن', tag: 'OK'),
          _Choice(
            label: 'انطق تعبير الطرف الأيسر',
            tag: 'خ_قرار_استراتيجية_خطأ',
          ),
          _Choice(
            label: 'اجمع الأعداد تحت الجذر مباشرة',
            tag: 'خ_دمج_جذور_بدون_ضرب',
          ),
          _Choice(label: 'حوّل كل جذر إلى كسر', tag: 'خ_مقارنة_كسرية_خطأ'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('قرار', 'تبسيط_قبل_انطاق', 'خطوة_أولى', 2),
        'n': 12,
      },
      promptAr:
          'للتعامل مع ${_formatFrac(1, 1)}⁄(${_sqrtText(12)}) ما الخطوة الأولى الأسرع؟',
      explanationAr: 'تبسيط الجذر إلى شكل أبسط قبل أي انطاق يقلل عدد الخطوات',
      choices: const [
        _Choice(label: 'بس ط الجذر أولا', tag: 'OK'),
        _Choice(
          label: 'انطق المقام مباشرة دون تبسيط',
          tag: 'خ_قرار_استراتيجية_خطأ',
        ),
        _Choice(label: 'وز ع الجذر على جمع افتراضي', tag: 'خ_توزيع_على_جمع'),
        _Choice(
          label: 'اقسم البسط على الجذر ذهنيا',
          tag: 'خ_اختصار_قبل_التبسيط',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _rootMeaningIndex(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'ri_index_hidden',
      'ri_square_vs_cube',
      'ri_nth_meaning',
    ]);

    if (template == 'ri_index_hidden') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('قرار', 'الدليل_الضمني', 'نسيان_الدليل', 1),
          'n': 36,
        },
        promptAr: 'ما قيمة ${_sqrtText(36)} ؟',
        explanationAr: 'الجذر دون دليل يعني جذرا تربيعيا أي دليل اثنان',
        choices: [
          _Choice(label: _formatInt(6), tag: 'OK'),
          _Choice(label: _formatInt(3), tag: 'خ_نسيان_الدليل'),
          _Choice(label: _formatInt(12), tag: 'خ_جذر_مشهور_خطأ'),
          _Choice(label: _formatInt(18), tag: 'خ_خلط_تربيعي_تكعيبي'),
        ],
        difficulty: 3,
      );
    }

    if (template == 'ri_square_vs_cube') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('قرار', 'تمييز_تربيعي_تكعيبي', 'خلط_نوع', 2),
          'n': 64,
        },
        promptAr: 'أي عبارة صحيحة؟',
        explanationAr:
            'جذر أربعة وستين التكعيبي يساوي أربعة بينما الجذر التربيعي يساوي ثمانية',
        choices: [
          _Choice(label: '${_cbrtText(64)} = ${_formatInt(4)}', tag: 'OK'),
          _Choice(
            label: '${_sqrtText(64)} = ${_formatInt(4)}',
            tag: 'خ_خلط_تربيعي_تكعيبي',
          ),
          _Choice(
            label: '${_cbrtText(64)} = ${_formatInt(8)}',
            tag: 'خ_جذر_مشهور_خطأ',
          ),
          _Choice(
            label: '${_nthRootText(4, 64)} = ${_formatInt(8)}',
            tag: 'خ_نسيان_الدليل',
          ),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('معادلات', 'تحويل_نوني', 'تحويل_خطأ', 2),
        'n': 16,
        'idx': 4,
      },
      promptAr: 'أي تحويل صحيح للعبارة ${_nthRootText(4, 16)} ؟',
      explanationAr: 'الجذر النوني يساوي القوة أس كسر بسطه واحد ومقامه الدليل',
      choices: [
        _Choice(
          label: '${_formatInt(16)} أس (${_formatFrac(1, 4)})',
          tag: 'OK',
        ),
        _Choice(
          label: '${_formatInt(16)} أس (${_formatFrac(4, 1)})',
          tag: 'خ_تحويل_نوني_خطأ',
        ),
        _Choice(
          label: '${_formatInt(4)} أس (${_formatFrac(1, 16)})',
          tag: 'خ_نسيان_الدليل',
        ),
        _Choice(
          label: '${_formatInt(16)} أس (${_formatFrac(1, 2)})',
          tag: 'خ_خلط_تربيعي_تكعيبي',
        ),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _famousRoots(FoundationGenerationContext context) {
    final template = _chooseTemplateId(context, const [
      'fr_square_table',
      'fr_cube_table',
      'fr_last_digit_cube',
    ]);
    final rng = _seededRng(context, [template, 'rng']);

    if (template == 'fr_square_table') {
      final nValues = <int>[49, 81, 121];
      final n = nValues[_rngIntRange(rng, 0, 2)];
      final c = switch (n) {
        49 => 7,
        81 => 9,
        _ => 11,
      };
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {..._baseParams('حفظ', 'جذر_تربيعي_مشهور', 'حفظ', 1), 'n': n},
        promptAr: 'ما قيمة ${_sqrtText(n)} ؟',
        explanationAr: 'هذا من الجذور المشهورة التي يجب حفظها',
        choices: [
          _Choice(label: _formatInt(c), tag: 'OK'),
          _Choice(label: _formatInt(c + 1), tag: 'خ_جذر_مشهور_خطأ'),
          _Choice(label: _formatInt(c - 1), tag: 'خ_قرب_مربع_كامل_خطأ'),
          _Choice(label: _formatInt(c + 2), tag: 'خ_تقريب_بعيد'),
        ],
        difficulty: 3,
      );
    }

    if (template == 'fr_cube_table') {
      final nValues = <int>[27, 64, 216];
      final n = nValues[_rngIntRange(rng, 0, 2)];
      final c = switch (n) {
        27 => 3,
        64 => 4,
        _ => 6,
      };
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('حفظ', 'جذر_تكعيبي_مشهور', 'خلط_جذر', 1),
          'n': n,
        },
        promptAr: 'ما قيمة ${_cbrtText(n)} ؟',
        explanationAr: 'راجع مكعبات الأعداد الصحيحة الصغيرة',
        choices: [
          _Choice(label: _formatInt(c), tag: 'OK'),
          _Choice(label: _formatInt(c + 1), tag: 'خ_جذر_مشهور_خطأ'),
          _Choice(label: _formatInt(c - 1), tag: 'خ_خلط_تربيعي_تكعيبي'),
          _Choice(label: _formatInt(c * 2), tag: 'خ_تقريب_بعيد'),
        ],
        difficulty: 3,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {..._baseParams('حفظ', 'فلتر_آحاد_تكعيب', 'آحاد', 2), 'n': 512},
      promptAr: 'بالاعتماد على آحاد العدد، أي خيار أنسب لـ ${_cbrtText(512)} ؟',
      explanationAr:
          'العدد الذي مكعبه ينتهي باثنين هو اثنان أو ثمانية، ثم نتحقق من القيمة الكاملة',
      choices: [
        _Choice(label: _formatInt(8), tag: 'OK'),
        _Choice(label: _formatInt(2), tag: 'خ_جذر_مشهور_خطأ'),
        _Choice(label: _formatInt(5), tag: 'خ_خلط_تربيعي_تكعيبي'),
        _Choice(label: _formatInt(6), tag: 'خ_تقريب_بعيد'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _approximationRange(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'ar_between',
      'ar_nearest_square',
      'ar_compare',
    ]);
    final rng = _seededRng(context, [template, 'rng']);

    if (template == 'ar_between') {
      final values = <int>[20, 28, 35];
      final n = values[_rngIntRange(rng, 0, 2)];
      final range = switch (n) {
        20 => 'بين ${_formatInt(4)} و${_formatInt(5)}',
        28 => 'بين ${_formatInt(5)} و${_formatInt(6)}',
        _ => 'بين ${_formatInt(5)} و${_formatInt(6)}',
      };
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('تقريب', 'تحديد_رينج', 'رينج_معكوس', 2),
          'n': n,
        },
        promptAr: '${_sqrtText(n)} يقع',
        explanationAr: 'نبحث عن مربعين كاملين متتالين يحيطان بالعدد',
        choices: [
          _Choice(label: range, tag: 'OK'),
          _Choice(
            label: 'بين ${_formatInt(3)} و${_formatInt(4)}',
            tag: 'خ_تقريب_بعيد',
          ),
          _Choice(
            label: 'بين ${_formatInt(6)} و${_formatInt(7)}',
            tag: 'خ_قرب_مربع_كامل_خطأ',
          ),
          _Choice(
            label: 'بين ${_formatInt(5)} و${_formatInt(4)}',
            tag: 'خ_رينج_مقلوب',
          ),
        ],
        difficulty: 4,
      );
    }

    if (template == 'ar_nearest_square') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('تقريب', 'أقرب_مربع_كامل', 'اختيار_بعيد', 2),
          'n': 33,
        },
        promptAr: 'أي مربع كامل أقرب إلى ${_formatInt(33)} ؟',
        explanationAr: 'ثلاثة وثلاثون أقرب إلى ستة وثلاثين من خمسة وعشرين',
        choices: [
          _Choice(label: _formatInt(36), tag: 'OK'),
          _Choice(label: _formatInt(25), tag: 'خ_قرب_مربع_كامل_خطأ'),
          _Choice(label: _formatInt(49), tag: 'خ_تقريب_بعيد'),
          _Choice(label: _formatInt(16), tag: 'خ_رينج_مقلوب'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('تقريب', 'مقارنة_بالتربيع', 'قلب_مقارنة', 3),
        'a': 11,
        'b': 4,
      },
      promptAr: 'اختر العبارة الصحيحة: ${_sqrtText(11)} و ${_formatFrac(7, 2)}',
      explanationAr: 'بالتربيع: أحد عشر أصغر من اثني عشر وربع، إذن الجذر أصغر',
      choices: const [
        _Choice(label: 'الجذر أصغر', tag: 'OK'),
        _Choice(label: 'الجذر أكبر', tag: 'خ_مقارنة_كسرية_خطأ'),
        _Choice(label: 'متساويان', tag: 'خ_تقريب_بعيد'),
        _Choice(label: 'لا يمكن الحسم', tag: 'خ_قرار_استراتيجية_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _simplifyRoots(FoundationGenerationContext context) {
    final template = _chooseTemplateId(context, const [
      'sr_factor_square',
      'sr_radical_fraction',
      'sr_no_distribution',
    ]);
    final rng = _seededRng(context, [template, 'rng']);

    if (template == 'sr_factor_square') {
      final nValues = <int>[72, 98, 50];
      final n = nValues[_rngIntRange(rng, 0, 2)];
      final pair = switch (n) {
        72 => (6, 2),
        98 => (7, 2),
        _ => (5, 2),
      };
      final c = pair.$1;
      final r = pair.$2;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('تبسيط', 'تحليل_مربع_كامل', 'تحليل_خطأ', 2),
          'n': n,
        },
        promptAr: 'بس ط ${_sqrtText(n)}',
        explanationAr: 'نحلل إلى مربع كامل مضروب في باقي ثم نسحب الجذر',
        choices: [
          _Choice(label: _coeffRoot(c, r), tag: 'OK'),
          _Choice(
            label: '${_sqrtText(c)}${_sqrtText(r)}',
            tag: 'خ_تحليل_غير_مربع_كامل',
          ),
          _Choice(label: _coeffRoot(c + 1, r), tag: 'خ_اختصار_جذر_خطأ'),
          _Choice(label: _coeffRoot(c, r + 1), tag: 'خ_اختصار_قبل_التبسيط'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'sr_radical_fraction') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('تبسيط', 'كسر_جذري', 'اختصار_خاطئ', 3),
          'n': 48,
          'd': 3,
        },
        promptAr:
            'بس ط ${_formatFrac(1, 1)}⁄${_formatInt(3)} × ${_sqrtText(48)}',
        explanationAr: 'نبسط الجذر أولا ثم نختصر المعامل',
        choices: [
          _Choice(label: _coeffRoot(2, 3), tag: 'OK'),
          _Choice(label: _coeffRoot(4, 3), tag: 'خ_اختصار_قبل_التبسيط'),
          _Choice(label: _coeffRoot(1, 3), tag: 'خ_اختصار_جذر_خطأ'),
          _Choice(label: _coeffRoot(3, 3), tag: 'خ_تحليل_غير_مربع_كامل'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('تبسيط', 'منع_توزيع', 'توزيع', 2),
        'a': 9,
        'b': 16,
      },
      promptAr: 'أي عبارة صحيحة؟',
      explanationAr:
          'لا يصح توزيع الجذر على الجمع: جذر المجموع ليس مجموع الجذرين غالبا',
      choices: [
        _Choice(label: '${_sqrtText(25)} = ${_formatInt(5)}', tag: 'OK'),
        _Choice(
          label: '${_sqrtText(9)} + ${_sqrtText(16)} = ${_sqrtText(25)}',
          tag: 'خ_توزيع_على_جمع',
        ),
        _Choice(
          label: '${_sqrtText(9 + 16)} = ${_sqrtText(9)} + ${_sqrtText(16)}',
          tag: 'خ_تحليل_غير_مربع_كامل',
        ),
        _Choice(
          label: '${_sqrtText(16)} = ${_formatInt(5)}',
          tag: 'خ_جذر_مشهور_خطأ',
        ),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _addSubtractRoots(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'as_like',
      'as_unlike',
      'as_simplify_then_add',
    ]);

    if (template == 'as_like') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('جمع_طرح', 'جمع_متشابه', 'جمع_غير_متشابه', 2),
          'a': 2,
          'b': 3,
          'r': 5,
        },
        promptAr: 'احسب ${_coeffRoot(2, 5)} + ${_coeffRoot(3, 5)}',
        explanationAr: 'الجذور متشابهة فنجم ع المعاملات فقط',
        choices: [
          _Choice(label: _coeffRoot(5, 5), tag: 'OK'),
          _Choice(label: _coeffRoot(6, 5), tag: 'خ_تربيع_معامل_خطأ'),
          _Choice(label: _sqrtText(25), tag: 'خ_جمع_غير_متشابه'),
          _Choice(label: _coeffRoot(1, 5), tag: 'خ_تقريب_بعيد'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'as_unlike') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('جمع_طرح', 'تمييز_غير_متشابه', 'دمج_خطأ', 2),
          'a': 2,
          'b': 3,
        },
        promptAr: 'ما ناتج ${_sqrtText(2)} + ${_sqrtText(3)} ؟',
        explanationAr: 'لا يمكن جمع جذرين مختلفين مباشرة',
        choices: [
          _Choice(label: '${_sqrtText(2)} + ${_sqrtText(3)}', tag: 'OK'),
          _Choice(label: _sqrtText(5), tag: 'خ_جمع_غير_متشابه'),
          _Choice(label: _coeffRoot(2, 6), tag: 'خ_دمج_جذور_بدون_ضرب'),
          _Choice(label: _formatInt(2), tag: 'خ_تقريب_بعيد'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('جمع_طرح', 'تبسيط_ثم_جمع', 'قبل_تبسيط', 3),
        'a': 8,
        'b': 18,
      },
      promptAr: 'احسب ${_sqrtText(8)} + ${_sqrtText(18)}',
      explanationAr: 'نبسط إلى جذور متشابهة ثم نجمع المعاملات',
      choices: [
        _Choice(label: _coeffRoot(5, 2), tag: 'OK'),
        _Choice(label: _sqrtText(26), tag: 'خ_جمع_غير_متشابه'),
        _Choice(label: _coeffRoot(3, 2), tag: 'خ_اختصار_قبل_التبسيط'),
        _Choice(label: _coeffRoot(6, 2), tag: 'خ_اختصار_جذر_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _multiplyDivideRoots(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'md_multiply',
      'md_divide',
      'md_coeff_square',
    ]);

    if (template == 'md_multiply') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('ضرب_قسمة', 'ضرب_جذرين', 'دمج_بلا_ضرب', 2),
          'a': 3,
          'b': 12,
        },
        promptAr: 'احسب ${_sqrtText(3)} × ${_sqrtText(12)}',
        explanationAr: 'في الضرب يمكن دمج الجذرين في جذر واحد ثم التبسيط',
        choices: [
          _Choice(label: _formatInt(6), tag: 'OK'),
          _Choice(label: _sqrtText(15), tag: 'خ_دمج_جذور_بدون_ضرب'),
          _Choice(label: _sqrtText(36), tag: 'خ_اختصار_جذر_خطأ'),
          _Choice(label: _formatInt(12), tag: 'خ_تربيع_معامل_خطأ'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'md_divide') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('ضرب_قسمة', 'قسمة_جذرين', 'اختصار', 2),
          'a': 50,
          'b': 2,
        },
        promptAr: 'احسب ${_sqrtText(50)} ÷ ${_sqrtText(2)}',
        explanationAr: 'نقسم داخل الجذر أو نبسط الطرفين لنحصل على عدد صحيح',
        choices: [
          _Choice(label: _formatInt(5), tag: 'OK'),
          _Choice(label: _sqrtText(25), tag: 'خ_اختصار_جذر_خطأ'),
          _Choice(label: _formatInt(25), tag: 'خ_تربيع_معامل_خطأ'),
          _Choice(label: _formatInt(10), tag: 'خ_دمج_جذور_بدون_ضرب'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('ضرب_قسمة', 'معامل_خارج_الجذر', 'تربيع_معامل', 2),
        'c': 2,
        'n': 3,
      },
      promptAr: 'ما قيمة (${_coeffRoot(2, 3)}) أس ${_formatInt(2)} ؟',
      explanationAr: 'عند التربيع يتربع المعامل ويتحرر الجذر',
      choices: [
        _Choice(label: _formatInt(12), tag: 'OK'),
        _Choice(label: _formatInt(6), tag: 'خ_تربيع_معامل_خطأ'),
        _Choice(label: _formatInt(24), tag: 'خ_تقريب_بعيد'),
        _Choice(label: _sqrtText(12), tag: 'خ_اختصار_جذر_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _rationalizeConjugate(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'rc_one_over_root',
      'rc_conjugate',
      'rc_difference_squares',
    ]);

    if (template == 'rc_one_over_root') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('انطاق', 'انطاق_بسيط', 'انطاق_ناقص', 2),
          'n': 5,
        },
        promptAr: 'انطق المقام في ${_formatFrac(1, 1)}⁄${_sqrtText(5)}',
        explanationAr:
            'نضرب البسط والمقام في الجذر نفسه لإزالة الجذر من المقام',
        choices: [
          _Choice(label: '${_formatFrac(1, 5)}${_sqrtText(5)}', tag: 'OK'),
          _Choice(
            label: '${_formatFrac(1, 1)}${_sqrtText(5)}',
            tag: 'خ_انطاق_مقام_ناقص',
          ),
          _Choice(
            label: '${_formatFrac(1, 1)}${_formatInt(5)}',
            tag: 'خ_اختصار_جذر_خطأ',
          ),
          _Choice(label: _formatFrac(1, 5), tag: 'خ_فرق_مربعين_خطأ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'rc_conjugate') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {..._baseParams('انطاق', 'مرافق', 'إشارة', 3), 'n': 3, 'b': 1},
        promptAr:
            'أي مرافق مناسب للمقام (${_sqrtText(3)} + ${_formatInt(1)}) ؟',
        explanationAr: 'المرافق يغير إشارة الحد الثابت فقط',
        choices: [
          _Choice(label: '${_sqrtText(3)} − ${_formatInt(1)}', tag: 'OK'),
          _Choice(
            label: '${_sqrtText(3)} + ${_formatInt(1)}',
            tag: 'خ_مرافق_إشارة',
          ),
          _Choice(
            label: '${_formatInt(1)} − ${_sqrtText(3)}',
            tag: 'خ_انطاق_مقام_ناقص',
          ),
          _Choice(
            label: '${_sqrtText(3)} − ${_sqrtText(1)}',
            tag: 'خ_فرق_مربعين_خطأ',
          ),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('انطاق', 'فرق_مربعين', 'فرق_خطأ', 3),
        'n': 7,
        'b': 2,
      },
      promptAr:
          'بعد ضرب (${_sqrtText(7)} + ${_formatInt(2)}) في مرافقه، ما المقام الناتج؟',
      explanationAr: 'المقام يصبح فرق مربعين: سبعة ناقص أربعة',
      choices: [
        _Choice(label: _formatInt(3), tag: 'OK'),
        _Choice(label: _formatInt(11), tag: 'خ_فرق_مربعين_خطأ'),
        _Choice(label: _formatInt(49), tag: 'خ_تربيع_معامل_خطأ'),
        _Choice(label: _formatInt(5), tag: 'خ_مرافق_إشارة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _decimalRoots(FoundationGenerationContext context) {
    final template = _chooseTemplateId(context, const [
      'dr_square_decimal',
      'dr_cube_decimal',
      'dr_power_ten_negative',
    ]);

    if (template == 'dr_square_decimal') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('عشري', 'جذر_تربيعي_عشري', 'فاصلة', 2),
          'n': 0.09,
        },
        promptAr: 'ما قيمة √${_formatDecimal(0.09, 2)} ؟',
        explanationAr: 'تسعة من مئة جذرها ثلاثة من عشرة',
        choices: [
          _Choice(label: _formatDecimal(0.3, 1), tag: 'OK'),
          _Choice(label: _formatInt(3), tag: 'خ_فاصلة_عشرية_مزاحة'),
          _Choice(label: _formatDecimal(0.03, 2), tag: 'خ_نقل_فاصلة_خاطئ'),
          _Choice(label: _formatDecimal(3, 1), tag: 'خ_تقريب_بعيد'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'dr_cube_decimal') {
      final suffix = _formatDecimal(0.008, 3).substring(1);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('عشري', 'جذر_تكعيبي_عشري', 'فاصلة', 2),
          'n': 0.008,
        },
        promptAr: 'ما قيمة ${_cbrtText(0)}$suffix ؟',
        explanationAr: 'ثمانية من ألف جذرها التكعيبي اثنان من عشرة',
        choices: [
          _Choice(label: _formatDecimal(0.2, 1), tag: 'OK'),
          _Choice(label: _formatDecimal(0.02, 2), tag: 'خ_فاصلة_عشرية_مزاحة'),
          _Choice(label: _formatInt(2), tag: 'خ_نقل_فاصلة_خاطئ'),
          _Choice(label: _formatDecimal(2, 1), tag: 'خ_خلط_تربيعي_تكعيبي'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {..._baseParams('عشري', 'عشرة_أس_سالب', 'نقل_فاصلة', 2), 'p': -2},
      promptAr: 'ما قيمة ${_formatInt(10)} أس −${_formatInt(2)} ؟',
      explanationAr: 'الأس السالب يعني مقلوب القوة الموجبة فيصبح واحدا على مئة',
      choices: [
        _Choice(label: _formatDecimal(0.01, 2), tag: 'OK'),
        _Choice(label: _formatInt(100), tag: 'خ_نقل_فاصلة_خاطئ'),
        _Choice(label: _formatDecimal(0.1, 1), tag: 'خ_فاصلة_عشرية_مزاحة'),
        _Choice(label: _formatDecimal(0.001, 3), tag: 'خ_تقريب_بعيد'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _radicalEquationsNthRoot(
    FoundationGenerationContext context,
  ) {
    final template = _chooseTemplateId(context, const [
      'eq_square_both_sides',
      'eq_extraneous_check',
      'eq_nth_conversion',
    ]);

    if (template == 'eq_square_both_sides') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('معادلات', 'تربيع_الطرفين', 'طرف_واحد', 3),
          'shift': 1,
          'rhs': 5,
        },
        promptAr: 'حل المعادلة √(س + ${_formatInt(1)}) = ${_formatInt(5)}',
        explanationAr:
            'نعزل الجذر ثم نربع الطرفين فنحصل على س يساوي أربعة وعشرين',
        choices: [
          _Choice(label: _formatInt(24), tag: 'OK'),
          _Choice(label: _formatInt(26), tag: 'خ_تربيع_طرف_واحد'),
          _Choice(label: _formatInt(16), tag: 'خ_تربيع_معامل_خطأ'),
          _Choice(label: _formatInt(4), tag: 'خ_نسيان_تحقق_حل'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'eq_extraneous_check') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          ..._baseParams('معادلات', 'تحقق_حل_دخيل', 'نسيان_تحقق', 4),
          'rhs': 1,
        },
        promptAr:
            'في المعادلة √(س + ${_formatInt(1)}) = س − ${_formatInt(1)} أي قيمة مقبولة؟',
        explanationAr:
            'بعد التربيع تظهر حلول مرشحة لكن يجب التحقق في المعادلة الأصلية',
        choices: [
          _Choice(label: _formatInt(3), tag: 'OK'),
          _Choice(label: _formatInt(0), tag: 'خ_نسيان_تحقق_حل'),
          _Choice(label: _formatInt(-1), tag: 'خ_تربيع_طرف_واحد'),
          _Choice(label: _formatInt(1), tag: 'خ_قرار_استراتيجية_خطأ'),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        ..._baseParams('معادلات', 'تحويل_نوني_أس', 'تحويل_خطأ', 2),
        'idx': 3,
        'n': 8,
      },
      promptAr: 'أي كتابة مكافئة لـ ${_nthRootText(3, 8)} ؟',
      explanationAr: 'الكتابة الصحيحة تكون بأس كسر بسطه واحد ومقامه ثلاثة',
      choices: [
        _Choice(label: '${_formatInt(8)} أس (${_formatFrac(1, 3)})', tag: 'OK'),
        _Choice(
          label: '${_formatInt(8)} أس (${_formatFrac(3, 1)})',
          tag: 'خ_تحويل_نوني_خطأ',
        ),
        _Choice(
          label: '${_formatInt(3)} أس (${_formatFrac(1, 8)})',
          tag: 'خ_نسيان_الدليل',
        ),
        _Choice(
          label: '${_formatInt(8)} أس (${_formatFrac(1, 2)})',
          tag: 'خ_خلط_تربيعي_تكعيبي',
        ),
      ],
      difficulty: 5,
    );
  }

  String _toArabicDigits(String value) {
    final out = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      final ch = value[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        out.write(_digits[code - 48]);
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  String _formatInt(int n) {
    final sign = n < 0 ? '−' : '';
    final abs = n.abs();
    final grouped = '$abs'.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(grouped)}';
  }

  String _formatDecimal(double n, int places) {
    final sign = n < 0 ? '−' : '';
    final fixed = n.abs().toStringAsFixed(places);
    final parts = fixed.split('.');
    final whole = parts[0];
    final frac = parts.length > 1 ? parts[1] : '';
    if (frac.isEmpty) return '$sign${_toArabicDigits(whole)}';
    return '$sign${_toArabicDigits(whole)}٫${_toArabicDigits(frac)}';
  }

  String _formatFrac(int n, int d) {
    final sign = n * d < 0 ? '−' : '';
    return '$sign${_formatInt(n.abs())}⁄${_formatInt(d.abs())}';
  }

  String _sqrtText(int n) => '√${_formatInt(n)}';

  String _cbrtText(int n) => '∛${_formatInt(n)}';

  String _nthRootText(int index, int n) {
    return '√[${_formatInt(index)}]{${_formatInt(n)}}';
  }

  String _coeffRoot(int coeff, int rad) {
    if (coeff == 1) return _sqrtText(rad);
    if (coeff == -1) return '−${_sqrtText(rad)}';
    return '${_formatInt(coeff)}${_sqrtText(rad)}';
  }

  Map<String, Object> _baseParams(
    String domain,
    String skill,
    String trap,
    int minSteps,
  ) {
    return {
      'k_diag_domain': domain,
      'k_diag_skill': skill,
      'k_trap': trap,
      'k_min_steps': minSteps,
    };
  }

  String _chooseTemplateId(
    FoundationGenerationContext context,
    List<String> templates,
  ) {
    final idx =
        _rngHashInt([
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        templates.length;
    return templates[idx];
  }

  FoundationGeneratedItem _buildItemWithChoices({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required String explanationAr,
    required List<_Choice> choices,
    required int difficulty,
  }) {
    final shuffleRng = _seededRng(context, [templateId, 'shuffle']);
    final unique = _finalizeChoices(choices);
    final shuffled = _shuffleChoices(unique, shuffleRng);
    final correctIndex = shuffled.indexWhere((c) => c.tag == 'OK');
    return FoundationGeneratedItem(
      itemId:
          'itm:$_engineId:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      params: {...params, 'template_id': templateId},
      promptAr: promptAr,
      choicesAr: shuffled.map((c) => c.label).toList(growable: false),
      correctIndex: correctIndex < 0 ? 0 : correctIndex,
      explanationAr: explanationAr,
      distractorTags: shuffled.map((c) => c.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
    );
  }

  List<_Choice> _finalizeChoices(List<_Choice> raw) {
    final used = <String>{};
    return raw
        .asMap()
        .entries
        .map((entry) {
          final idx = entry.key;
          final c = entry.value;
          var label = c.label;
          var k = 1;
          while (used.contains(label)) {
            label = '${c.label} اختيار ${_formatInt(idx + k)}';
            k += 1;
          }
          used.add(label);
          return _Choice(label: label, tag: c.tag);
        })
        .toList(growable: false);
  }

  List<_Choice> _shuffleChoices(List<_Choice> list, _SeededRng rng) {
    final copy = List<_Choice>.from(list);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final t = copy[i];
      copy[i] = copy[j];
      copy[j] = t;
    }
    return copy;
  }

  _SeededRng _seededRng(
    FoundationGenerationContext context, [
    List<Object> suffixParts = const <Object>[],
  ]) {
    final parts = <Object>[
      _engineId,
      context.axisId,
      context.seed,
      context.stepIndex,
    ];
    if (suffixParts.isNotEmpty) {
      parts.addAll(suffixParts);
    }
    return _SeededRng(_rngHashInt(parts));
  }

  int _rngHashInt(List<Object> parts) {
    var h = 2166136261;
    for (final p in parts) {
      final s = '$p';
      for (var i = 0; i < s.length; i++) {
        h ^= s.codeUnitAt(i);
        h = _imul32(h, 16777619);
      }
    }
    return h & 0xffffffff;
  }

  int _imul32(int a, int b) {
    final ah = (a >> 16) & 0xffff;
    final al = a & 0xffff;
    final bh = (b >> 16) & 0xffff;
    final bl = b & 0xffff;
    return ((al * bl) + ((((ah * bl) + (al * bh)) & 0xffff) << 16)) &
        0xffffffff;
  }

  int _rngIntRange(_SeededRng rng, int min, int max) {
    return (rng.nextDouble() * (max - min + 1)).floor() + min;
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserRootsRadicalsReplayJsonByKey[key];
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final map = Map<String, Object?>.from(decoded.cast<Object?, Object?>());
    final rawChoices = map['choices_ar'];
    final choices = rawChoices is List
        ? rawChoices.map((e) => '$e').toList(growable: false)
        : const <String>[];
    final rawTags = map['distractor_tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => '$e').toList(growable: false)
        : const <String>[];
    final rawParams = map['params'];
    final params = rawParams is Map
        ? Map<String, Object?>.from(rawParams.cast<Object?, Object?>())
        : const <String, Object?>{};

    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'foundation:golden_replay',
      promptAr: '${map['prompt_ar'] ?? ''}',
      choicesAr: choices,
      correctIndex: (map['correct_index'] as num?)?.toInt() ?? 0,
      explanationAr: '${map['explanation_ar'] ?? ''}',
      difficulty: (map['difficulty'] as num?)?.toInt() ?? 5,
      distractorTags: tags,
      params: params,
    );
  }
}

class _Choice {
  const _Choice({required this.label, required this.tag});

  final String label;
  final String tag;
}

class _SeededRng {
  _SeededRng(int seed) : _state = seed & 0xffffffff;

  int _state;

  double nextDouble() {
    var t = (_state += 0x6D2B79F5) & 0xffffffff;
    t = (((t ^ (t >> 15)) * (t | 1)) & 0xffffffff);
    t ^= t + ((((t ^ (t >> 7)) * (t | 61)) & 0xffffffff));
    final out = ((t ^ (t >> 14)) & 0xffffffff);
    return out / 4294967296;
  }
}
