import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_arithmetic_mean_replay.dart';

class MaaserArithmeticMeanEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserArithmeticMean';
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
      'mean_from_sum_count' => _meanFromSumCount(context),
      'sum_from_mean_count' => _sumFromMeanCount(context),
      'mean_with_unknown_one_var' => _meanWithUnknownOneVar(context),
      'mean_with_expressions_trap_n_is_value' => _meanWithExpressionsTrap(
        context,
      ),
      'mean_with_two_equations' => _meanWithTwoEquations(context),
      'consecutive_and_arithmetic_sequence_shortcuts' =>
        _consecutiveAndSequence(context),
      'mean_update_fixed_count_delta_rule' => _meanUpdateRule(context),
      'add_remove_element_change_count' => _addRemoveElement(context),
      'combined_groups_weighted_mean' => _combinedGroups(context),
      _ => _meanFromSumCount(context),
    };
  }

  FoundationGeneratedItem _meanFromSumCount(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'basic',
      'big',
      'cancel_zero',
    ]);
    final level = _tier(context);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'basic') {
      final map = level == 'سهل'
          ? const <String, int>{'sum': 48, 'n': 6}
          : level == 'متوسط'
          ? const <String, int>{'sum': 84, 'n': 7}
          : const <String, int>{'sum': 135, 'n': 9};
      final sum = map['sum']!;
      final n = map['n']!;
      final ans = sum ~/ n;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{'sum': sum, 'n': n, 'level': level},
        promptAr:
            'المجموع ${_fmtInt(sum)} وعدد القيم ${_fmtInt(n)}، ما الوسط الحسابي؟',
        explanationAr: explain(
          'متوسط مباشر',
          '${_fmtInt(sum)} ÷ ${_fmtInt(n)}',
          _fmtInt(ans),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(ans), tag: 'OK'),
          _Choice(label: _fmtInt(sum), tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: _fmtInt(sum * n), tag: 'خ_استخدم_الضرب_بدل_القسمة'),
          _Choice(label: _fmtDec(sum / (n + 1), 2), tag: 'خ_قسمة_على_عدد_خاطئ'),
        ],
        difficulty: 3,
      );
    }

    if (template == 'big') {
      final map = level == 'سهل'
          ? const <String, int>{'sum': 1200, 'n': 8}
          : level == 'متوسط'
          ? const <String, int>{'sum': 12600, 'n': 9}
          : const <String, int>{'sum': 42000, 'n': 12};
      final sum = map['sum']!;
      final n = map['n']!;
      final ans = sum ~/ n;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{'sum': sum, 'n': n, 'level': level},
        promptAr:
            'مجموع القيم ${_fmtInt(sum)} وعددها ${_fmtInt(n)}، احسب الوسط الحسابي؟',
        explanationAr: explain(
          'قسمة مباشرة',
          '${_fmtInt(sum)} ÷ ${_fmtInt(n)}',
          _fmtInt(ans),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(ans), tag: 'OK'),
          _Choice(label: _fmtInt(sum), tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: _fmtInt(sum * n), tag: 'خ_استخدم_الضرب_بدل_القسمة'),
          _Choice(
            label: _fmtInt((sum / (n - 1)).round()),
            tag: 'خ_قسمة_على_عدد_خاطئ',
          ),
        ],
        difficulty: 4,
      );
    }

    final map = level == 'سهل'
        ? const <String, int>{'sum': 45, 'n': 5}
        : level == 'متوسط'
        ? const <String, int>{'sum': 96, 'n': 8}
        : const <String, int>{'sum': 154, 'n': 11};
    final sum = map['sum']!;
    final n = map['n']!;
    final ans = sum / n;

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{'sum': sum, 'n': n, 'level': level},
      promptAr:
          'بعد إلغاء قيم موجبة وسالبة بقي المجموع ${_fmtInt(sum)} لعدد ${_fmtInt(n)} قيم، ما الوسط؟',
      explanationAr: explain(
        'المهم المجموع النهائي',
        '${_fmtInt(sum)} ÷ ${_fmtInt(n)}',
        _fmtDec(ans, 2),
      ),
      choices: <_Choice>[
        _Choice(label: _fmtDec(ans, 2), tag: 'OK'),
        _Choice(label: _fmtInt(sum), tag: 'خ_خلط_المتوسط_بالمجموع'),
        _Choice(label: _fmtInt(sum * n), tag: 'خ_استخدم_الضرب_بدل_القسمة'),
        _Choice(label: _fmtDec(sum / (n + 2), 2), tag: 'خ_قسمة_على_عدد_خاطئ'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _sumFromMeanCount(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'basic',
      'capacity',
      'commission_pct',
    ]);
    final level = _tier(context);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'basic') {
      final map = level == 'سهل'
          ? const <String, int>{'n': 7, 'mean': 9}
          : level == 'متوسط'
          ? const <String, int>{'n': 12, 'mean': 15}
          : const <String, int>{'n': 25, 'mean': 18};
      final n = map['n']!;
      final mean = map['mean']!;
      final sum = n * mean;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{'n': n, 'mean': mean, 'level': level},
        promptAr:
            'عدد القيم ${_fmtInt(n)} ووسطها ${_fmtInt(mean)}، فما المجموع؟',
        explanationAr: explain(
          'عكس القانون',
          '${_fmtInt(n)} × ${_fmtInt(mean)}',
          _fmtInt(sum),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(sum), tag: 'OK'),
          _Choice(
            label: _fmtDec(mean / n, 2),
            tag: 'خ_استخدم_القسمة_بدل_الضرب',
          ),
          _Choice(label: _fmtInt(mean), tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: _fmtInt(n + mean), tag: 'خ_تبسيط_جبري_خاطئ'),
        ],
        difficulty: 3,
      );
    }

    if (template == 'capacity') {
      final map = level == 'سهل'
          ? const <String, int>{'n': 20, 'mean': 35}
          : level == 'متوسط'
          ? const <String, int>{'n': 35, 'mean': 42}
          : const <String, int>{'n': 48, 'mean': 55};
      final n = map['n']!;
      final mean = map['mean']!;
      final sum = n * mean;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{'n': n, 'mean': mean, 'level': level},
        promptAr:
            'مخزن يسع ${_fmtInt(n)} صندوقا بمتوسط وزن ${_fmtInt(mean)} كغ للصندوق، ما مجموع الأوزان؟',
        explanationAr: explain(
          'سعة × متوسط',
          '${_fmtInt(n)} × ${_fmtInt(mean)}',
          _fmtInt(sum),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(sum), tag: 'OK'),
          _Choice(
            label: _fmtInt((mean / n).round()),
            tag: 'خ_استخدم_القسمة_بدل_الضرب',
          ),
          _Choice(label: _fmtInt(mean), tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: _fmtInt(n + mean), tag: 'خ_تبسيط_جبري_خاطئ'),
        ],
        difficulty: 4,
      );
    }

    final map = level == 'سهل'
        ? const <String, num>{'base': 2000, 'pct': 3}
        : level == 'متوسط'
        ? const <String, num>{'base': 3500, 'pct': 4}
        : const <String, num>{'base': 4800, 'pct': 2.5};
    final base = map['base']!;
    final pct = map['pct']!;
    final mean = (base * pct) / 100;
    final meanParam = mean == mean.roundToDouble() ? mean.toInt() : mean;
    const n = 10;
    final sum = mean * n;

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'base': base,
        'pct': pct,
        'mean': meanParam,
        'n': n,
        'level': level,
      },
      promptAr:
          'عمولة ${_fmtPct(pct, 2)} من قيمة ${_fmtInt(base)} لكل عملية، وعدد العمليات ${_fmtInt(n)}. ما مجموع العمولات؟',
      explanationAr: explain(
        'احسب العمولة ثم اضرب بالعدد',
        '${_fmtInt(n)} × ${_fmtDec(mean, 2)}',
        _fmtDec(sum, 2),
      ),
      choices: <_Choice>[
        _Choice(label: _fmtDec(sum, 2), tag: 'OK'),
        _Choice(
          label: _fmtDec((base * pct), 2),
          tag: 'خ_نسبة_مئوية_محسوبة_خطأ',
        ),
        _Choice(label: _fmtDec(mean / n, 2), tag: 'خ_استخدم_القسمة_بدل_الضرب'),
        _Choice(label: _fmtDec(mean, 2), tag: 'خ_خلط_المتوسط_بالمجموع'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _meanWithUnknownOneVar(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'missing_value',
      'missing_negative',
      'missing_with_sum',
    ]);
    final level = _tier(context);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'missing_value') {
      final map = level == 'سهل'
          ? const <String, int>{'n': 5, 'mean': 12, 'known': 46}
          : level == 'متوسط'
          ? const <String, int>{'n': 6, 'mean': 15, 'known': 71}
          : const <String, int>{'n': 8, 'mean': 18, 'known': 127};
      final n = map['n']!;
      final mean = map['mean']!;
      final known = map['known']!;
      final x = n * mean - known;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'n': n,
          'mean': mean,
          'known': known,
          'level': level,
        },
        promptAr:
            'وسط ${_fmtInt(n)} قيم هو ${_fmtInt(mean)}، ومجموع ${_fmtInt(n - 1)} منها يساوي ${_fmtInt(known)}. ما القيمة المجهولة؟',
        explanationAr: explain(
          'حوّل الوسط إلى مجموع',
          '${_fmtInt(n)} × ${_fmtInt(mean)} ثم − ${_fmtInt(known)}',
          _fmtInt(x),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(x), tag: 'OK'),
          _Choice(
            label: _fmtInt(known - n * mean),
            tag: 'خ_نقل_حد_بإشارة_خاطئة',
          ),
          _Choice(
            label: _fmtInt(((n * mean) / known).round()),
            tag: 'خ_استخدم_القسمة_بدل_الضرب',
          ),
          _Choice(label: _fmtInt(n * mean), tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'missing_negative') {
      final map = level == 'سهل'
          ? const <String, int>{'n': 4, 'mean': 7, 'known': 20}
          : level == 'متوسط'
          ? const <String, int>{'n': 5, 'mean': 9, 'known': 31}
          : const <String, int>{'n': 6, 'mean': 11, 'known': 50};
      final n = map['n']!;
      final mean = map['mean']!;
      final known = map['known']!;
      final x = n * mean - known;

      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'n': n,
          'mean': mean,
          'known': known,
          'level': level,
        },
        promptAr:
            'وسط ${_fmtInt(n)} قيم هو ${_fmtInt(mean)}، ومجموع القيم المعروفة ${_fmtInt(known)}. احسب المجهول؟',
        explanationAr: explain(
          'اجمع المطلوب الكلي ثم اطرح المعروف',
          '${_fmtInt(n)} × ${_fmtInt(mean)} − ${_fmtInt(known)}',
          _fmtInt(x),
        ),
        choices: <_Choice>[
          _Choice(label: _fmtInt(x), tag: 'OK'),
          _Choice(
            label: _fmtInt(known - n * mean),
            tag: 'خ_نقل_حد_بإشارة_خاطئة',
          ),
          _Choice(
            label: _fmtDec(known / n, 2),
            tag: 'خ_استخدم_القسمة_بدل_الضرب',
          ),
          _Choice(label: _fmtInt(known), tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 5,
      );
    }

    final map = level == 'سهل'
        ? const <String, int>{'n': 7, 'mean': 14, 'partial': 80}
        : level == 'متوسط'
        ? const <String, int>{'n': 9, 'mean': 16, 'partial': 118}
        : const <String, int>{'n': 10, 'mean': 19, 'partial': 161};
    final n = map['n']!;
    final mean = map['mean']!;
    final partial = map['partial']!;
    final x = n * mean - partial;

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'n': n,
        'mean': mean,
        'partial': partial,
        'level': level,
      },
      promptAr:
          'متوسط ${_fmtInt(n)} قيم يساوي ${_fmtInt(mean)}، وإذا حذفنا قيمة واحدة يصبح المجموع ${_fmtInt(partial)}. ما القيمة المحذوفة؟',
      explanationAr: explain(
        'المجموع الأصلي ثم الفرق',
        '${_fmtInt(n)} × ${_fmtInt(mean)} − ${_fmtInt(partial)}',
        _fmtInt(x),
      ),
      choices: <_Choice>[
        _Choice(label: _fmtInt(x), tag: 'OK'),
        _Choice(
          label: _fmtInt(partial - n * mean),
          tag: 'خ_نقل_حد_بإشارة_خاطئة',
        ),
        _Choice(
          label: _fmtDec(partial / n, 2),
          tag: 'خ_استخدم_القسمة_بدل_الضرب',
        ),
        _Choice(label: _fmtInt(partial), tag: 'خ_خلط_المتوسط_بالمجموع'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _meanWithExpressionsTrap(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'n_n2_n10',
      'n3_n5_n9',
      'linear_triplet',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'n_n2_n10') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'expr': 'ن ن+٢ ن+١٠'},
        promptAr: 'وسط القيم ن، ن+٢، ن+١٠ يساوي؟',
        explanationAr: explain(
          'اجمع الحدود ثم اقسم على ٣',
          '٣ن + ١٢ ثم ÷ ٣',
          'ن+٤',
        ),
        choices: const <_Choice>[
          _Choice(label: 'ن+٤', tag: 'OK'),
          _Choice(label: '٣ن+١٢', tag: 'خ_اعتبر_ن_عدد_القيم'),
          _Choice(label: 'ن+١٢', tag: 'خ_تبسيط_جبري_خاطئ'),
          _Choice(label: 'ن−٤', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'n3_n5_n9') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'expr': 'ن+٣ ن+٥ ن+٩'},
        promptAr: 'وسط القيم ن+٣، ن+٥، ن+٩ يساوي؟',
        explanationAr: explain('مجموع ثم قسمة', '٣ن + ١٧ ثم ÷ ٣', 'ن+٥٫٦٧'),
        choices: const <_Choice>[
          _Choice(label: 'ن+٥٫٦٧', tag: 'OK'),
          _Choice(label: 'ن+١٧', tag: 'خ_تبسيط_جبري_خاطئ'),
          _Choice(label: '٣ن+١٧', tag: 'خ_اعتبر_ن_عدد_القيم'),
          _Choice(label: 'ن−٥٫٦٧', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'expr': '٢ن ن+٦ ٣ن'},
      promptAr: 'وسط القيم ٢ن، ن+٦، ٣ن يساوي ٢٤. ما قيمة ن؟',
      explanationAr: explain(
        'كو ن معادلة متوسط',
        '(٢ن + ن+٦ + ٣ن) ÷ ٣ = ٢٤',
        'ن=١١',
      ),
      choices: const <_Choice>[
        _Choice(label: '١١', tag: 'OK'),
        _Choice(label: '٣', tag: 'خ_اعتبر_ن_عدد_القيم'),
        _Choice(label: '٩', tag: 'خ_تبسيط_جبري_خاطئ'),
        _Choice(label: '−١١', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _meanWithTwoEquations(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'mean_and_diff',
      'mean_and_sum',
      'mean_pair_order',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'mean_and_diff') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'mean': 18, 'diff': 6},
        promptAr: 'متوسط أ وب هو ١٨، ومع أ−ب = ٦. ما أ؟',
        explanationAr: explain(
          'من المتوسط نجد المجموع',
          'أ + ب = ٣٦ ثم مع الفرق ٦',
          'أ=٢١',
        ),
        choices: const <_Choice>[
          _Choice(label: '٢١', tag: 'OK'),
          _Choice(label: '١٥', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
          _Choice(label: '٣٦', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '١٨', tag: 'خ_تبسيط_جبري_خاطئ'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'mean_and_sum') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'mean3': 14, 'c': 20, 'mean2': 11},
        promptAr: 'متوسط أ وب وج يساوي ١٤، وإذا ج = ٢٠ فما متوسط أ وب؟',
        explanationAr: explain(
          'نحسب مجموع الثلاثة ثم نطرح ج',
          'المجموع ٤٢ ثم أ+ب=٢٢',
          'متوسط أ وب = ١١',
        ),
        choices: const <_Choice>[
          _Choice(label: '١١', tag: 'OK'),
          _Choice(label: '٢٢', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '٧', tag: 'خ_قسمة_على_عدد_خاطئ'),
          _Choice(label: '١٤', tag: 'خ_تبسيط_جبري_خاطئ'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'mean': 13, 'diff': 4, 'order': 'أ أكبر'},
      promptAr: 'متوسط أ وب = ١٣ ومع أ أكبر من ب بمقدار ٤. ما ب؟',
      explanationAr: explain(
        'المجموع ٢٦ ومع فرق ٤',
        'ب = (٢٦ − ٤) ÷ ٢',
        'ب=١١',
      ),
      choices: const <_Choice>[
        _Choice(label: '١١', tag: 'OK'),
        _Choice(label: '١٥', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        _Choice(label: '٢٢', tag: 'خ_خلط_المتوسط_بالمجموع'),
        _Choice(label: '٩', tag: 'خ_تبسيط_جبري_خاطئ'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _consecutiveAndSequence(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'odd_consecutive',
      'even_consecutive',
      'arith_first_last',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'odd_consecutive') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'first': 9, 'count': 5},
        promptAr: 'ما وسط الأعداد المتتالية ٩، ١٠، ١١، ١٢، ١٣؟',
        explanationAr: explain('عدد فردي', 'الوسط هو الحد الأوسط مباشرة', '١١'),
        choices: const <_Choice>[
          _Choice(label: '١١', tag: 'OK'),
          _Choice(label: '١٠', tag: 'خ_فخ_متتالية_غير_مطابقة'),
          _Choice(label: '١٢', tag: 'خ_وسط_زوجي_مفهوم_خاطئ'),
          _Choice(label: '٥٥', tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'even_consecutive') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'first': 14, 'count': 6},
        promptAr: 'ما وسط الأعداد المتتالية من ١٤ إلى ١٩؟',
        explanationAr: explain(
          'عدد زوجي',
          'متوسط الحدين الأوسطين ١٦ و١٧',
          '١٦٫٥',
        ),
        choices: const <_Choice>[
          _Choice(label: '١٦٫٥', tag: 'OK'),
          _Choice(label: '١٦', tag: 'خ_وسط_زوجي_مفهوم_خاطئ'),
          _Choice(label: '١٧', tag: 'خ_وسط_زوجي_مفهوم_خاطئ'),
          _Choice(label: '٩٩', tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'first': 7, 'last': 25},
      promptAr: 'متتالية حسابية أولها ٧ وآخرها ٢٥. ما وسطها الحسابي؟',
      explanationAr: explain(
        'اختصار المتتالية',
        '(${_fmtInt(7)} + ${_fmtInt(25)}) ÷ ٢',
        '١٦',
      ),
      choices: const <_Choice>[
        _Choice(label: '١٦', tag: 'OK'),
        _Choice(label: '٣٢', tag: 'خ_استخدم_الضرب_بدل_القسمة'),
        _Choice(label: '٩', tag: 'خ_فخ_متتالية_غير_مطابقة'),
        _Choice(label: '١٥', tag: 'خ_وسط_زوجي_مفهوم_خاطئ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _meanUpdateRule(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'delta_up',
      'delta_down',
      'reverse_delta',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'delta_up') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'n': 8, 'delta': 24},
        promptAr: 'مجموعة من ٨ قيم، زادت قيمة واحدة بمقدار ٢٤. كم يزيد الوسط؟',
        explanationAr: explain('قاعدة التغير', '٢٤ ÷ ٨', '٣'),
        choices: const <_Choice>[
          _Choice(label: '٣', tag: 'OK'),
          _Choice(label: '٢٤', tag: 'خ_قاعدة_التغير_بدون_قسمة'),
          _Choice(label: '٠٫٣', tag: 'خ_قسمة_على_عدد_خاطئ'),
          _Choice(label: '−٣', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'delta_down') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'n': 10, 'delta': -30},
        promptAr:
            'مجموعة من ١٠ قيم، انخفضت قيمة واحدة بمقدار ٣٠. كم يتغير الوسط؟',
        explanationAr: explain('فرق الوسطين', '−٣٠ ÷ ١٠', '−٣'),
        choices: const <_Choice>[
          _Choice(label: '−٣', tag: 'OK'),
          _Choice(label: '−٣٠', tag: 'خ_قاعدة_التغير_بدون_قسمة'),
          _Choice(label: '٣', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
          _Choice(label: '−٠٫٣', tag: 'خ_قسمة_على_عدد_خاطئ'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'n': 12, 'mean_shift': 2.5},
      promptAr:
          'في ١٢ قيمة زاد الوسط بمقدار ٢٫٥ بعد تعديل قيمة واحدة. كم مقدار تعديل هذه القيمة؟',
      explanationAr: explain('اعكس القاعدة', '٢٫٥ × ١٢', '٣٠'),
      choices: const <_Choice>[
        _Choice(label: '٣٠', tag: 'OK'),
        _Choice(label: '٢٫٥', tag: 'خ_قاعدة_التغير_بدون_قسمة'),
        _Choice(label: '٠٫٢١', tag: 'خ_استخدم_القسمة_بدل_الضرب'),
        _Choice(label: '−٣٠', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _addRemoveElement(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'add_one_find_n',
      'remove_one_find_n',
      'add_value_new_mean',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'add_one_find_n') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'old_mean': 14,
          'add': 20,
          'new_mean': 14.5,
        },
        promptAr:
            'متوسط مجموعة كان ١٤. بعد إضافة قيمة ٢٠ صار المتوسط ١٤٫٥. كم كان عدد القيم قبل الإضافة؟',
        explanationAr: explain(
          'قبل وبعد الإضافة',
          '١٤ن + ٢٠ = ١٤٫٥(ن+١)',
          'ن=١١',
        ),
        choices: const <_Choice>[
          _Choice(label: '١١', tag: 'OK'),
          _Choice(label: '١٢', tag: 'خ_قبل_بعد_الإضافة_مقلوب'),
          _Choice(label: '٤٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '٩', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'remove_one_find_n') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'old_mean': 18,
          'remove': 30,
          'new_mean': 17.5,
        },
        promptAr:
            'متوسط مجموعة ١٨. بعد حذف قيمة ٣٠ صار المتوسط ١٧٫٥. كم كان عدد القيم قبل الحذف؟',
        explanationAr: explain(
          'معادلة حذف عنصر',
          '١٨ن − ٣٠ = ١٧٫٥(ن−١)',
          'ن=٥',
        ),
        choices: const <_Choice>[
          _Choice(label: '٥', tag: 'OK'),
          _Choice(label: '٤', tag: 'خ_قبل_بعد_الإضافة_مقلوب'),
          _Choice(label: '١٧٫٥', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '٧', tag: 'خ_نقل_حد_بإشارة_خاطئة'),
        ],
        difficulty: 8,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'old_mean': 12, 'n': 9, 'add': 30},
      promptAr: 'مجموعة من ٩ قيم متوسطها ١٢، أضفنا قيمة ٣٠. ما المتوسط الجديد؟',
      explanationAr: explain(
        'مجموع قديم ثم جديد',
        'المجموع القديم ١٠٨ ثم +٣٠ وقسمة على ١٠',
        '١٣٫٨',
      ),
      choices: const <_Choice>[
        _Choice(label: '١٣٫٨', tag: 'OK'),
        _Choice(label: '١٥٫٣٣', tag: 'خ_قبل_بعد_الإضافة_مقلوب'),
        _Choice(label: '٣٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
        _Choice(label: '١٢', tag: 'خ_قاعدة_التغير_بدون_قسمة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _combinedGroups(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'six_four',
      'school_ab',
      'three_groups',
    ]);

    String explain(String decision, String exec, String out) {
      return 'القرار السريع: $decision، التنفيذ: $exec، الناتج: $out؟';
    }

    if (template == 'six_four') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'n1': 6, 'm1': 10, 'n2': 4, 'm2': 20},
        promptAr: '٦ أعداد متوسطها ١٠ و٤ أعداد متوسطها ٢٠. ما المتوسط الكلي؟',
        explanationAr: explain(
          'متوسط مرجح',
          'المجموع ٦٠ + ٨٠ = ١٤٠ ثم ÷١٠',
          '١٤',
        ),
        choices: const <_Choice>[
          _Choice(label: '١٤', tag: 'OK'),
          _Choice(label: '١٥', tag: 'خ_متوسط_مرجح_قسمة_خاطئة'),
          _Choice(label: '٣٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '١٤٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'school_ab') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'n1': 40, 'm1': 72, 'n2': 60, 'm2': 84},
        promptAr:
            'مدرستان: الأولى ٤٠ طالبا بمتوسط ٧٢، والثانية ٦٠ طالبا بمتوسط ٨٤. ما المتوسط العام؟',
        explanationAr: explain(
          'اجمع المجاميع ثم اقسم على الكل',
          '٧٬٩٢٠ ÷ ١٠٠',
          '٧٩٫٢',
        ),
        choices: const <_Choice>[
          _Choice(label: '٧٩٫٢', tag: 'OK'),
          _Choice(label: '٧٨', tag: 'خ_متوسط_مرجح_قسمة_خاطئة'),
          _Choice(label: '١٥٦', tag: 'خ_خلط_المتوسط_بالمجموع'),
          _Choice(label: '٧٩٢٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
        ],
        difficulty: 8,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'n1': 10,
        'm1': 12,
        'n2': 15,
        'm2': 18,
        'n3': 5,
        'm3': 30,
      },
      promptAr:
          'ثلاث مجموعات: ١٠ بوسط ١٢، و١٥ بوسط ١٨، و٥ بوسط ٣٠. ما الوسط العام؟',
      explanationAr: explain(
        'متوسط مرجح متعدد',
        'المجموع ٥٤٠ ÷ العدد ٣٠',
        '١٨',
      ),
      choices: const <_Choice>[
        _Choice(label: '١٨', tag: 'OK'),
        _Choice(label: '٢٠', tag: 'خ_متوسط_مرجح_قسمة_خاطئة'),
        _Choice(label: '٦٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
        _Choice(label: '٥٤٠', tag: 'خ_خلط_المتوسط_بالمجموع'),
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
    if (raw.length != 4) throw ArgumentError('عدد الخيارات ليس أربعة');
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

  String _tier(FoundationGenerationContext context) {
    final i =
        _rngHashInt(<Object>[
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tier',
        ]) %
        3;
    return i == 0 ? 'سهل' : (i == 1 ? 'متوسط' : 'صعب');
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

  int _pow10(int p) {
    var out = 1;
    for (var i = 0; i < p; i++) {
      out *= 10;
    }
    return out;
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserArithmeticMeanReplayJsonByKey[key];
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
