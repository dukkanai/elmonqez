import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_ratios_percents_replay.dart';

class MaaserRatiosPercentsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserRatiosPercents';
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

  static const List<String> _compareOptions = <String>[
    'الأولى أكبر',
    'الثانية أكبر',
    'متساويتان',
    'المعطيات غير كافية',
  ];

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'ratio_format_simplify' => _ratioFormatSimplify(context),
      'convert_speed_bank' => _convertSpeedBank(context),
      'percent_core_formula' => _percentCoreFormula(context),
      'percent_of_value_forward' => _percentOfValueForward(context),
      'whole_from_part_reverse' => _wholeFromPartReverse(context),
      'percent_equations_compare' => _percentEquationsCompare(context),
      'percent_change_discounts' => _percentChangeDiscounts(context),
      'units_and_tiny_percents' => _unitsAndTinyPercents(context),
      'visuals_shading_partition' => _visualsShadingPartition(context),
      'estimation_shortcuts' => _estimationShortcuts(context),
      _ => _ratioFormatSimplify(context),
    };
  }

  FoundationGeneratedItem _ratioFormatSimplify(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'word_ratio',
      'simplify_gate',
    ]);
    return template == 'word_ratio'
        ? _ratioTemplateWord(context)
        : _ratioTemplateGate(context);
  }

  FoundationGeneratedItem _convertSpeedBank(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'famous_fraction_to_pct',
      'pct_to_fraction_mix',
    ]);
    return template == 'famous_fraction_to_pct'
        ? _convertTemplateFamous(context)
        : _convertTemplateMixed(context);
  }

  FoundationGeneratedItem _percentCoreFormula(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'core_part_whole',
      'core_formula_pick',
    ]);
    return template == 'core_part_whole'
        ? _coreTemplatePartWhole(context)
        : _coreTemplateFormula(context);
  }

  FoundationGeneratedItem _percentOfValueForward(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'forward_simple',
      'forward_count_fifths',
    ]);
    return template == 'forward_simple'
        ? _forwardTemplateSimple(context)
        : _forwardTemplateCountFifths(context);
  }

  FoundationGeneratedItem _wholeFromPartReverse(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'reverse_classic',
      'reverse_tiny_pct',
    ]);
    return template == 'reverse_classic'
        ? _reverseTemplateClassic(context)
        : _reverseTemplateTiny(context);
  }

  FoundationGeneratedItem _percentEquationsCompare(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'eq_solve_var',
      'eq_cancel_both',
      'eq_commutative_compare',
    ]);
    if (template == 'eq_solve_var') return _equationsTemplateSolve(context);
    if (template == 'eq_cancel_both') return _equationsTemplateCancel(context);
    return _equationsTemplateCommutativity(context);
  }

  FoundationGeneratedItem _percentChangeDiscounts(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'discount_single',
      'discount_pipeline',
    ]);
    return template == 'discount_single'
        ? _discountTemplateSingle(context)
        : _discountTemplatePipeline(context);
  }

  FoundationGeneratedItem _unitsAndTinyPercents(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'units_consistency',
      'units_tiny_percent',
    ]);
    return template == 'units_consistency'
        ? _unitsTemplateConsistency(context)
        : _unitsTemplateTiny(context);
  }

  FoundationGeneratedItem _visualsShadingPartition(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'visual_grid_5x5',
      'visual_add_lines',
    ]);
    return template == 'visual_grid_5x5'
        ? _visualsTemplateGrid(context)
        : _visualsTemplatePartition(context);
  }

  FoundationGeneratedItem _estimationShortcuts(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'estimation_frac_to_pct',
      'estimation_pivot_100',
    ]);
    return template == 'estimation_frac_to_pct'
        ? _estimationTemplateApprox(context)
        : _estimationTemplatePivot(context);
  }

  FoundationGeneratedItem _ratioTemplateWord(
    FoundationGenerationContext context,
  ) {
    final pool = <Map<String, int>>[
      {'fail': 12, 'pass': 18},
      {'fail': 14, 'pass': 21},
      {'fail': 15, 'pass': 35},
      {'fail': 24, 'pass': 36},
    ];
    final rng = _seededRng(context, ['word_ratio']);
    final p = pool[_rngIntRange(rng, 0, pool.length - 1)];
    final fail = p['fail']!;
    final pass = p['pass']!;
    final g = _gcd(fail, pass);
    final wrongSimple = _fmtFrac(fail + g, pass);

    return _buildItemWithChoices(
      context: context,
      templateId: 'word_ratio',
      params: {'fail': fail, 'pass': pass},
      promptAr:
          'في فصل نسبة الراسبين إلى الناجحين هي ${_fmtInt(fail)} إلى ${_fmtInt(pass)}، ما الصورة الأبسط؟',
      explanationAr: 'نسبة أ إلى ب تعني أ⁄ب ثم تبسيط الطرفين بأكبر عامل مشترك.',
      choices: [
        _Choice(label: _fmtFrac(fail, pass), tag: 'OK'),
        _Choice(label: _fmtFrac(pass, fail), tag: 'خ_عكس_أ_وب'),
        _Choice(
          label: '${_fmtInt(fail)}⁄${_fmtInt(pass)}',
          tag: 'خ_ترك_بدون_تبسيط',
        ),
        _Choice(label: wrongSimple, tag: 'خ_تبسيط_خاطئ'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _ratioTemplateGate(
    FoundationGenerationContext context,
  ) {
    final pool = <Map<String, int>>[
      {'a': 140, 'b': 210},
      {'a': 48, 'b': 64},
      {'a': 54, 'b': 90},
      {'a': 28, 'b': 42},
    ];
    final rng = _seededRng(context, ['simplify_gate']);
    final p = pool[_rngIntRange(rng, 0, pool.length - 1)];
    final a = p['a']!;
    final b = p['b']!;

    return _buildItemWithChoices(
      context: context,
      templateId: 'simplify_gate',
      params: {'a': a, 'b': b},
      promptAr: 'بسط النسبة ${_fmtInt(a)} إلى ${_fmtInt(b)} في صورة كسر.',
      explanationAr:
          'الخطوة الصحيحة هي تحويل الصياغة إلى كسر ثم القسمة على أكبر عامل مشترك.',
      choices: [
        _Choice(label: _fmtFrac(a, b), tag: 'OK'),
        _Choice(label: '${_fmtInt(a)}⁄${_fmtInt(b)}', tag: 'خ_ترك_بدون_تبسيط'),
        _Choice(label: _fmtFrac(b, a), tag: 'خ_عكس_أ_وب'),
        _Choice(
          label: _fmtFrac((a / 2).toInt(), (b / 3).toInt()),
          tag: 'خ_تبسيط_خاطئ',
        ),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _convertTemplateFamous(
    FoundationGenerationContext context,
  ) {
    final bank = <Map<String, Object>>[
      {'a': 3, 'b': 4, 'pct': '٧٥٪', 'dec': '٠٫٧٥'},
      {'a': 1, 'b': 8, 'pct': '١٢٫٥٪', 'dec': '٠٫١٢٥'},
      {'a': 1, 'b': 16, 'pct': '٦٫٢٥٪', 'dec': '٠٫٠٦٢٥'},
      {'a': 4, 'b': 5, 'pct': '٨٠٪', 'dec': '٠٫٨'},
    ];
    final rng = _seededRng(context, ['famous']);
    final p = bank[_rngIntRange(rng, 0, bank.length - 1)];
    final a = p['a'] as int;
    final b = p['b'] as int;

    return _buildItemWithChoices(
      context: context,
      templateId: 'famous_fraction_to_pct',
      params: {'a': a, 'b': b},
      promptAr: 'حوّل ${_fmtFrac(a, b)} إلى نسبة مئوية.',
      explanationAr: 'نحوّل الكسر إلى عشري ثم نضرب في ١٠٠ للوصول إلى ٪.',
      choices: [
        _Choice(label: p['pct'] as String, tag: 'OK'),
        _Choice(label: p['dec'] as String, tag: 'خ_نسي_ضرب_١٠٠'),
        _Choice(label: '${_fmtInt(a * 100)}٪', tag: 'خ_تحويل_كسر_إلى_٪_خاطئ'),
        _Choice(label: '${_fmtFrac(a, b)}٪', tag: 'خ_ناتج_كسر_بدل_عشري'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _convertTemplateMixed(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(
      FoundationGenerationContext(
        engineId: context.engineId,
        axisId: '${context.axisId}_sub',
        seed: context.seed,
        stepIndex: context.stepIndex,
      ),
      const ['mixed', 'complex'],
    );

    if (template == 'mixed') {
      return _buildItemWithChoices(
        context: context,
        templateId: 'pct_mixed_to_fraction',
        params: {'mode': 'thirty_three'},
        promptAr: 'حوّل ٣٣ ١⁄٣٪ إلى كسر في أبسط صورة.',
        explanationAr: '٣٣ ١⁄٣٪ تساوي ثلث الكل بعد القسمة على ١٠٠.',
        choices: const [
          _Choice(label: '١⁄٣', tag: 'OK'),
          _Choice(label: '٣٣ ١⁄٣', tag: 'خ_نسي_قسمة_١٠٠'),
          _Choice(label: '٣⁄١', tag: 'خ_تحويل_٪_مركبة_خاطئ'),
          _Choice(label: '٠٫٣٣٣', tag: 'خ_ناتج_عشري_بدل_كسر'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: 'pct_fractional_to_fraction',
      params: {'mode': 'ten_over_three'},
      promptAr: 'حوّل ١٠⁄٣٪ إلى كسر مبسط.',
      explanationAr: '١٠⁄٣٪ تعني ١٠⁄٣ ثم ÷١٠٠ فينتج ١⁄٣٠.',
      choices: const [
        _Choice(label: '١⁄٣٠', tag: 'OK'),
        _Choice(label: '١٠⁄٣', tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: '١⁄٣', tag: 'خ_تحويل_٪_مركبة_خاطئ'),
        _Choice(label: '٠٫٠٣٣', tag: 'خ_ناتج_عشري_بدل_كسر'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _coreTemplatePartWhole(
    FoundationGenerationContext context,
  ) {
    const part = 140;
    const whole = 210;
    return _buildItemWithChoices(
      context: context,
      templateId: 'core_part_whole',
      params: {'part': part, 'whole': whole},
      promptAr: 'ما النسبة المئوية لـ ${_fmtInt(part)} من ${_fmtInt(whole)}؟',
      explanationAr: 'القانون: الجزء ÷ الكل ثم ×١٠٠، وهنا الناتج ٦٦ ٢⁄٣٪.',
      choices: [
        _Choice(label: _fmtMixedPercentFromFraction(200, 3), tag: 'OK'),
        _Choice(label: '١٥٠٪', tag: 'خ_عكس_جزء_وكل'),
        _Choice(label: _fmtFrac(part, whole), tag: 'خ_نسي_ضرب_١٠٠'),
        _Choice(label: '٦٠٪', tag: 'خ_تقريب_مضلل'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _coreTemplateFormula(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'core_formula_pick',
      params: {'part': 12, 'whole': 30},
      promptAr: 'أي صيغة تمثل النسبة المئوية للجزء من الكل؟',
      explanationAr: 'ابدأ دائما بجزء ÷ كل ثم ×١٠٠.',
      choices: const [
        _Choice(label: '١٢ ÷ ٣٠ ثم ×١٠٠', tag: 'OK'),
        _Choice(label: '٣٠ ÷ ١٢ ثم ×١٠٠', tag: 'خ_عكس_جزء_وكل'),
        _Choice(label: '١٢ ÷ ٣٠', tag: 'خ_نسي_ضرب_١٠٠'),
        _Choice(label: '١٢ × ٣٠ ثم ÷١٠٠', tag: 'خ_تحويل_كسر_إلى_٪_خاطئ'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _forwardTemplateSimple(
    FoundationGenerationContext context,
  ) {
    const pct = 10;
    const n = 90;
    final result = (pct / 100) * n;
    return _buildItemWithChoices(
      context: context,
      templateId: 'forward_simple',
      params: {'pct': pct, 'n': n},
      promptAr: 'احسب ${_fmtInt(pct)}٪ من ${_fmtInt(n)}.',
      explanationAr: 'نحوّل ٪ إلى كسر على ١٠٠ ثم نضرب في العدد.',
      choices: [
        _Choice(label: _fmtDec(result, 0), tag: 'OK'),
        _Choice(label: _fmtInt(pct * n), tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: _fmtDec(0.9, 1), tag: 'خ_خطأ_تحريك_فاصلة'),
        _Choice(label: _fmtFrac(pct, n), tag: 'خ_ناتج_كسر_بدل_عشري'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _forwardTemplateCountFifths(
    FoundationGenerationContext context,
  ) {
    const pct = 45;
    const chunk = 5;
    final count = pct / chunk;
    return _buildItemWithChoices(
      context: context,
      templateId: 'forward_count_fifths',
      params: {'pct': pct, 'chunk': chunk},
      promptAr: 'كم خمس في ٤٥٪؟',
      explanationAr: 'كل خمس يعني ٥٪، فنقسم ٤٥٪ على ٥٪.',
      choices: [
        _Choice(label: _fmtInt(count), tag: 'OK'),
        _Choice(label: _fmtInt(chunk), tag: 'خ_سوء_تفسير_كم_خمس'),
        _Choice(label: _fmtDec(4.5, 1), tag: 'خ_خطأ_تحريك_فاصلة'),
        _Choice(label: _fmtInt(25), tag: 'خ_تحويل_كسر_إلى_٪_خاطئ'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _reverseTemplateClassic(
    FoundationGenerationContext context,
  ) {
    const pct = 3;
    const part = 0.3;
    final whole = (part * 100) / pct;
    return _buildItemWithChoices(
      context: context,
      templateId: 'reverse_classic',
      params: {'pct': pct, 'part': _fmtDec(part, 1)},
      promptAr:
          'إذا كان ${_fmtInt(pct)}٪ من عدد يساوي ${_fmtDec(part, 1)}، فما العدد؟',
      explanationAr: 'نستخدم العكس: الكل = الجزء × ١٠٠ ÷ النسبة.',
      choices: [
        _Choice(label: _fmtDec(whole, 0), tag: 'OK'),
        _Choice(label: _fmtDec((part * pct) / 100, 3), tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: _fmtDec(part, 1), tag: 'خ_عكس_جزء_وكل'),
        _Choice(label: _fmtDec(30, 0), tag: 'خ_خطأ_تحريك_فاصلة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _reverseTemplateTiny(
    FoundationGenerationContext context,
  ) {
    const pct = 0.25;
    const part = 1;
    final whole = (part * 100) / pct;
    return _buildItemWithChoices(
      context: context,
      templateId: 'reverse_tiny_pct',
      params: {'pct': _fmtDec(pct, 2), 'part': part},
      promptAr:
          'إذا كانت ${_fmtPct(pct, 2)} من كمية تساوي ${_fmtInt(part)}، فما الكمية الكلية؟',
      explanationAr:
          'النسبة الصغيرة تحتاج انضباط الفاصلة: الكل = الجزء × ١٠٠ ÷ النسبة.',
      choices: [
        _Choice(label: _fmtInt(whole), tag: 'OK'),
        _Choice(label: _fmtDec(4, 0), tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: _fmtInt(40), tag: 'خ_خطأ_تحريك_فاصلة'),
        _Choice(label: _fmtInt(100), tag: 'خ_تقريب_مضلل'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _equationsTemplateSolve(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'eq_solve_var',
      params: {'pct': 70, 'value': 210},
      promptAr: 'حل المعادلة: ٧٠٪ من س = ٢١٠.',
      explanationAr: 'بعد تحويل ٧٠٪ إلى ٧⁄١٠ نعزل س فنحصل على ٣٠٠.',
      choices: [
        _Choice(label: _fmtInt(300), tag: 'OK'),
        _Choice(label: _fmtInt(147), tag: 'خ_حل_معادلة_نِسبة_خاطئ'),
        _Choice(label: _fmtInt(21), tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: _fmtInt(70), tag: 'خ_إلغاء_٪_خطأ'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _equationsTemplateCancel(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'eq_cancel_both',
      params: {'left': 50, 'right': 10},
      promptAr: 'إذا كان ٥٠٪ من س = ١٠٪ من ص، فما قيمة س بالنسبة إلى ص؟',
      explanationAr:
          'نحوّل الطرفين لكسر ثم نلغي العامل المشترك فنجد س = ١⁄٥ ص.',
      choices: const [
        _Choice(label: '١⁄٥', tag: 'OK'),
        _Choice(label: '٥', tag: 'خ_إلغاء_٪_خطأ'),
        _Choice(label: '١⁄٢', tag: 'خ_حل_معادلة_نِسبة_خاطئ'),
        _Choice(label: '١٠⁄٥٠', tag: 'خ_ترك_بدون_تبسيط'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _equationsTemplateCommutativity(
    FoundationGenerationContext context,
  ) {
    return _buildCompareItem(
      context: context,
      templateId: 'eq_commutative_compare',
      params: {'a': 35, 'b': 125},
      promptAr: 'قارن بين ٣٥٪ من ١٢٥ و ١٢٥٪ من ٣٥.',
      correctIndex: 2,
      explanationAr:
          'القيمتان متساويتان لأن الإبدالية تعمل بعد التحويل الصحيح.',
      tags: const [
        'خ_إبدالية_مفقودة',
        'خ_تقريب_مضلل',
        'OK',
        'خ_تحويل_كسر_إلى_٪_خاطئ',
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _discountTemplateSingle(
    FoundationGenerationContext context,
  ) {
    const price = 125;
    const pct = 25;
    const after = 93.75;
    const discount = 31.25;
    return _buildItemWithChoices(
      context: context,
      templateId: 'discount_single',
      params: {'price': price, 'pct': pct},
      promptAr: 'بعد خصم ٢٥٪ من ١٢٥، ما السعر بعد الخصم؟',
      explanationAr:
          'الخصم ٣١٫٢٥ لكن السعر النهائي هو ٩٣٫٧٥ بعد الطرح من الأصل.',
      choices: [
        _Choice(label: _fmtDec(after, 2), tag: 'OK'),
        _Choice(label: _fmtDec(discount, 2), tag: 'خ_خلط_قيمة_الخصم_والسعر'),
        _Choice(label: _fmtInt(100), tag: 'خ_نسي_التكملة_إلى_١٠٠'),
        _Choice(label: _fmtInt(125), tag: 'خ_خلط_خصم_ثابت_ونِسبي'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _discountTemplatePipeline(
    FoundationGenerationContext context,
  ) {
    const base = 200;
    final result = base * 0.9 * 0.8;
    return _buildItemWithChoices(
      context: context,
      templateId: 'discount_pipeline',
      params: {'base': base, 'first_pct': 10, 'second_pct': 20},
      promptAr: 'سعر ٢٠٠ عليه خصم ١٠٪ ثم خصم ٢٠٪ على الناتج، ما السعر النهائي؟',
      explanationAr:
          'التخفيض النسبي المتتابع يطبق على السعر الحالي في كل مرحلة.',
      choices: [
        _Choice(label: _fmtDec(result, 0), tag: 'OK'),
        _Choice(label: _fmtInt(140), tag: 'خ_نسي_التكملة_إلى_١٠٠'),
        _Choice(label: _fmtInt(160), tag: 'خ_خلط_خصم_ثابت_ونِسبي'),
        _Choice(label: _fmtInt(120), tag: 'خ_تقريب_مضلل'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _unitsTemplateConsistency(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'units_consistency',
      params: {'cm': 1, 'm': 2},
      promptAr: 'ما النسبة المئوية لـ ١ سم من ٢ م؟',
      explanationAr: 'نحوّل ٢ م إلى ٢٠٠ سم ثم نطبق الجزء ÷ الكل ×١٠٠.',
      choices: const [
        _Choice(label: '١⁄٢٪', tag: 'OK'),
        _Choice(label: '٥٠٪', tag: 'خ_عدم_توحيد_وحدة'),
        _Choice(label: '٠٫٠٥٪', tag: 'خ_خطأ_تحريك_فاصلة'),
        _Choice(label: '٢٪', tag: 'خ_عكس_جزء_وكل'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _unitsTemplateTiny(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'units_tiny_percent',
      params: {'pct': '٠٫٠٨٪', 'value': 2500},
      promptAr: 'احسب ٠٫٠٨٪ من ٢٥٠٠.',
      explanationAr: '٠٫٠٨٪ تساوي ٠٫٠٠٠٨ ثم نضرب في ٢٥٠٠ فنحصل على ٢.',
      choices: [
        _Choice(label: _fmtInt(2), tag: 'OK'),
        _Choice(label: _fmtInt(200), tag: 'خ_نسي_قسمة_١٠٠'),
        _Choice(label: _fmtDec(0.2, 1), tag: 'خ_خطأ_تحريك_فاصلة'),
        _Choice(label: _fmtInt(8), tag: 'خ_تحويل_كسر_إلى_٪_خاطئ'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _visualsTemplateGrid(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'visual_grid_5x5',
      params: {'shaded': 24, 'total': 25},
      promptAr: 'شبكة ٥×٥ فيها ٢٤ مربعا مظللا، ما النسبة المئوية للمظلل؟',
      explanationAr: 'النسبة = ٢٤⁄٢٥ ثم ×١٠٠، فينتج ٩٦٪.',
      choices: const [
        _Choice(label: '٩٦٪', tag: 'OK'),
        _Choice(label: '٢٤٪', tag: 'خ_سوء_تفسير_إلى_الكل'),
        _Choice(label: '٤٪', tag: 'خ_سوء_تفسير_إلى_غير_المظلّل'),
        _Choice(label: '١٠٠٪', tag: 'خ_تقريب_مضلل'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _visualsTemplatePartition(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'visual_add_lines',
      params: {'shaded': 4, 'total': 6},
      promptAr:
          'شكل ق سم إلى ٦ أجزاء متساوية بعد إضافة مستقيمات، المظلل ٤ أجزاء. ما النسبة؟',
      explanationAr: 'النسبة ٤⁄٦ ثم التبسيط إلى ٢⁄٣.',
      choices: const [
        _Choice(label: '٢⁄٣', tag: 'OK'),
        _Choice(label: '٤⁄٦', tag: 'خ_ترك_بدون_تبسيط'),
        _Choice(label: '٣⁄٢', tag: 'خ_عكس_أ_وب'),
        _Choice(label: '٢⁄٦', tag: 'خ_تبسيط_خاطئ'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _estimationTemplateApprox(
    FoundationGenerationContext context,
  ) {
    return _buildItemWithChoices(
      context: context,
      templateId: 'estimation_frac_to_pct',
      params: {'a': 16, 'b': 45},
      promptAr: 'تقريبا، كم تساوي ١٦⁄٤٥ كنسبة مئوية؟',
      explanationAr: '١٦⁄٤٥ قريب من ١⁄٣، إذن النتيجة تقريبا ٣٣٫٣٪.',
      choices: const [
        _Choice(label: '٣٣٫٣٪', tag: 'OK'),
        _Choice(label: '٣٦٪', tag: 'خ_تقريب_مضلل'),
        _Choice(label: '١٦٪', tag: 'خ_نسي_ضرب_١٠٠'),
        _Choice(label: '١⁄٣', tag: 'خ_ناتج_كسر_بدل_عشري'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _estimationTemplatePivot(
    FoundationGenerationContext context,
  ) {
    return _buildCompareItem(
      context: context,
      templateId: 'estimation_pivot_100',
      params: {
        'first_pct': 40,
        'first_val': 125,
        'second_pct': 50,
        'second_val': 95,
      },
      promptAr: 'قارن بين ٤٠٪ من ١٢٥ و ٥٠٪ من ٩٥ باستخدام مرجع ١٠٠.',
      correctIndex: 0,
      explanationAr: 'الأولى = ٥٠ والثانية = ٤٧٫٥، إذن الأولى أكبر.',
      tags: const [
        'OK',
        'خ_تقريب_مضلل',
        'خ_إبدالية_مفقودة',
        'خ_تحويل_كسر_إلى_٪_خاطئ',
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _buildCompareItem({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required int correctIndex,
    required String explanationAr,
    required List<String> tags,
    required int difficulty,
  }) {
    final choices = <_Choice>[
      _Choice(label: _compareOptions[0], tag: tags[0]),
      _Choice(label: _compareOptions[1], tag: tags[1]),
      _Choice(label: _compareOptions[2], tag: tags[2]),
      _Choice(label: _compareOptions[3], tag: tags[3]),
    ];
    choices[correctIndex] = _Choice(
      label: choices[correctIndex].label,
      tag: 'OK',
    );

    return _buildItemWithChoices(
      context: context,
      templateId: templateId,
      params: params,
      promptAr: promptAr,
      explanationAr: explanationAr,
      choices: choices,
      difficulty: difficulty,
    );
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
    final unique = _ensureChoices(choices);
    final shuffled = _shuffleChoices(unique, shuffleRng);
    final correctIndex = shuffled.indexWhere((c) => c.tag == 'OK');

    return FoundationGeneratedItem(
      itemId:
          'itm:$_engineId:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      params: params,
      promptAr: promptAr,
      choicesAr: shuffled.map((c) => c.label).toList(growable: false),
      correctIndex: correctIndex < 0 ? 0 : correctIndex,
      explanationAr: explanationAr,
      distractorTags: shuffled.map((c) => c.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
    );
  }

  List<_Choice> _ensureChoices(List<_Choice> raw) {
    if (raw.length != 4) throw ArgumentError('عدد الخيارات ليس أربعة');
    final used = <String>{};
    final out = <_Choice>[];
    for (var i = 0; i < raw.length; i++) {
      final c = raw[i];
      var label = c.label;
      var k = 1;
      while (used.contains(label)) {
        label = '${c.label} اختيار ${_fmtInt(i + k)}';
        k += 1;
      }
      used.add(label);
      out.add(_Choice(label: label, tag: c.tag));
    }
    return out;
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

  String _pickTemplate(FoundationGenerationContext context, List<String> ids) {
    final index =
        _rngHashInt([
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        ids.length;
    return ids[index];
  }

  int _gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x == 0 ? 1 : x;
  }

  String _toArabicDigits(Object value) {
    final input = '$value';
    final out = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        out.write(_digits[code - 48]);
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  String _fmtInt(num n) {
    final v = n.toInt();
    final sign = v < 0 ? '−' : '';
    final raw = '${v.abs()}'.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(raw)}';
  }

  String _fmtDec(num n, [int dp = 2]) {
    final rounded = ((n * _pow10(dp)).round()) / _pow10(dp);
    final sign = rounded < 0 ? '−' : '';
    final abs = rounded.abs();
    final fixed = abs.toStringAsFixed(dp);
    final parts = fixed.split('.');
    final w = parts[0];
    final f = parts.length > 1 ? parts[1].replaceAll(RegExp(r'0+$'), '') : '';
    if (f.isEmpty) return '$sign${_toArabicDigits(w)}';
    return '$sign${_toArabicDigits(w)}٫${_toArabicDigits(f)}';
  }

  String _fmtPct(num n, [int dp = 2]) => '${_fmtDec(n, dp)}٪';

  String _fmtFrac(int a, int b) {
    final sign = a * b < 0 ? '−' : '';
    final aa = a.abs();
    final bb = b.abs();
    final g = _gcd(aa, bb);
    return '$sign${_fmtInt(aa ~/ g)}⁄${_fmtInt(bb ~/ g)}';
  }

  String _fmtMixedPercentFromFraction(int a, int b) {
    final whole = a ~/ b;
    final rem = a % b;
    if (rem == 0) return '${_fmtInt(whole)}٪';
    return '${_fmtInt(whole)} ${_fmtFrac(rem, b)}٪';
  }

  int _pow10(int p) {
    var out = 1;
    for (var i = 0; i < p; i++) {
      out *= 10;
    }
    return out;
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
    final raw = kMaaserRatiosPercentsReplayJsonByKey[key];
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
