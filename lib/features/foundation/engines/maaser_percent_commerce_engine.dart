import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_percent_commerce_replay.dart';

class MaaserPercentCommerceEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserPercentCommerce';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }

    return switch (context.axisId) {
      'pct_change' => _pctChange(context),
      'pct_forward' => _pctForward(context),
      'pct_reverse' => _pctReverse(context),
      'profit_loss' => _profitLoss(context),
      'bundles_weights' => _bundlesWeights(context),
      'compound' => _compound(context),
      'compare_traps' => _compareTraps(context),
      _ => _pctChange(context),
    };
  }

  FoundationGeneratedItem _pctChange(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'pc_625_650',
      'pc_50_35',
      'pc_rugs',
      'pc_80_100',
      'pc_120_90',
      'pc_baskets',
    ]);

    if (template == 'pc_625_650') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'old': 625, 'next': 650},
        promptAr: 'من ٦٢٥ إلى ٦٥٠، ما نسبة الزيادة؟',
        explanationAr: 'الفرق ٢٥ وعلى الأصل ٦٢٥ فينتج ٤٪.',
        choices: const <_Choice>[
          _Choice(label: '٤٪', tag: 'OK'),
          _Choice(label: '٣٫٨٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: '٢٥٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: 'نقص ٤٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'pc_50_35') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'old': 50, 'next': 35},
        promptAr: 'من ٥٠ إلى ٣٥، ما نسبة النقص؟',
        explanationAr: 'الفرق ١٥ وعلى الأصل ٥٠ فيكون النقص ٣٠٪.',
        choices: const <_Choice>[
          _Choice(label: '٣٠٪', tag: 'OK'),
          _Choice(label: '٤٢٫٨٦٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: '١٥٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: 'زيادة ٣٠٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'pc_rugs') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'each': 500, 'second_discount': 20},
        promptAr:
            'سجادتان سعر كل واحدة ٥٠٠، والثانية عليها خصم ٢٠٪. ما نسبة النقص في الإجمالي؟',
        explanationAr: 'الإجمالي قبل الخصم ١٠٠٠ وبعده ٩٠٠ فالنقص ١٠٪.',
        choices: const <_Choice>[
          _Choice(label: '١٠٪', tag: 'OK'),
          _Choice(label: '٢٠٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '١١٫١١٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: '٢٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pc_80_100') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'old': 80, 'next': 100},
        promptAr: 'زاد سعر سلعة من ٨٠ إلى ١٠٠. ما نسبة الزيادة؟',
        explanationAr: 'الزيادة ٢٠ وعلى الأصل ٨٠ إذن ٢٥٪.',
        choices: const <_Choice>[
          _Choice(label: '٢٥٪', tag: 'OK'),
          _Choice(label: '٢٠٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٢٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: 'نقص ٢٥٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pc_120_90') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'old': 120, 'next': 90},
        promptAr: 'انخفض السعر من ١٢٠ إلى ٩٠. ما نسبة النقص؟',
        explanationAr: 'النقص ٣٠ وعلى الأصل ١٢٠ فينتج ٢٥٪.',
        choices: const <_Choice>[
          _Choice(label: '٢٥٪', tag: 'OK'),
          _Choice(label: '٣٣٫٣٣٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: '٣٠٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: 'زيادة ٢٥٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'old_total': 500, 'next_total': 490},
      promptAr: 'سلتان: الإجمالي كان ٥٠٠ ثم صار ٤٩٠. ما نسبة النقص؟',
      explanationAr: 'النقص ١٠ وعلى الأصل ٥٠٠ فيكون ٢٪.',
      choices: const <_Choice>[
        _Choice(label: '٢٪', tag: 'OK'),
        _Choice(label: '٢٫٠٤٪', tag: 'خ_مقام_خاطئ_الجديد'),
        _Choice(label: '١٠٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        _Choice(label: 'زيادة ٢٪', tag: 'خ_قلب_اتجاه_التغير'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _pctForward(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'pf_200_30',
      'pf_pens',
      'pf_discount_amount',
      'pf_125_20',
      'pf_350_12',
      'pf_pay_75',
    ]);

    if (template == 'pf_200_30') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 200, 'pct': 30},
        promptAr: 'تكلفة ٢٠٠ مع زيادة ٣٠٪، ما القيمة بعد الزيادة؟',
        explanationAr: 'القيمة النهائية = ٢٠٠ × ١٣٠⁄١٠٠ = ٢٦٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٦٠', tag: 'OK'),
          _Choice(label: '٢٣٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '٦٠٠٠', tag: 'خ_نسيان_القسمة_على_١٠٠'),
          _Choice(label: '٢٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'pf_pens') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'qty': 15, 'unit': 2, 'discount': 10},
        promptAr:
            '١٥ قلم سعر القلم ٢، مع خصم ١٠٪ على المجموع. كم المبلغ المدفوع؟',
        explanationAr: 'المجموع ٣٠ وبعد خصم ١٠٪ ندفع ٩٠٪ أي ٢٧.',
        choices: const <_Choice>[
          _Choice(label: '٢٧', tag: 'OK'),
          _Choice(label: '٣', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '٢٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '٣٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pf_discount_amount') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 400, 'discount': 15},
        promptAr: 'سعر ٤٠٠ بخصم ١٥٪، ما مقدار الخصم؟',
        explanationAr: 'قيمة الخصم = ٤٠٠ × ١٥⁄١٠٠ = ٦٠.',
        choices: const <_Choice>[
          _Choice(label: '٦٠', tag: 'OK'),
          _Choice(label: '٣٤٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '٦٠٠٠', tag: 'خ_نسيان_القسمة_على_١٠٠'),
          _Choice(label: '١٥', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pf_125_20') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 125, 'discount': 20},
        promptAr: 'سعر ١٢٥ مع خصم ٢٠٪، ما السعر بعد الخصم؟',
        explanationAr: 'ندفع ٨٠٪ من السعر فيكون ١٠٠.',
        choices: const <_Choice>[
          _Choice(label: '١٠٠', tag: 'OK'),
          _Choice(label: '٢٥', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '١٢٥', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '١٠٥', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pf_350_12') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 350, 'pct': 12},
        promptAr: 'سعر ٣٥٠ زاد ١٢٪، ما مقدار الزيادة فقط؟',
        explanationAr: 'مقدار الزيادة = ٣٥٠ × ١٢⁄١٠٠ = ٤٢.',
        choices: const <_Choice>[
          _Choice(label: '٤٢', tag: 'OK'),
          _Choice(label: '٣٩٢', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '١٢', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٤٫٢', tag: 'خ_نسيان_القسمة_على_١٠٠'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'base': 800, 'paid_pct': 75},
      promptAr: 'دفع زبون ٧٥٪ من ٨٠٠، كم دفع؟',
      explanationAr: 'المبلغ المدفوع = ٨٠٠ × ٧٥⁄١٠٠ = ٦٠٠.',
      choices: const <_Choice>[
        _Choice(label: '٦٠٠', tag: 'OK'),
        _Choice(label: '٢٠٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
        _Choice(label: '٧٥', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        _Choice(label: '٨٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _pctReverse(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'pr_3600_90',
      'pr_1600_20',
      'pr_2400_15',
      'pr_after_discount',
      'pr_after_increase',
      'pr_discount_value',
    ]);

    if (template == 'pr_3600_90') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'known': 3600, 'pct': 90},
        promptAr: '٣٦٠٠ تمثل ٩٠٪ من السعر الأصلي. كم السعر الأصلي؟',
        explanationAr: 'الأصل = ٣٦٠٠ × ١٠٠ ÷ ٩٠ = ٤٠٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٤٠٠٠', tag: 'OK'),
          _Choice(label: '٣٢٤٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
          _Choice(label: '٣٦٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '٤٦٠٠', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pr_1600_20') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'discount_value': 1600,
          'discount_pct': 20,
        },
        promptAr: '١٦٠٠ تمثل قيمة خصم ٢٠٪. كم السعر الأصلي؟',
        explanationAr: 'إذا ٢٠٪ = ١٦٠٠ فالأصل = ١٦٠٠ × ١٠٠ ÷ ٢٠ = ٨٠٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٨٠٠٠', tag: 'OK'),
          _Choice(label: '٦٤٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '٢٠٠٠', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٩٦٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pr_2400_15') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'saving': 2400, 'saving_pct': 15},
        promptAr: 'ادخار ٢٤٠٠ يمثل ١٥٪ من الأصل. كم الأصل؟',
        explanationAr: 'الأصل = ٢٤٠٠ × ١٠٠ ÷ ١٥ = ١٦٠٠٠.',
        choices: const <_Choice>[
          _Choice(label: '١٦٬٠٠٠', tag: 'OK'),
          _Choice(label: '٣٦٠٠', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '١٣٬٦٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '١٨٬٤٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'pr_after_discount') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'final': 900, 'paid_pct': 75},
        promptAr: 'بعد خصم ٢٥٪ أصبح السعر ٩٠٠. كم السعر الأصلي؟',
        explanationAr:
            '٩٠٠ تمثل ٧٥٪ من الأصل، لذا الأصل = ٩٠٠ × ١٠٠ ÷ ٧٥ = ١٢٠٠.',
        choices: const <_Choice>[
          _Choice(label: '١٢٠٠', tag: 'OK'),
          _Choice(label: '٩٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '١١٢٥', tag: 'خ_تقريب_مضلل'),
          _Choice(label: '٢٢٥', tag: 'خ_خلط_النسبة_مع_القيمة'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pr_after_increase') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'final': 3600, 'pct': 20},
        promptAr: 'بعد زيادة ٢٠٪ صار السعر ٣٦٠٠. كم الأصل؟',
        explanationAr: '٣٦٠٠ تمثل ١٢٠٪ من الأصل، فنقسم على ١٢٠٪.',
        choices: const <_Choice>[
          _Choice(label: '٣٠٠٠', tag: 'OK'),
          _Choice(label: '٣٦٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
          _Choice(label: '٢٨٨٠', tag: 'خ_نسبة_على_سعر_بيع'),
          _Choice(label: '٧٢٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'discount_value': 450,
        'discount_pct': 30,
      },
      promptAr: 'خصم بقيمة ٤٥٠ يمثل ٣٠٪ من السعر. كم السعر الأصلي؟',
      explanationAr: 'الأصل = ٤٥٠ × ١٠٠ ÷ ٣٠ = ١٥٠٠.',
      choices: const <_Choice>[
        _Choice(label: '١٥٠٠', tag: 'OK'),
        _Choice(label: '١٠٥٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
        _Choice(label: '١٩٥٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
        _Choice(label: '٣٠', tag: 'خ_نسيان_الضرب_في_١٠٠'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _profitLoss(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'pl_2000_10',
      'pl_3600_125',
      'pl_20_to_5',
      'pl_loss_15',
      'pl_rate_1500_1800',
      'pl_denominator_trap',
    ]);

    if (template == 'pl_2000_10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'cost': 2000, 'profit_pct': 10},
        promptAr: 'بضاعة كلفت ٢٠٠٠ وربحها ١٠٪. كم سعر البيع؟',
        explanationAr: 'سعر البيع = ٢٠٠٠ × ١١٠⁄١٠٠ = ٢٢٠٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٢٠٠', tag: 'OK'),
          _Choice(label: '٢١٠٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
          _Choice(label: '٢٠٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
          _Choice(label: '٢٠٠', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pl_3600_125') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'sell': 3600, 'sell_pct_of_cost': 125},
        promptAr: 'سعر البيع ٣٦٠٠ ويمثل ١٢٥٪ من سعر الشراء. كم سعر الشراء؟',
        explanationAr: 'الشراء = ٣٦٠٠ × ١٠٠ ÷ ١٢٥ = ٢٨٨٠.',
        choices: const <_Choice>[
          _Choice(label: '٢٨٨٠', tag: 'OK'),
          _Choice(label: '٣٦٠٠', tag: 'خ_١٠٠_بدل_١٠٠_زائد_نسبة'),
          _Choice(label: '٤٥٠٠', tag: 'خ_نسبة_على_سعر_بيع'),
          _Choice(label: '٢٤٠٠', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'pl_20_to_5') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'old_profit_pct': 20,
          'new_profit_pct': 5,
        },
        promptAr: 'ربح تاجر انخفض من ٢٠٪ إلى ٥٪. ما نسبة النقص في الربح؟',
        explanationAr: 'النقص في النسبة = ١٥ من أصل ٢٠ أي ٧٥٪.',
        choices: const <_Choice>[
          _Choice(label: '٧٥٪', tag: 'OK'),
          _Choice(label: '١٥٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٢٥٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: 'زيادة ٧٥٪', tag: 'خ_خلط_ربح_وخسارة'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'pl_loss_15') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'cost': 1000, 'loss_pct': 15},
        promptAr: 'سعر الشراء ١٠٠٠ والخسارة ١٥٪. كم سعر البيع؟',
        explanationAr: 'الخسارة تعني دفع ٨٥٪ من الشراء فيكون البيع ٨٥٠.',
        choices: const <_Choice>[
          _Choice(label: '٨٥٠', tag: 'OK'),
          _Choice(label: '١١٥٠', tag: 'خ_خلط_ربح_وخسارة'),
          _Choice(label: '١٠٠٠', tag: 'خ_١٠٠_بدل_١٠٠_ناقص_نسبة'),
          _Choice(label: '١٥٠', tag: 'خ_خلط_النسبة_مع_القيمة'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pl_rate_1500_1800') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'cost': 1500, 'sell': 1800},
        promptAr: 'اشترى بـ ١٥٠٠ وباع بـ ١٨٠٠. ما نسبة الربح؟',
        explanationAr: 'الربح ٣٠٠ ونسبته على الشراء ٣٠٠ ÷ ١٥٠٠ = ٢٠٪.',
        choices: const <_Choice>[
          _Choice(label: '٢٠٪', tag: 'OK'),
          _Choice(label: '١٦٫٦٧٪', tag: 'خ_نسبة_على_سعر_بيع'),
          _Choice(label: '٣٠٠٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٥٪', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'cost': 100, 'sell': 80},
      promptAr: 'اشترى بـ ١٠٠ وباع بـ ٨٠. نسبة الخسارة تساوي؟',
      explanationAr: 'الخسارة ٢٠ وعلى الشراء ١٠٠ فيكون ٢٠٪.',
      choices: const <_Choice>[
        _Choice(label: '٢٠٪', tag: 'OK'),
        _Choice(label: '٢٥٪', tag: 'خ_نسبة_على_سعر_بيع'),
        _Choice(label: '٨٠٪', tag: 'خ_خلط_ربح_وخسارة'),
        _Choice(label: '٢٠', tag: 'خ_نسيان_الضرب_في_١٠٠'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _bundlesWeights(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'bw_tickets',
      'bw_dresses',
      'bw_phones',
      'bw_family',
      'bw_three_items',
      'bw_weighted_prices',
    ]);

    if (template == 'bw_tickets') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'adults': 2,
          'kids': 3,
          'kids_paid_pct': 50,
        },
        promptAr:
            'تذاكر: أب وأم و٣ أطفال، والطفل يدفع ٥٠٪ من التذكرة. كم نسبة ما د فع من الإجمالي الكامل؟',
        explanationAr:
            'من أصل ٥ تذاكر كاملة، المدفوع = ٢ + ٣×٠٫٥ = ٣٫٥ أي ٧٠٪.',
        choices: const <_Choice>[
          _Choice(label: '٧٠٪', tag: 'OK'),
          _Choice(label: '٥٠٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '٨٣٫٣٣٪', tag: 'خ_مقام_خاطئ_الجديد'),
          _Choice(label: '٣٫٥٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'bw_dresses') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'pcts': '١٠٠ و٧٥ و٥٠'},
        promptAr:
            '٣ فساتين متساوية السعر بنسب دفع ١٠٠٪ و٧٥٪ و٥٠٪. ما نسبة الدفع من إجمالي السعر الكامل؟',
        explanationAr: 'المتوسط الموزون للمدفوع = ٧٥٪.',
        choices: const <_Choice>[
          _Choice(label: '٧٥٪', tag: 'OK'),
          _Choice(label: '٥٠٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '٢٢٥٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: '٦٦٫٦٧٪', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'bw_phones') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'first_discount': 10,
          'second_discount': 20,
        },
        promptAr:
            'جوالان متساويا السعر: الأول خصم ١٠٪ والثاني خصم ٢٠٪. ما نسبة ما د فع من إجمالي السعرين؟',
        explanationAr:
            'نسبة الدفع = ٩٠٪ + ٨٠٪ على سعرين متساويين، أي ٨٥٪ من الإجمالي.',
        choices: const <_Choice>[
          _Choice(label: '٨٥٪', tag: 'OK'),
          _Choice(label: '٧٠٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '٩٠٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: '٨٠٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'bw_family') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'adults': 2,
          'teens': 1,
          'teen_paid': 75,
        },
        promptAr:
            'أسرة: ٢ كبار و١ فتى يدفع ٧٥٪ من سعر الكبير. كم نسبة المدفوع من إجمالي ٣ تذاكر كاملة؟',
        explanationAr: 'المدفوع = ٢ + ٠٫٧٥ = ٢٫٧٥ من ٣ أي ٩١٫٦٧٪.',
        choices: const <_Choice>[
          _Choice(label: '٩١٫٦٧٪', tag: 'OK'),
          _Choice(label: '٧٥٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '٢٫٧٥٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
          _Choice(label: '٨٫٣٣٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'bw_three_items') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'paid': '١٠٠ و١٠٠ و٥٠'},
        promptAr:
            'ثلاث قطع متساوية: نسب الدفع ١٠٠٪ و١٠٠٪ و٥٠٪. ما نسبة الدفع من الإجمالي الكامل؟',
        explanationAr: 'المجموع ٢٫٥ من ٣ فيكون ٨٣٫٣٣٪.',
        choices: const <_Choice>[
          _Choice(label: '٨٣٫٣٣٪', tag: 'OK'),
          _Choice(label: '٥٠٪', tag: 'خ_تجميع_نسب_مدفوعة'),
          _Choice(label: '٢٥٠٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: '١٦٫٦٧٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 8,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'p1': 1200,
        'd1': 25,
        'p2': 800,
        'd2': 10,
      },
      promptAr:
          'جوال أول ١٢٠٠ بخصم ٢٥٪ وجوال ثان ٨٠٠ بخصم ١٠٪. ما نسبة ما د فع من إجمالي السعرين؟',
      explanationAr: 'المدفوع ٩٠٠ + ٧٢٠ = ١٦٢٠ من أصل ٢٠٠٠ أي ٨١٪.',
      choices: const <_Choice>[
        _Choice(label: '٨١٪', tag: 'OK'),
        _Choice(label: '٦٥٪', tag: 'خ_تجميع_نسب_مدفوعة'),
        _Choice(label: '١٩٪', tag: 'خ_مقارنة_خصم_بدل_نهائي'),
        _Choice(label: '٨٥٪', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _compound(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'cp_20_5',
      'cp_minus10_plus10',
      'cp_3years_10',
      'cp_50_minus25',
      'cp_minus10_minus10',
      'cp_minus20_minus20',
    ]);

    if (template == 'cp_20_5') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': 20, 'b': 5},
        promptAr: 'نسبة التغير المكافئة لزيادة ٢٠٪ ثم ٥٪ تساوي؟',
        explanationAr: 'العامل الكلي ١٫٢ × ١٫٠٥ = ١٫٢٦ أي زيادة ٢٦٪.',
        choices: const <_Choice>[
          _Choice(label: 'زيادة ٢٦٪', tag: 'OK'),
          _Choice(label: 'زيادة ٢٥٪', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: 'زيادة ٢٤٪', tag: 'خ_إشارة_الحد_التربيعي'),
          _Choice(label: 'نقص ٢٦٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'cp_minus10_plus10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': -10, 'b': 10},
        promptAr: 'خصم ١٠٪ ثم زيادة ١٠٪ يعطي محصلة؟',
        explanationAr: 'العامل ٠٫٩ × ١٫١ = ٠٫٩٩ أي نقص ١٪.',
        choices: const <_Choice>[
          _Choice(label: 'نقص ١٪', tag: 'OK'),
          _Choice(label: '٠٪', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: 'زيادة ١٪', tag: 'خ_إشارة_الحد_التربيعي'),
          _Choice(label: 'نقص ١٠٪', tag: 'خ_خلط_النسبة_مع_القيمة'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'cp_3years_10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'yearly': 10, 'years': 3},
        promptAr: 'نمو سنوي ١٠٪ لمدة ٣ سنوات. ما نسبة الزيادة الكلية؟',
        explanationAr: 'العامل ١٫١ × ١٫١ × ١٫١ = ١٫٣٣١ أي زيادة ٣٣٫١٪.',
        choices: const <_Choice>[
          _Choice(label: 'زيادة ٣٣٫١٪', tag: 'OK'),
          _Choice(label: 'زيادة ٣٠٪', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: 'زيادة ٣١٪', tag: 'خ_إشارة_الحد_التربيعي'),
          _Choice(label: 'زيادة ٣٫٣١٪', tag: 'خ_نسيان_الضرب_في_١٠٠'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'cp_50_minus25') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'up': 50, 'down': 25},
        promptAr: 'زيادة ٥٠٪ ثم نقص ٢٥٪ تعطي محصلة؟',
        explanationAr: 'العامل ١٫٥ × ٠٫٧٥ = ١٫١٢٥ أي زيادة ١٢٫٥٪.',
        choices: const <_Choice>[
          _Choice(label: 'زيادة ١٢٫٥٪', tag: 'OK'),
          _Choice(label: 'زيادة ٢٥٪', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: '٠٪', tag: 'خ_إشارة_الحد_التربيعي'),
          _Choice(label: 'نقص ١٢٫٥٪', tag: 'خ_قلب_اتجاه_التغير'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'cp_minus10_minus10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'a': -10, 'b': -10},
        promptAr: 'خصم ١٠٪ ثم خصم ١٠٪، ما نسبة النقص الكلية؟',
        explanationAr: 'العامل ٠٫٩ × ٠٫٩ = ٠٫٨١ أي نقص ١٩٪.',
        choices: const <_Choice>[
          _Choice(label: '١٩٪', tag: 'OK'),
          _Choice(label: '٢٠٪', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: '١٨٪', tag: 'خ_إشارة_الحد_التربيعي'),
          _Choice(label: '٨١٪', tag: 'خ_خلط_النسبة_مع_القيمة'),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'a': -20, 'b': -20},
      promptAr: 'خصمان متتاليان كل منهما ٢٠٪، ما نسبة النقص المكافئة؟',
      explanationAr: 'العامل ٠٫٨ × ٠٫٨ = ٠٫٦٤ أي نقص ٣٦٪.',
      choices: const <_Choice>[
        _Choice(label: '٣٦٪', tag: 'OK'),
        _Choice(label: '٤٠٪', tag: 'خ_جمع_بدون_مركب'),
        _Choice(label: '٣٢٪', tag: 'خ_إشارة_الحد_التربيعي'),
        _Choice(label: '٦٤٪', tag: 'خ_خلط_النسبة_مع_القيمة'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _compareTraps(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'ct_final_10_10_vs_20',
      'ct_discount_10_10_vs_20',
      'ct_final_pct_then_amount',
      'ct_discount_pct_then_amount',
      'ct_final_plus',
      'ct_discount_plus',
    ]);

    if (template == 'ct_final_10_10_vs_20') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 100},
        promptAr: 'أيهما أكبر كسعر نهائي: خصم ١٠٪ ثم ١٠٪ أم خصم ٢٠٪ مرة واحدة؟',
        explanationAr: 'من ١٠٠: الأولى ٨١ والثانية ٨٠، إذن الأولى أكبر.',
        choices: const <_Choice>[
          _Choice(label: 'الحالة الأولى أكبر', tag: 'OK'),
          _Choice(label: 'الحالة الثانية أكبر', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: 'متساويتان', tag: 'خ_مقارنة_خصم_بدل_نهائي'),
          _Choice(label: 'لا يمكن المقارنة', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'ct_discount_10_10_vs_20') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 100},
        promptAr: 'أيهما أكبر كمقدار خصم: خصم ١٠٪ ثم ١٠٪ أم خصم ٢٠٪ مرة واحدة؟',
        explanationAr: 'الخصم الكلي للأولى ١٩ وللثانية ٢٠، إذن الثانية أكبر.',
        choices: const <_Choice>[
          _Choice(label: 'الحالة الثانية أكبر', tag: 'OK'),
          _Choice(label: 'الحالة الأولى أكبر', tag: 'خ_مقارنة_نهائي_بدل_خصم'),
          _Choice(label: 'متساويتان', tag: 'خ_جمع_بدون_مركب'),
          _Choice(label: 'لا يمكن المقارنة', tag: 'خ_تقريب_مضلل'),
        ],
        difficulty: 8,
      );
    }

    if (template == 'ct_final_pct_then_amount') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 2000},
        promptAr:
            'قارن السعر النهائي: خصم ٢٠٪ ثم خصم ٢٠٠ مقابل خصم ٢٠٠ ثم خصم ٢٠٪.',
        explanationAr: 'من ٢٠٠٠: الأولى ١٤٠٠ والثانية ١٤٤٠، إذن الأولى أقل.',
        choices: const <_Choice>[
          _Choice(label: 'الأولى أقل', tag: 'OK'),
          _Choice(label: 'الثانية أقل', tag: 'خ_ترتيب_خصم_ومبلغ'),
          _Choice(label: 'متساويتان', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: 'الأولى أكبر', tag: 'خ_مقارنة_خاطئة_ناتج'),
        ],
        difficulty: 9,
      );
    }

    if (template == 'ct_discount_pct_then_amount') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 2000},
        promptAr:
            'قارن مقدار الخصم: خصم ٢٠٪ ثم خصم ٢٠٠ مقابل خصم ٢٠٠ ثم خصم ٢٠٪.',
        explanationAr:
            'الخصم في الأولى ٦٠٠ وفي الثانية ٥٦٠، إذن الأولى أكبر خصما.',
        choices: const <_Choice>[
          _Choice(label: 'الأولى أكبر', tag: 'OK'),
          _Choice(label: 'الثانية أكبر', tag: 'خ_ترتيب_خصم_ومبلغ'),
          _Choice(label: 'متساويتان', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: 'الثانية أقل', tag: 'خ_مقارنة_خاطئة_ناتج'),
        ],
        difficulty: 9,
      );
    }

    if (template == 'ct_final_plus') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'base': 1000},
        promptAr:
            'أي سعر نهائي أكبر: زيادة ١٠٪ ثم إضافة ٢٠٠ أم إضافة ٢٠٠ ثم زيادة ١٠٪؟',
        explanationAr: 'الأولى ١٣٠٠ والثانية ١٣٢٠، إذن الثانية أكبر.',
        choices: const <_Choice>[
          _Choice(label: 'الثانية أكبر', tag: 'OK'),
          _Choice(label: 'الأولى أكبر', tag: 'خ_ترتيب_خصم_ومبلغ'),
          _Choice(label: 'متساويتان', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
          _Choice(label: 'الأولى أقل', tag: 'خ_مقارنة_خاطئة_ناتج'),
        ],
        difficulty: 9,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'base': 1000},
      promptAr:
          'أي مقدار زيادة أكبر: زيادة ١٠٪ ثم إضافة ٢٠٠ أم إضافة ٢٠٠ ثم زيادة ١٠٪؟',
      explanationAr: 'الزيادة في الأولى ٣٠٠ وفي الثانية ٣٢٠، إذن الثانية أكبر.',
      choices: const <_Choice>[
        _Choice(label: 'الثانية أكبر', tag: 'OK'),
        _Choice(label: 'الأولى أكبر', tag: 'خ_مقارنة_نهائي_بدل_خصم'),
        _Choice(label: 'متساويتان', tag: 'خ_افتراض_١٠٠_غير_صحيح'),
        _Choice(label: 'الأولى أقل', tag: 'خ_ترتيب_خصم_ومبلغ'),
      ],
      difficulty: 9,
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
    final raw = kMaaserPercentCommerceReplayJsonByKey[key];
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
