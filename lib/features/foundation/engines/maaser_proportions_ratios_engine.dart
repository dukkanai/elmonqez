import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_proportions_ratios_replay.dart';

class MaaserProportionsRatiosEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserProportionsRatios';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'decision_tree' => _decisionTree(context),
      'direct_cross' => _directCross(context),
      'direct_scale' => _directScale(context),
      'inverse_direct' => _inverseDirect(context),
      'units_governance' => _unitsGovernance(context),
      'fractions_decimals_percent' => _fractionsDecimalsPercent(context),
      'max_whole_floor' => _maxWholeFloor(context),
      'compound_three' => _compoundThree(context),
      'ratio_parts' => _ratioParts(context),
      'capacity_substitution' => _capacitySubstitution(context),
      _ => _decisionTree(context),
    };
  }

  FoundationGeneratedItem _decisionTree(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'workers_days',
      'tap_flow',
      'parts_total',
      'compound_prod',
      'speed_time',
      'mix_three',
    ]);

    if (template == 'workers_days') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'kind': 'inverse'},
        promptAr: 'أي اختيار صحيح لمسألة: زاد عدد العمال فقل الزمن؟',
        explanationAr: 'الاتجاه عكسي ويكفي ضرب مباشر أو ثبات حاصل الضرب.',
        choices: const <_Choice>[
          _Choice(label: 'عكسي — ضرب مباشر', tag: 'OK'),
          _Choice(label: 'طردي — ضرب تبادلي', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: 'طردي — ضرب مباشر', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: 'أجزاء نسب', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'tap_flow') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'kind': 'direct'},
        promptAr: 'ملء خزان: زيادة عدد الصنابير تقلل الزمن. التصنيف؟',
        explanationAr: 'عدد الصنابير والزمن علاقة عكسية.',
        choices: const <_Choice>[
          _Choice(label: 'عكسي — ضرب مباشر', tag: 'OK'),
          _Choice(label: 'طردي — ضرب تبادلي', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(
            label: 'مركب — إنتاج في المنتصف',
            tag: 'خ_قرار_مركب_بدل_ثنائي',
          ),
          _Choice(label: 'أجزاء — مجموع أجزاء', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'parts_total') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'kind': 'parts'},
        promptAr: 'نسبة أولاد إلى بنات مع معطى المجموع. أي لوحة قرار؟',
        explanationAr: 'هذا قالب أجزاء نسب وليس تناسبا مباشرا.',
        choices: const <_Choice>[
          _Choice(label: 'أجزاء نسب — قيمة الجزء', tag: 'OK'),
          _Choice(label: 'طردي — ضرب تبادلي', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
          _Choice(label: 'عكسي — ضرب مباشر', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
          _Choice(label: 'مركب — ثلاث كميات', tag: 'خ_قرار_مركب_بدل_ثنائي'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'compound_prod') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'kind': 'compound'},
        promptAr: 'عمال وأيام وإنتاج معا. ما القرار؟',
        explanationAr: 'وجود ثلاث كميات يعني تناسبا مركبا.',
        choices: const <_Choice>[
          _Choice(label: 'مركب — تثبيت موضع الإنتاج', tag: 'OK'),
          _Choice(label: 'طردي — تبادلي', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: 'عكسي — مباشر', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: 'أجزاء — فرق أجزاء', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'speed_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'kind': 'inverse'},
        promptAr: 'لمسافة ثابتة: زيادة السرعة تخفض الزمن. أي مسار حل؟',
        explanationAr: 'سرعة وزمن لمسافة ثابتة علاقة عكسية.',
        choices: const <_Choice>[
          _Choice(label: 'عكسي — ضرب مباشر', tag: 'OK'),
          _Choice(label: 'طردي — تبادلي', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: 'طردي — مباشر', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: 'مركب — إنتاج', tag: 'خ_قرار_مركب_بدل_ثنائي'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'kind': 'direct'},
      promptAr:
          'عدد الدفاتر يتناسب مع السعر الكلي عند ثبات سعر الوحدة. القرار؟',
      explanationAr: 'زيادة الدفاتر ترفع السعر بنفس الاتجاه فهو طردي.',
      choices: const <_Choice>[
        _Choice(label: 'طردي — ضرب تبادلي', tag: 'OK'),
        _Choice(label: 'عكسي — ضرب مباشر', tag: 'خ_قرار_عكسي_بدل_طردي'),
        _Choice(label: 'عكسي — تبادلي', tag: 'خ_تبديل_تبادلي_ومباشر'),
        _Choice(label: 'أجزاء نسب', tag: 'خ_قرار_أجزاء_بدل_تناسب'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _directCross(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'workers_prod',
      'words_time',
      'bottles_minutes',
      'distance_fuel',
      'bags_price',
      'tiles_area',
    ]);

    if (template == 'workers_prod') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 4, 'b': 12, 'c': 6},
        promptAr: '٤ عمال ينتجون ١٢ قطعة، فكم ينتج ٦ عمال بنفس الزمن؟',
        explanationAr: 'طردي: الناتج = ١٢ × ٦ ÷ ٤ = ١٨.',
        choices: const <_Choice>[
          _Choice(label: '١٨', tag: 'OK'),
          _Choice(label: '٨', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٧٢', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '٩', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'words_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 200, 'b': 5, 'c': 8},
        promptAr: '٢٠٠ كلمة في ٥ دقائق، كم كلمة في ٨ دقائق بنفس السرعة؟',
        explanationAr: 'طردي: ٢٠٠ × ٨ ÷ ٥ = ٣٢٠.',
        choices: const <_Choice>[
          _Choice(label: '٣٢٠', tag: 'OK'),
          _Choice(label: '١٢٥', tag: 'خ_عكس_النسبة'),
          _Choice(label: '١٦٠٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '٢٥٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'bottles_minutes') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 6, 'b': 9, 'c': 15},
        promptAr: '٦ زجاجات تملأ في ٩ دقائق، كم زجاجة في ١٥ دقيقة بنفس المعدل؟',
        explanationAr: 'طردي: ٦ × ١٥ ÷ ٩ = ١٠.',
        choices: const <_Choice>[
          _Choice(label: '١٠', tag: 'OK'),
          _Choice(label: '٤', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٩٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'distance_fuel') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 5, 'b': 75, 'c': 9},
        promptAr: '٥ لترات تكفي ٧٥ كم، فكم تكفي ٩ لترات؟',
        explanationAr: 'طردي: ٧٥ × ٩ ÷ ٥ = ١٣٥.',
        choices: const <_Choice>[
          _Choice(label: '١٣٥', tag: 'OK'),
          _Choice(label: '٤١٫٦٧', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٦٧٥', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '١٢٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'bags_price') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 3, 'b': 45, 'c': 7},
        promptAr: '٣ أكياس ثمنها ٤٥، فما ثمن ٧ أكياس؟',
        explanationAr: 'ثمن الكيس ١٥ ثم ثمن ٧ أكياس = ١٠٥.',
        choices: const <_Choice>[
          _Choice(label: '١٠٥', tag: 'OK'),
          _Choice(label: '١٩٫٢٩', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٣١٥', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '٩٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'a': 8, 'b': 24, 'c': 14},
      promptAr: '٨ بلاطات تغطي ٢٤ م٢، كم بلاطة تغطي ١٤ م٢ بنفس القياس؟',
      explanationAr: 'طردي: ٨ × ١٤ ÷ ٢٤ = ٤٫٦٧.',
      choices: const <_Choice>[
        _Choice(label: '٤٫٦٧', tag: 'OK'),
        _Choice(label: '١٣٫٧١', tag: 'خ_عكس_النسبة'),
        _Choice(label: '١١٢', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        _Choice(label: '٦', tag: 'خ_تبديل_تبادلي_ومباشر'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _directScale(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'scale_double',
      'scale_half',
      'scale_125',
      'scale_175',
      'scale_250',
      'scale_80',
    ]);

    if (template == 'scale_double') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 4, 'b': 10, 'target': 8},
        promptAr: '٤ صناديق تحتاج ١٠ عمال، فكم عاملا لعدد ٨ صناديق؟',
        explanationAr: 'عامل التكبير ٢، إذن العمال ٢٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٠', tag: 'OK'),
          _Choice(label: '١٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٥', tag: 'خ_عكس_النسبة'),
          _Choice(label: '١٨', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'scale_half') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 12, 'b': 30, 'target': 6},
        promptAr:
            '١٢ متدربا ينجزون ٣٠ مهمة، فكم مهمة لعدد ٦ متدربين بنفس المعدل؟',
        explanationAr: 'عامل التكبير ١⁄٢ فتكون المهام ١٥.',
        choices: const <_Choice>[
          _Choice(label: '١٥', tag: 'OK'),
          _Choice(label: '٣٦', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٦٠', tag: 'خ_عكس_النسبة'),
          _Choice(label: '١٨', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'scale_125') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 8, 'b': 40, 'target': 10},
        promptAr: '٨ دفاتر ثمنها ٤٠، فما ثمن ١٠ دفاتر؟',
        explanationAr: 'عامل التكبير ١٫٢٥ فيكون الثمن ٥٠.',
        choices: const <_Choice>[
          _Choice(label: '٥٠', tag: 'OK'),
          _Choice(label: '٤٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٣٢', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٤٨', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'scale_175') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 4, 'b': 28, 'target': 7},
        promptAr: '٤ علب فيها ٢٨ قطعة، فكم قطعة في ٧ علب؟',
        explanationAr: 'عامل التكبير ٧⁄٤ فيكون الناتج ٤٩.',
        choices: const <_Choice>[
          _Choice(label: '٤٩', tag: 'OK'),
          _Choice(label: '٣٥', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '١٦', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٥٦', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'scale_250') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 2, 'b': 15, 'target': 5},
        promptAr: '٢ آلة تنتج ١٥ وحدة، فكم تنتج ٥ آلات؟',
        explanationAr: 'عامل التكبير ٢٫٥ فتكون الوحدات ٣٧٫٥.',
        choices: const <_Choice>[
          _Choice(label: '٣٧٫٥', tag: 'OK'),
          _Choice(label: '١٧٫٥', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٦', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٧٥', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'a': 10, 'b': 25, 'target': 8},
      promptAr: '١٠ عمال ينجزون ٢٥ مهمة، فكم مهمة لعدد ٨ عمال بنفس المعدل؟',
      explanationAr: 'عامل التكبير ٠٫٨ فتكون المهام ٢٠.',
      choices: const <_Choice>[
        _Choice(label: '٢٠', tag: 'OK'),
        _Choice(label: '٢٣', tag: 'خ_تبديل_تبادلي_ومباشر'),
        _Choice(label: '٣١٫٢٥', tag: 'خ_عكس_النسبة'),
        _Choice(label: '٢٥', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _inverseDirect(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'people_days',
      'workers_days',
      'hours_days',
      'pumps_time',
      'cars_time',
      'tap_time',
    ]);

    if (template == 'people_days') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'p1': 8, 'd1': 15, 'p2': 12},
        promptAr: '٨ عمال ينهون عملا في ١٥ يوما، فكم يوما يحتاج ١٢ عاملا؟',
        explanationAr: 'عكسي: ٨×١٥ = ١٢×س ⇒ س = ١٠.',
        choices: const <_Choice>[
          _Choice(label: '١٠', tag: 'OK'),
          _Choice(label: '٢٢٫٥', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: '١٫٦', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '١٢٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'workers_days') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'p1': 6, 'd1': 20, 'p2': 15},
        promptAr: '٦ عم ال في ٢٠ يوما، كم يوما لعدد ١٥ عاملا؟',
        explanationAr: 'حاصل الضرب ثابت، فينتج س = ٨.',
        choices: const <_Choice>[
          _Choice(label: '٨', tag: 'OK'),
          _Choice(label: '٥٠', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: '٢٫٥', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '١٢٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'hours_days') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'h1': 4, 'd1': 18, 'h2': 6},
        promptAr:
            'يعمل فريق ٤ ساعات يوميا فينهي العمل خلال ١٨ يوما، فكم يوما إذا عمل ٦ ساعات يوميا؟',
        explanationAr: 'عكسي بين ساعات اليوم وعدد الأيام: س = ١٢.',
        choices: const <_Choice>[
          _Choice(label: '١٢', tag: 'OK'),
          _Choice(label: '٢٧', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: '٦', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٧٢', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pumps_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'p1': 3, 't1': 40, 'p2': 5},
        promptAr: '٣ مضخات تملأ خزانا في ٤٠ دقيقة، فكم دقيقة لعدد ٥ مضخات؟',
        explanationAr: 'عكسي: ٣×٤٠ = ٥×س ⇒ س = ٢٤.',
        choices: const <_Choice>[
          _Choice(label: '٢٤', tag: 'OK'),
          _Choice(label: '٦٦٫٦٧', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: '١٥', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '١٢٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'cars_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'c1': 2, 't1': 15, 'c2': 6},
        promptAr: 'سيارتان تنقلان شحنة في ١٥ ساعة، فكم ساعة لعدد ٦ سيارات؟',
        explanationAr: 'عكسي: الزمن ينخفض إلى ٥ ساعات.',
        choices: const <_Choice>[
          _Choice(label: '٥', tag: 'OK'),
          _Choice(label: '٤٥', tag: 'خ_قرار_طردي_بدل_عكسي'),
          _Choice(label: '٣', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٣٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'t1': 5, 'h1': 12, 'h2': 20},
      promptAr:
          'إذا استهلكت آلة ٥ ساعات عند قدرة ١٢، فكم ساعة عند قدرة ٢٠ لنفس العمل؟',
      explanationAr: 'عكسي: ٥×١٢ = س×٢٠ ⇒ س = ٣.',
      choices: const <_Choice>[
        _Choice(label: '٣', tag: 'OK'),
        _Choice(label: '٨٫٣٣', tag: 'خ_قرار_طردي_بدل_عكسي'),
        _Choice(label: '١٫٦٧', tag: 'خ_تبديل_تبادلي_ومباشر'),
        _Choice(label: '٦٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _unitsGovernance(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'hours_minutes',
      'difference_request',
      'inside_outside',
      'meters_cm',
      'liters_ml',
      'speed_mix',
    ]);

    if (template == 'hours_minutes') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 2, 'b': 90},
        promptAr: 'آلة تستهلك ٢ لتر في ٩٠ دقيقة. كم تستهلك في ٣ ساعات؟',
        explanationAr: '٣ ساعات = ١٨٠ دقيقة ثم التناسب يعطي ٤ لترات.',
        choices: const <_Choice>[
          _Choice(label: '٤', tag: 'OK'),
          _Choice(label: '٠٫٠٦٧', tag: 'خ_عدم_توحيد_الوحدة'),
          _Choice(label: '٦', tag: 'خ_التباس_داخل_وخارج'),
          _Choice(label: '٢', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'difference_request') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'old': 120, 'next': 180},
        promptAr:
            'معدل ١٢٠ كلمة في ٦ دقائق. في ٩ دقائق يصبح ١٨٠ كلمة. كم الفرق بين القيمتين؟',
        explanationAr: 'الفرق بين ١٨٠ و١٢٠ هو ٦٠.',
        choices: const <_Choice>[
          _Choice(label: '٦٠', tag: 'OK'),
          _Choice(label: '١٨٠', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '٣٠', tag: 'خ_التباس_داخل_وخارج'),
          _Choice(label: '١', tag: 'خ_عدم_توحيد_الوحدة'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'inside_outside') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'rate': 15, 'inside': 4, 'outside': 3},
        promptAr:
            'يضخ صنبور ١٥ لترا في الدقيقة. يعمل ٤ دقائق داخل الدورة و٣ دورات. كم المجموع؟',
        explanationAr:
            'داخل المعدل ٤ دقائق، ثم نضرب بعدد الدورات: ١٥×٤×٣ = ١٨٠.',
        choices: const <_Choice>[
          _Choice(label: '١٨٠', tag: 'OK'),
          _Choice(label: '٤٥', tag: 'خ_التباس_داخل_وخارج'),
          _Choice(label: '٦٠', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '٢٫٢٥', tag: 'خ_عدم_توحيد_الوحدة'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'meters_cm') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 3, 'b': 120},
        promptAr: '٣ م تقابل ١٢٠ سم في نموذج رسم. كم سم يقابل ٥ م؟',
        explanationAr: 'حوّل كل شيء لسم أو م أولا، الناتج ٢٠٠ سم.',
        choices: const <_Choice>[
          _Choice(label: '٢٠٠', tag: 'OK'),
          _Choice(label: '٢', tag: 'خ_عدم_توحيد_الوحدة'),
          _Choice(label: '١٥٠', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٨٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'liters_ml') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 500, 'b': 2, 'c': 5},
        promptAr: '٥٠٠ مل تكفي كوبين. كم مل تكفي ٥ أكواب؟',
        explanationAr: 'طردي بعد توحيد الملليلتر: الناتج ١٢٥٠ مل.',
        choices: const <_Choice>[
          _Choice(label: '١٬٢٥٠', tag: 'OK'),
          _Choice(label: '٢٫٥', tag: 'خ_عدم_توحيد_الوحدة'),
          _Choice(label: '٢٥٠', tag: 'خ_عكس_النسبة'),
          _Choice(label: '١٬٠٠٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'speed': 60,
        'time_h': 2,
        'ask_mode': 'difference',
      },
      promptAr:
          'سيارة بسرعة ٦٠ كم في الساعة لمدة ساعتين. ما الفرق بين المسافة المقطوعة و٩٠ كم؟',
      explanationAr: 'المسافة ١٢٠ كم والفرق مع ٩٠ هو ٣٠.',
      choices: const <_Choice>[
        _Choice(label: '٣٠', tag: 'OK'),
        _Choice(label: '١٢٠', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
        _Choice(label: '٦٠', tag: 'خ_التباس_داخل_وخارج'),
        _Choice(label: '٢', tag: 'خ_عدم_توحيد_الوحدة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _fractionsDecimalsPercent(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'frac_reciprocal',
      'frac_rate',
      'decimal_mul',
      'decimal_prop',
      'percent_prop',
      'percent_of_hundred',
    ]);

    if (template == 'frac_reciprocal') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 3, 'b': 4, 'total': 18},
        promptAr: 'إذا كان ٣⁄٤ من كمية يساوي ١٨، فما الكمية؟',
        explanationAr: 'نقسم ١٨ على ٣⁄٤ أي نضرب في ٤⁄٣ فنحصل على ٢٤.',
        choices: const <_Choice>[
          _Choice(label: '٢٤', tag: 'OK'),
          _Choice(label: '١٣٫٥', tag: 'خ_نسيان_مقلوب_الكسر'),
          _Choice(label: '٧٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '١٨', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'frac_rate') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'rate': '٢⁄٥', 'base': 25},
        promptAr: 'معدل النجاح ٢⁄٥ من الصف. إذا الصف ٢٥ طالبا فكم الناجحون؟',
        explanationAr: 'نحسب ٢⁄٥ × ٢٥ = ١٠.',
        choices: const <_Choice>[
          _Choice(label: '١٠', tag: 'OK'),
          _Choice(label: '٦٢٫٥', tag: 'خ_نسيان_مقلوب_الكسر'),
          _Choice(label: '١٢٫٥', tag: 'خ_خطأ_الفاصلة_العشرية'),
          _Choice(label: '٤٠', tag: 'خ_تعامل_خاطئ_مع_٪'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'decimal_mul') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 7.5, 'b': 4},
        promptAr: 'إذا كان ٧٫٥ لتر لكل عبوة، فكم لترا في ٤ عبوات؟',
        explanationAr: '٧٫٥ × ٤ = ٣٠.',
        choices: const <_Choice>[
          _Choice(label: '٣٠', tag: 'OK'),
          _Choice(label: '٣', tag: 'خ_خطأ_الفاصلة_العشرية'),
          _Choice(label: '١١٫٥', tag: 'خ_تبديل_تبادلي_ومباشر'),
          _Choice(label: '٠٫٣', tag: 'خ_تعامل_خاطئ_مع_٪'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'decimal_prop') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 2.5, 'b': 10, 'c': 4},
        promptAr: '٢٫٥ كغ تقابل ١٠ وحدات. كم وحدة تقابل ٤ كغ؟',
        explanationAr: 'طردي: ١٠ × ٤ ÷ ٢٫٥ = ١٦.',
        choices: const <_Choice>[
          _Choice(label: '١٦', tag: 'OK'),
          _Choice(label: '٦٫٢٥', tag: 'خ_عكس_النسبة'),
          _Choice(label: '٤٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '١٫٦', tag: 'خ_خطأ_الفاصلة_العشرية'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'percent_prop') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'pct': 25, 'base': 80},
        promptAr: '٢٥٪ من عدد يساوي ٢٠. ما العدد؟',
        explanationAr: '٢٥٪ = ٢٥⁄١٠٠، إذن العدد = ٢٠ × ١٠٠ ÷ ٢٥ = ٨٠.',
        choices: const <_Choice>[
          _Choice(label: '٨٠', tag: 'OK'),
          _Choice(label: '٥', tag: 'خ_تعامل_خاطئ_مع_٪'),
          _Choice(label: '٥٠٠', tag: 'خ_نسيان_القسمة_على_المرتبط_بس'),
          _Choice(label: '٢٠', tag: 'خ_نسيان_مقلوب_الكسر'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'pct': 12.5, 'base': 64},
      promptAr: '١٢٫٥٪ من ٦٤ تساوي كم؟',
      explanationAr: '١٢٫٥٪ = ١⁄٨، والناتج ٨.',
      choices: const <_Choice>[
        _Choice(label: '٨', tag: 'OK'),
        _Choice(label: '٠٫٨', tag: 'خ_خطأ_الفاصلة_العشرية'),
        _Choice(label: '٨٠٠', tag: 'خ_تعامل_خاطئ_مع_٪'),
        _Choice(label: '٥١٢', tag: 'خ_نسيان_مقلوب_الكسر'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _maxWholeFloor(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'boxes',
      'full_days',
      'full_trips',
      'complete_rows',
      'full_tables',
      'full_batches',
    ]);

    if (template == 'boxes') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'total': 420, 'per': 31},
        promptAr:
            'إذا كانت الصناديق تحمل ٣١ قطعة لكل صندوق ولدينا ٤٢٠ قطعة، فما أكبر عدد صناديق مكتمل؟',
        explanationAr: '٤٢٠ ÷ ٣١ = ١٣٫٥٤، الأكبر المكتمل ١٣.',
        choices: const <_Choice>[
          _Choice(label: '١٣', tag: 'OK'),
          _Choice(label: '١٤', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
          _Choice(label: '١٣٫٥٤', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '١٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'full_days') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'hours': 110, 'per_day': 8},
        promptAr:
            'مشروع يحتاج ١١٠ ساعات، والعمل اليومي ٨ ساعات. ما أكبر عدد أيام مكتمل؟',
        explanationAr: '١١٠ ÷ ٨ = ١٣٫٧٥، إذن أكبر عدد مكتمل ١٣.',
        choices: const <_Choice>[
          _Choice(label: '١٣', tag: 'OK'),
          _Choice(label: '١٤', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
          _Choice(label: '١٣٫٧٥', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '٨', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'full_trips') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'total': 980, 'per_trip': 72},
        promptAr:
            'شاحنة تنقل ٧٢ كغ في الرحلة ولدينا ٩٨٠ كغ. ما أكبر عدد رحلات مكتمل؟',
        explanationAr: '٩٨٠ ÷ ٧٢ = ١٣٫٦١، الأكبر المكتمل ١٣.',
        choices: const <_Choice>[
          _Choice(label: '١٣', tag: 'OK'),
          _Choice(label: '١٤', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
          _Choice(label: '١٣٫٦١', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '١٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'complete_rows') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'students': 57, 'per_row': 4},
        promptAr: 'صف فيه ٥٧ طالبا، كل صف فرعي ٤ طلاب. ما أكبر عدد صفوف مكتمل؟',
        explanationAr: '٥٧ ÷ ٤ = ١٤٫٢٥، الأكبر المكتمل ١٤.',
        choices: const <_Choice>[
          _Choice(label: '١٤', tag: 'OK'),
          _Choice(label: '١٥', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
          _Choice(label: '١٤٫٢٥', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '١٣', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'full_tables') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'guests': 199, 'per_table': 15},
        promptAr: 'قاعة فيها ١٩٩ ضيفا، كل طاولة ١٥. ما أكبر عدد طاولات مكتمل؟',
        explanationAr: '١٩٩ ÷ ١٥ = ١٣٫٢٧، الأكبر المكتمل ١٣.',
        choices: const <_Choice>[
          _Choice(label: '١٣', tag: 'OK'),
          _Choice(label: '١٤', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
          _Choice(label: '١٣٫٢٧', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
          _Choice(label: '١٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'total': 500, 'per_batch': 38},
      promptAr:
          'ورشة تنتج ٣٨ قطعة في الدفعة ولدينا ٥٠٠ قطعة. ما أكبر عدد دفعات مكتمل؟',
      explanationAr: '٥٠٠ ÷ ٣٨ = ١٣٫١٦، الأكبر المكتمل ١٣.',
      choices: const <_Choice>[
        _Choice(label: '١٣', tag: 'OK'),
        _Choice(label: '١٤', tag: 'خ_تقريب_لأعلى_بدل_أكبر_عدد'),
        _Choice(label: '١٣٫١٦', tag: 'خ_قراءة_المطلوب_قيمة_بدل_فرق'),
        _Choice(label: '١٢', tag: 'خ_تبديل_تبادلي_ومباشر'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _compoundThree(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'workers_days_output',
      'machines_hours_liters',
      'teams_days_tasks',
      'workers_hours_units',
      'trucks_days_tons',
      'printers_hours_pages',
    ]);

    if (template == 'workers_days_output') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'w1': 8,
          'd1': 6,
          'o1': 480,
          'w2': 12,
          'd2': 5,
        },
        promptAr:
            '٨ عمال في ٦ أيام ينتجون ٤٨٠ قطعة. كم ينتج ١٢ عاملا في ٥ أيام؟',
        explanationAr:
            'الإنتاج يتناسب طرديا مع العمال والأيام: ٤٨٠ × ١٢⁄٨ × ٥⁄٦ = ٦٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٦٠٠', tag: 'OK'),
          _Choice(label: '٣٢٠', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
          _Choice(label: '٥٤٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: '٤٠٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'machines_hours_liters') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'm1': 4,
          'h1': 3,
          'l1': 240,
          'm2': 5,
          'h2': 4,
        },
        promptAr:
            '٤ آلات تعمل ٣ ساعات فتنتج ٢٤٠ لترا. كم ينتج ٥ آلات في ٤ ساعات؟',
        explanationAr: 'طردي مع الآلات والساعات: ٢٤٠ × ٥⁄٤ × ٤⁄٣ = ٤٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٤٠٠', tag: 'OK'),
          _Choice(label: '١٤٤', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
          _Choice(label: '٣٢٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: '٣٠٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'teams_days_tasks') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          't1': 3,
          'd1': 10,
          'o1': 150,
          't2': 5,
          'd2': 8,
        },
        promptAr:
            '٣ فرق في ١٠ أيام تنجز ١٥٠ مهمة. كم مهمة لعدد ٥ فرق في ٨ أيام؟',
        explanationAr: 'الإنتاج = ١٥٠ × ٥⁄٣ × ٨⁄١٠ = ٢٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٠٠', tag: 'OK'),
          _Choice(label: '٩٠', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
          _Choice(label: '٢٥٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: '١٦٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'workers_hours_units') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'w1': 6,
          'h1': 7,
          'o1': 420,
          'w2': 10,
          'h2': 5,
        },
        promptAr:
            '٦ عمال يعملون ٧ ساعات فينتجون ٤٢٠ وحدة. كم ينتج ١٠ عمال خلال ٥ ساعات؟',
        explanationAr: '٤٢٠ × ١٠⁄٦ × ٥⁄٧ = ٥٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٥٠٠', tag: 'OK'),
          _Choice(label: '٢٥٢', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
          _Choice(label: '٧٠٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: '٣٦٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'trucks_days_tons') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'tr1': 5,
          'd1': 4,
          'o1': 300,
          'tr2': 3,
          'd2': 6,
        },
        promptAr: '٥ شاحنات في ٤ أيام تنقل ٣٠٠ طن. كم تنقل ٣ شاحنات في ٦ أيام؟',
        explanationAr: '٣٠٠ × ٣⁄٥ × ٦⁄٤ = ٢٧٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٧٠', tag: 'OK'),
          _Choice(label: '١٥٠', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
          _Choice(label: '٣٦٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
          _Choice(label: '٢٤٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
        ],
        difficulty: 8,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'p1': 2,
        'h1': 5,
        'o1': 900,
        'p2': 3,
        'h2': 4,
      },
      promptAr:
          'طباعتان خلال ٥ ساعات تنتجان ٩٠٠ صفحة. كم صفحة لعدد ٣ طابعات خلال ٤ ساعات؟',
      explanationAr: '٩٠٠ × ٣⁄٢ × ٤⁄٥ = ١٠٨٠.',
      choices: const <_Choice>[
        _Choice(label: '١٬٠٨٠', tag: 'OK'),
        _Choice(label: '٦٠٠', tag: 'خ_مركب_موضع_الإنتاج_خطأ'),
        _Choice(label: '١٬٣٥٠', tag: 'خ_قرار_مركب_بدل_ثنائي'),
        _Choice(label: '٩٦٠', tag: 'خ_تبديل_تبادلي_ومباشر'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _ratioParts(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'total_to_part',
      'to_all',
      'difference_parts',
      'three_parts',
      'girls_boys',
      'money_ratio',
    ]);

    if (template == 'total_to_part') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'ratio': '٢:٣', 'total': 50},
        promptAr: 'نسبة أحمد إلى خالد ٢ إلى ٣ ومجموعهما ٥٠. كم نصيب خالد؟',
        explanationAr: 'مجموع الأجزاء ٥، قيمة الجزء ١٠، نصيب خالد ٣٠.',
        choices: const <_Choice>[
          _Choice(label: '٣٠', tag: 'OK'),
          _Choice(label: '٢٠', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
          _Choice(label: '١٠', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
          _Choice(label: '٥', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'to_all') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'ratio': '١:٤', 'all': 100},
        promptAr: 'نسبة المصروف إلى الجميع هي ١ إلى ٤ والجميع ١٠٠. كم المصروف؟',
        explanationAr: 'المصروف جزء واحد من أربعة أجزاء، أي ٢٥.',
        choices: const <_Choice>[
          _Choice(label: '٢٥', tag: 'OK'),
          _Choice(label: '٤٠', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
          _Choice(label: '٢٠', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
          _Choice(label: '٧٥', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'difference_parts') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'ratio': '٣:٥', 'diff': 24},
        promptAr: 'نسبة عمر إلى علي ٣ إلى ٥ والفرق بينهما ٢٤. كم عمر الأكبر؟',
        explanationAr: 'فرق الأجزاء ٢، قيمة الجزء ١٢، الأكبر ٥ أجزاء = ٦٠.',
        choices: const <_Choice>[
          _Choice(label: '٦٠', tag: 'OK'),
          _Choice(label: '٣٦', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
          _Choice(label: '١٢', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
          _Choice(label: '٤٨', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'three_parts') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'ratio': '٢:٣:٥', 'total': 200},
        promptAr: 'نسبة أ إلى ب إلى ج هي ٢ إلى ٣ إلى ٥ ومجموعهم ٢٠٠. كم ج؟',
        explanationAr: 'المجموع ١٠ أجزاء، قيمة الجزء ٢٠، إذن ج = ١٠٠.',
        choices: const <_Choice>[
          _Choice(label: '١٠٠', tag: 'OK'),
          _Choice(label: '٦٠', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
          _Choice(label: '٢٠', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
          _Choice(label: '٤٠', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'girls_boys') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'ratio': '٤:٥', 'total': 81},
        promptAr: 'نسبة البنات إلى البنين ٤ إلى ٥ والمجموع ٨١. كم عدد البنين؟',
        explanationAr: 'مجموع الأجزاء ٩، قيمة الجزء ٩، البنون ٥ أجزاء = ٤٥.',
        choices: const <_Choice>[
          _Choice(label: '٤٥', tag: 'OK'),
          _Choice(label: '٣٦', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
          _Choice(label: '٩', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
          _Choice(label: '١', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'ratio': '٧:٩', 'diff': 30},
      promptAr: 'نسبة مبلغين ٧ إلى ٩ والفرق بينهما ٣٠. كم المبلغ الأصغر؟',
      explanationAr: 'فرق الأجزاء ٢، قيمة الجزء ١٥، الأصغر ٧ أجزاء = ١٠٥.',
      choices: const <_Choice>[
        _Choice(label: '١٠٥', tag: 'OK'),
        _Choice(label: '١٣٥', tag: 'خ_أجزاء_ضرب_عدد_أجزاء_خطأ'),
        _Choice(label: '١٥', tag: 'خ_أجزاء_نسيان_مجموع_الأجزاء'),
        _Choice(label: '٣٠', tag: 'خ_فرق_الأجزاء_بدل_قيمتها'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _capacitySubstitution(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'elev_20_24_15',
      'elev_18_30_10',
      'elev_16_20_12',
      'elev_25_35_20',
      'elev_12_18_9',
      'elev_30_45_24',
    ]);

    if (template == 'elev_20_24_15') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'men_full': 20,
          'kids_full': 24,
          'men_now': 15,
        },
        promptAr:
            'سعة مصعد: ٢٠ رجل = ٢٤ طفل. إذا كان فيه ١٥ رجلا فقط، فكم طفلا يساويهم في نفس السعة؟',
        explanationAr:
            'الرجل الواحد = ٢٤⁄٢٠ طفل = ١٫٢ طفل، إذن ١٥ رجل = ١٨ طفلا.',
        choices: const <_Choice>[
          _Choice(label: '١٨', tag: 'OK'),
          _Choice(label: '٩', tag: 'خ_سعة_استبدال_جزء_خطأ'),
          _Choice(label: '٢٩', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
          _Choice(label: '١٥', tag: 'خ_عكس_النسبة'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'elev_18_30_10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'men_full': 18,
          'kids_full': 30,
          'men_now': 10,
        },
        promptAr: '١٨ رجل = ٣٠ طفل. كم طفل يعادل ١٠ رجال؟',
        explanationAr: 'النسبة ٣٠⁄١٨، إذن ١٠ رجال يعادلون ١٦٫٦٧ طفلا.',
        choices: const <_Choice>[
          _Choice(label: '١٦٫٦٧', tag: 'OK'),
          _Choice(label: '٦', tag: 'خ_سعة_استبدال_جزء_خطأ'),
          _Choice(label: '٢٢', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
          _Choice(label: '١٠', tag: 'خ_عكس_النسبة'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'elev_16_20_12') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'men_full': 16,
          'kids_full': 20,
          'men_now': 12,
        },
        promptAr: '١٦ رجل = ٢٠ طفل. ما مكافئ ١٢ رجلا بعدد الأطفال؟',
        explanationAr: 'كل رجل = ٢٠⁄١٦ طفل، والمكافئ ١٥ طفلا.',
        choices: const <_Choice>[
          _Choice(label: '١٥', tag: 'OK'),
          _Choice(label: '٩٫٦', tag: 'خ_سعة_استبدال_جزء_خطأ'),
          _Choice(label: '٢٤', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
          _Choice(label: '١٢', tag: 'خ_عكس_النسبة'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'elev_25_35_20') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'men_full': 25,
          'kids_full': 35,
          'men_now': 20,
        },
        promptAr: '٢٥ رجل = ٣٥ طفل. كم طفل مكافئ لـ ٢٠ رجلا؟',
        explanationAr: 'النسبة ٣٥⁄٢٥ = ١٫٤، إذن ٢٠ رجل = ٢٨ طفل.',
        choices: const <_Choice>[
          _Choice(label: '٢٨', tag: 'OK'),
          _Choice(label: '١٤', tag: 'خ_سعة_استبدال_جزء_خطأ'),
          _Choice(label: '٤٣', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
          _Choice(label: '٢٠', tag: 'خ_عكس_النسبة'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'elev_12_18_9') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'men_full': 12,
          'kids_full': 18,
          'men_now': 9,
        },
        promptAr: '١٢ رجل = ١٨ طفل. كم طفلا يعادل ٩ رجال؟',
        explanationAr: 'معامل التحويل ١٫٥، فيكون المكافئ ١٣٫٥ طفل.',
        choices: const <_Choice>[
          _Choice(label: '١٣٫٥', tag: 'OK'),
          _Choice(label: '٦', tag: 'خ_سعة_استبدال_جزء_خطأ'),
          _Choice(label: '٢٢٫٥', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
          _Choice(label: '٩', tag: 'خ_عكس_النسبة'),
        ],
        difficulty: 8,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'men_full': 30,
        'kids_full': 45,
        'men_now': 24,
      },
      promptAr: '٣٠ رجل = ٤٥ طفل. ما مكافئ ٢٤ رجلا بعدد الأطفال؟',
      explanationAr: 'المعامل ٤٥⁄٣٠ = ١٫٥، إذن ٢٤ رجل = ٣٦ طفل.',
      choices: const <_Choice>[
        _Choice(label: '٣٦', tag: 'OK'),
        _Choice(label: '١٦', tag: 'خ_سعة_استبدال_جزء_خطأ'),
        _Choice(label: '٥٤', tag: 'خ_سعة_زيادة_مضاعفة_خاطئة'),
        _Choice(label: '٢٤', tag: 'خ_عكس_النسبة'),
      ],
      difficulty: 8,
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
    final unique = _ensureChoices(choices);
    final shuffleRng = _seededRng(context, <Object>[templateId, 'shuffle']);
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
    if (raw.length != 4) {
      throw ArgumentError('عدد الخيارات ليس أربعة');
    }
    final used = <String>{};
    final out = <_Choice>[];
    for (var i = 0; i < raw.length; i++) {
      final c = raw[i];
      var label = c.label;
      var k = 1;
      while (used.contains(label)) {
        label = '${c.label} خيار ${i + k}';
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
        _rngHashInt(<Object>[
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        ids.length;
    return ids[index];
  }

  _SeededRng _seededRng(
    FoundationGenerationContext context,
    List<Object> suffixParts,
  ) {
    return _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        ...suffixParts,
      ]),
    );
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
    final raw = kMaaserProportionsRatiosReplayJsonByKey[key];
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
