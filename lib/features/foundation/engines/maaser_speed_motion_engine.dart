import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_speed_motion_replay.dart';

class MaaserSpeedMotionEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserSpeedMotion';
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
      'unitsGovernance' => _unitsGovernance(context),
      'sdtCore' => _sdtCore(context),
      'timeOfDay' => _timeOfDay(context),
      'relativeMotion' => _relativeMotion(context),
      'catchUp' => _catchUp(context),
      'averageSpeed' => _averageSpeed(context),
      'wheelRotations' => _wheelRotations(context),
      'opsComparisons' => _opsComparisons(context),
      _ => _unitsGovernance(context),
    };
  }

  FoundationGeneratedItem _unitsGovernance(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'kmh_to_kmm',
      'kmh_to_ms',
      'distance_time_to_speed',
    ]);

    if (template == 'kmh_to_kmm') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'speed': 90},
        promptAr: 'حوّل ٩٠ كم في الساعة إلى كم في الدقيقة',
        explanationAr: 'نقسم على ٦٠ لأن الساعة ٦٠ دقيقة',
        choices: const [
          _Choice(label: '١٫٥ كم في الدقيقة', tag: 'OK'),
          _Choice(label: '٥٤٠٠ كم في الدقيقة', tag: 'خ_نسيان_٦٠'),
          _Choice(label: '١٥ كم في الدقيقة', tag: 'خ_اتجاه_تحويل_معكوس'),
          _Choice(label: '٠٫١٥ كم في الدقيقة', tag: 'خ_عدم_توحيد_الوحدات'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'kmh_to_ms') {
      final speed = context.seed % 2 == 0 ? 72 : 36;
      final correct = speed / 3.6;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'speed': speed},
        promptAr: 'حوّل ${_formatInt(speed)} كم في الساعة إلى م في الثانية',
        explanationAr: 'نقسم على ٣٫٦ أو نمر عبر كم في الدقيقة ثم م في الثانية',
        choices: [
          _Choice(
            label: '${_formatInt(correct.round())} م في الثانية',
            tag: 'OK',
          ),
          _Choice(
            label: '${_formatInt(speed * 1000)} م في الثانية',
            tag: 'خ_اتجاه_تحويل_معكوس',
          ),
          _Choice(
            label: '${_formatInt((speed / 60).round())} م في الثانية',
            tag: 'خ_نسيان_٦٠',
          ),
          _Choice(
            label: '${_formatInt(speed)} م في الثانية',
            tag: 'خ_عدم_توحيد_الوحدات',
          ),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'d': 400, 'tMin': 240},
      promptAr: 'قطع جسم ٤٠٠ كم في ٢٤٠ دقيقة، فما سرعته كم في الساعة؟',
      explanationAr: '٢٤٠ دقيقة تساوي ٤ ساعات ثم السرعة = المسافة ÷ الزمن',
      choices: const [
        _Choice(label: '١٠٠ كم في الساعة', tag: 'OK'),
        _Choice(label: '١٫٦٦ كم في الساعة', tag: 'خ_نسيان_٦٠'),
        _Choice(label: '٩٦٠٠٠ كم في الساعة', tag: 'خ_اتجاه_تحويل_معكوس'),
        _Choice(label: '٤٠٠ كم في الساعة', tag: 'خ_اختيار_قانون_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _sdtCore(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'time_from_dv',
      'distance_from_vt',
      'speed_from_dt',
    ]);

    if (template == 'time_from_dv') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'d': 100, 'v': 75},
        promptAr: 'سيارة قطعت ١٠٠ كم بسرعة ٧٥ كم في الساعة، كم الزمن بالدقائق؟',
        explanationAr: 'الزمن = المسافة ÷ السرعة ثم نحول الدقائق',
        choices: const [
          _Choice(label: '٨٠ دقيقة', tag: 'OK'),
          _Choice(label: '١ ساعة', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: '١٣٣٫٣٣ دقيقة', tag: 'خ_اختيار_قانون_خطأ'),
          _Choice(label: '٧٥ دقيقة', tag: 'خ_عدم_توحيد_الوحدات'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'distance_from_vt') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'v': 20, 't': 8},
        promptAr: 'جسم سرعته ٢٠ م في الثانية لمدة ٨ ثوان، كم قطع؟',
        explanationAr: 'المسافة = السرعة × الزمن',
        choices: const [
          _Choice(label: '١٦٠ م', tag: 'OK'),
          _Choice(label: '٢٫٥ م', tag: 'خ_اختيار_قانون_خطأ'),
          _Choice(label: '٢٨ م', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: '١٢ م', tag: 'خ_عدم_توحيد_الوحدات'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'d': 180, 't': 3},
      promptAr: 'جسم قطع ١٨٠ كم خلال ٣ ساعات، احسب السرعة',
      explanationAr: 'السرعة = المسافة ÷ الزمن',
      choices: const [
        _Choice(label: '٦٠ كم في الساعة', tag: 'OK'),
        _Choice(label: '٥٤٠ كم في الساعة', tag: 'خ_اختيار_قانون_خطأ'),
        _Choice(label: '١٨٣ كم في الساعة', tag: 'خ_تقريب_ممنوع'),
        _Choice(label: '١٨٠ كم في الساعة', tag: 'خ_عدم_توحيد_الوحدات'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _timeOfDay(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'decimal_time',
      'quarter_hour',
      'arrival_minus',
    ]);

    if (template == 'decimal_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'start': '٦:٠٠', 'dur': '٢٫٢٥'},
        promptAr: 'انطلق قطار عند ٦:٠٠ واستغرق ٢٫٢٥ ساعة. ما وقت الوصول؟',
        explanationAr: '٢٫٢٥ ساعة = ساعتان وربع ساعة أي ١٥ دقيقة',
        choices: const [
          _Choice(label: '٨:١٥', tag: 'OK'),
          _Choice(label: '٨:٢٥', tag: 'خ_خلط_٢٫٢٥_مع_٢:٢٥'),
          _Choice(label: '٨:٠٠', tag: 'خ_ربع_ساعة_ليست_١٥'),
          _Choice(label: '٧:٤٥', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'quarter_hour') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'كم دقيقة تساوي ربع ساعة؟',
        explanationAr: 'الربع يعني ١٥ من ٦٠',
        choices: const [
          _Choice(label: '١٥ دقيقة', tag: 'OK'),
          _Choice(label: '٢٥ دقيقة', tag: 'خ_ربع_ساعة_ليست_١٥'),
          _Choice(label: '٠٫٢٥ دقيقة', tag: 'خ_خلط_٢٫٢٥_مع_٢:٢٥'),
          _Choice(label: '٦٠ دقيقة', tag: 'خ_نسيان_٦٠'),
        ],
        difficulty: 3,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'وصلت حافلة ١٤:٣٠ بعد رحلة مدتها ٢ ساعة و١٥ دقيقة. متى انطلقت؟',
      explanationAr: 'نطرح المدة كاملة من وقت الوصول',
      choices: const [
        _Choice(label: '١٢:١٥', tag: 'OK'),
        _Choice(label: '١٢:٣٠', tag: 'خ_ربع_ساعة_ليست_١٥'),
        _Choice(label: '١٢:٠٥', tag: 'خ_خلط_٢٫٢٥_مع_٢:٢٥'),
        _Choice(label: '١٦:٤٥', tag: 'خ_اختيار_قانون_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _relativeMotion(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'same_dir',
      'opposite_meet',
      'rule_pick',
    ]);

    if (template == 'same_dir') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'v1': 90, 'v2': 75, 't': 7},
        promptAr:
            'سيارتان في نفس الاتجاه بسرعتي ٩٠ و٧٥ كم في الساعة لمدة ٧ ساعات. كم المسافة بينهما؟',
        explanationAr: 'في نفس الاتجاه نأخذ الفرق ثم نضرب في الزمن',
        choices: const [
          _Choice(label: '١٠٥ كم', tag: 'OK'),
          _Choice(label: '١١٥٥ كم', tag: 'خ_نفس_الاتجاه_جمع'),
          _Choice(label: '١٠٫٥ كم', tag: 'خ_عدم_توحيد_الوحدات'),
          _Choice(label: '١٥ كم', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'opposite_meet') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'v1': 100, 'v2': 110, 'd': 420},
        promptAr:
            'جسمان في عكس الاتجاه سرعتهما ١٠٠ و١١٠ كم في الساعة والمسافة بينهما ٤٢٠ كم. متى يلتقيان؟',
        explanationAr: 'في عكس الاتجاه نجمع السرعتين',
        choices: const [
          _Choice(label: '٢ ساعة', tag: 'OK'),
          _Choice(label: '٤٢ ساعة', tag: 'خ_عكس_الاتجاه_طرح'),
          _Choice(label: '٣٫٥ ساعة', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: '٢١٠ ساعة', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'في الحركة النسبية، متى نستخدم جمع السرعتين؟',
      explanationAr: 'الجمع يستخدم عندما يتحرك الجسمان باتجاهين متعاكسين',
      choices: const [
        _Choice(label: 'عند عكس الاتجاه', tag: 'OK'),
        _Choice(label: 'عند نفس الاتجاه', tag: 'خ_نفس_الاتجاه_جمع'),
        _Choice(label: 'لا نستخدم الجمع أبدا', tag: 'خ_اختيار_قانون_خطأ'),
        _Choice(label: 'المعطيات غير كافية', tag: 'خ_تقريب_ممنوع'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _catchUp(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'delay_second_start',
      'from_beginning',
      'head_start',
    ]);

    if (template == 'delay_second_start') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'سيارة أولى بسرعة ٩٠ كم في الساعة انطلقت أولا، وبعد ساعة انطلقت سيارة ثانية بسرعة ١٢٠ كم في الساعة. كم زمن اللحاق من انطلاق الثانية؟',
        explanationAr: 'المسافة الابتدائية ٩٠ ثم نقسم على فرق السرعة ٣٠',
        choices: const [
          _Choice(label: '٣ ساعات', tag: 'OK'),
          _Choice(label: '٤ ساعات', tag: 'خ_اعتبار_اللحاق_من_البداية'),
          _Choice(label: '٢ ساعات', tag: 'خ_اختيار_قانون_خطأ'),
          _Choice(label: '٣٠ ساعات', tag: 'خ_عدم_توحيد_الوحدات'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'from_beginning') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'في نفس الحالة السابقة، كم الزمن من بداية انطلاق الأولى حتى اللحاق؟',
        explanationAr: 'نضيف ساعة التأخير إلى زمن اللحاق من انطلاق الثانية',
        choices: const [
          _Choice(label: '٤ ساعات', tag: 'OK'),
          _Choice(label: '٣ ساعات', tag: 'خ_اعتبار_اللحاق_من_البداية'),
          _Choice(label: '٥ ساعات', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: '١٢٠ ساعة', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'مركبة بسرعة ٦٠ كم في الساعة متقدمة بمسافة ١٢٠ كم، وأخرى خلفها بسرعة ٩٠ كم في الساعة. كم زمن اللحاق؟',
      explanationAr: 'زمن اللحاق = المسافة المتقدمة ÷ فرق السرعة',
      choices: const [
        _Choice(label: '٤ ساعات', tag: 'OK'),
        _Choice(label: '٢ ساعات', tag: 'خ_اختيار_قانون_خطأ'),
        _Choice(label: '٣ ساعات', tag: 'خ_تقريب_ممنوع'),
        _Choice(label: '٦ ساعات', tag: 'خ_اعتبار_اللحاق_من_البداية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _averageSpeed(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'equal_distance',
      'sum_distance_time',
      'mean_trap',
    ]);

    if (template == 'equal_distance') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'v1': 110, 'v2': 90},
        promptAr:
            'لمسافتين متساويتين بسرعتين ١١٠ و٩٠ كم في الساعة، ما السرعة المتوسطة؟',
        explanationAr: 'للمسافتين المتساويتين نستخدم ٢×ع١×ع٢ ÷ (ع١ + ع٢)',
        choices: const [
          _Choice(label: '٩٩ كم في الساعة', tag: 'OK'),
          _Choice(label: '١٠٠ كم في الساعة', tag: 'خ_متوسط_حسابي'),
          _Choice(label: '٩٨ كم في الساعة', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: '٢٠٠ كم في الساعة', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'sum_distance_time') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'قطع جسم ١٢٠ كم في ساعتين ثم ١٢٠ كم في ٣ ساعات. ما السرعة المتوسطة؟',
        explanationAr: 'السرعة المتوسطة = مجموع المسافات ÷ مجموع الأزمنة',
        choices: const [
          _Choice(label: '٤٨ كم في الساعة', tag: 'OK'),
          _Choice(label: '٥٠ كم في الساعة', tag: 'خ_متوسط_حسابي'),
          _Choice(label: '٦٠ كم في الساعة', tag: 'خ_اختيار_قانون_خطأ'),
          _Choice(label: '٢٤ كم في الساعة', tag: 'خ_عدم_توحيد_الوحدات'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'عند اختلاف سرعتين، أي عبارة صحيحة غالبا؟',
      explanationAr: 'المتوسط الحسابي ليس السرعة المتوسطة إلا في حالات خاصة',
      choices: const [
        _Choice(
          label: 'المتوسط الحسابي أكبر من السرعة المتوسطة غالبا',
          tag: 'OK',
        ),
        _Choice(
          label: 'المتوسط الحسابي يساوي السرعة المتوسطة دائما',
          tag: 'خ_متوسط_حسابي',
        ),
        _Choice(
          label: 'السرعة المتوسطة لا تعتمد على الزمن',
          tag: 'خ_اختيار_قانون_خطأ',
        ),
        _Choice(label: 'المعطيات غير كافية', tag: 'خ_تقريب_ممنوع'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _wheelRotations(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'symbolic_pi',
      'radius_gate',
      'pi_consistency',
    ]);

    if (template == 'symbolic_pi') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'dCm': 60, 'n': 15},
        promptAr: 'عجلة قطرها ٦٠ سم تدور ١٥ لفة. ما المسافة بالمتر بدلالة ط؟',
        explanationAr:
            'نصف القطر ٣٠ سم، المسافة = ١٥ × ٢ × ط × ٣٠ = ٩٠٠ط سم = ٩ط م',
        choices: const [
          _Choice(label: '٩ط م', tag: 'OK'),
          _Choice(label: '١٨ط م', tag: 'خ_نسيان_نصف_القطر'),
          _Choice(label: '٩٠٠ط م', tag: 'خ_سم_إلى_م_منسي'),
          _Choice(label: '٩ × ٣٫١٤ م', tag: 'خ_ط_غير_متسق'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'radius_gate') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'عجلة نصف قطرها ٠٫٥ م تدور ١٠ لفات، ما المسافة باستخدام ط؟',
        explanationAr: 'المسافة = عدد اللفات × ٢ × ط × نق',
        choices: const [
          _Choice(label: '١٠ط م', tag: 'OK'),
          _Choice(label: '٥ط م', tag: 'خ_نسيان_نصف_القطر'),
          _Choice(label: '١٠٠ط م', tag: 'خ_سم_إلى_م_منسي'),
          _Choice(label: '٣١٫٤ م', tag: 'خ_ط_غير_متسق'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'إذا استعملت ٣٫١٤ بدل ط في مسألة واحدة، ما الشرط الصحيح؟',
      explanationAr: 'يلزم الثبات على نفس قيمة ط في كل خطوات نفس المسألة',
      choices: const [
        _Choice(label: 'أثبت نفس قيمة ط حتى النهاية', tag: 'OK'),
        _Choice(label: 'أبدل مرة بط ومرة ٣٫١٤', tag: 'خ_ط_غير_متسق'),
        _Choice(
          label: 'أحول سم إلى م بعد النتيجة النهائية فقط دائما',
          tag: 'خ_سم_إلى_م_منسي',
        ),
        _Choice(
          label: 'أتجاهل نصف القطر إذا كان القطر معلوما',
          tag: 'خ_نسيان_نصف_القطر',
        ),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _opsComparisons(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'cross_multiply',
      'no_approx_close',
      'direct_inverse',
    ]);

    if (template == 'cross_multiply') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'أي كسر أكبر: ٣٠⁄٧ أم ٤٠⁄٩ ؟',
        explanationAr: 'نقارن بالضرب التبادلي: ٣٠×٩ و٤٠×٧',
        choices: const [
          _Choice(label: 'الثاني أكبر', tag: 'OK'),
          _Choice(label: 'الأول أكبر', tag: 'خ_مقارنة_بدون_ضرب_تبادلي'),
          _Choice(label: 'متساويان', tag: 'خ_تقريب_ممنوع'),
          _Choice(label: 'المعطيات غير كافية', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'no_approx_close') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'عند قرب الخيارات في المقارنة، ما الإجراء الصحيح؟',
        explanationAr: 'عند القرب نمنع التقريب ونستخدم حسابا دقيقا',
        choices: const [
          _Choice(label: 'استخدم حسابا دقيقا بلا تقريب', tag: 'OK'),
          _Choice(label: 'قرّب مباشرة واختر الأقرب', tag: 'خ_تقريب_ممنوع'),
          _Choice(
            label: 'استعمل جمع الكسور فقط',
            tag: 'خ_مقارنة_بدون_ضرب_تبادلي',
          ),
          _Choice(label: 'المعطيات غير كافية', tag: 'خ_اختيار_قانون_خطأ'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'في التناسب الطردي، إذا تضاعف الزمن وبقيت السرعة ثابتة، ماذا يحدث للمسافة؟',
      explanationAr: 'في التناسب الطردي المسافة تتضاعف مع الزمن',
      choices: const [
        _Choice(label: 'تتضاعف المسافة', tag: 'OK'),
        _Choice(label: 'تنخفض للنصف', tag: 'خ_مقارنة_بدون_ضرب_تبادلي'),
        _Choice(label: 'لا تتغير', tag: 'خ_اختيار_قانون_خطأ'),
        _Choice(label: 'المعطيات غير كافية', tag: 'خ_تقريب_ممنوع'),
      ],
      difficulty: 4,
    );
  }

  String _pickTemplate(FoundationGenerationContext context, List<String> ids) {
    final i =
        _rngHashInt([
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        ids.length;
    return ids[i];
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
      params: params,
      promptAr: promptAr,
      choicesAr: shuffled.map((c) => c.label).toList(growable: false),
      correctIndex: correctIndex < 0 ? 0 : correctIndex,
      explanationAr: explanationAr,
      distractorTags: shuffled.map((c) => c.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
    );
  }

  String _toArabicDigits(String input) {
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

  String _formatInt(num n) {
    final v = n.toInt();
    final sign = v < 0 ? '−' : '';
    final abs = v.abs();
    final grouped = '$abs'.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(grouped)}';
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
    final raw = kMaaserSpeedMotionReplayJsonByKey[key];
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
