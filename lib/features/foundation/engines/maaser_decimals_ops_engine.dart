import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_decimals_ops_replay.dart';

class MaaserDecimalsOpsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserDecimalsOps';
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
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    return switch (context.axisId) {
      'dec_align_zeros' => _alignZeros(context, rng),
      'dec_carry_borrow' => _carryBorrow(context, rng),
      'dec_mixed_ops_focus' => _mixedOps(context, rng),
      'dec_int_minus_decimal' => _intMinusDecimal(context, rng),
      'dec_multiply_places' => _multiplyPlaces(context, rng),
      'dec_powers_places' => _powersPlaces(context, rng),
      'dec_compare_weight' => _compareWeight(context, rng),
      'dec_compare_negatives' => _compareNegatives(context, rng),
      'dec_divide_weight' => _divideWeight(context, rng),
      'dec_powers10_shift_units' => _powers10Shift(context, rng),
      'dec_round_options_word' => _roundOptions(context, rng),
      _ => _alignZeros(context, rng),
    };
  }

  FoundationGeneratedItem _alignZeros(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'az_signature',
      'az_two_terms',
      'az_many_terms',
    ]);
    if (template == 'az_signature') {
      final a = _mkDec(245, 2);
      final b = _mkDec(120, 2);
      final correct = _addDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '245|2', 'b': '120|2'},
        promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)}',
        explanationAr: 'ضع الفاصلة تحت الفاصلة ثم اجمع الأعمدة',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(365, 1)), tag: 'خ_فاصلة_غير_محاذاة'),
          _Choice(
            label: _formatDec(_mkDec(257, 2)),
            tag: 'خ_أصفار_محاذاة_مهملة',
          ),
          _Choice(label: _formatDec(_mkDec(2665, 2)), tag: 'خ_حمل_مفقود'),
        ],
        difficulty: 5,
      );
    }
    if (template == 'az_two_terms') {
      final rng = _seededRng(context, [template]);
      final a = _mkDec(_rngIntRange(rng, 1200, 6900), 2);
      final b = _mkDec(_rngIntRange(rng, 150, 995), 1);
      final correct = _addDec(a, b);
      final wrongAlign = _mkDec(a.intValue + b.intValue, 2);
      final wrongZero = _mkDec(a.intValue + b.intValue * 10, 3);
      final wrongCarry = _mkDec(
        correct.intValue - 10 < 1 ? 1 : correct.intValue - 10,
        correct.scale,
      );
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {
          'a': '${a.intValue}|${a.scale}',
          'b': '${b.intValue}|${b.scale}',
        },
        promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)}',
        explanationAr: 'اكمل الأصفار يمين العشري عند الحاجة ثم اجمع',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(label: _formatDec(wrongAlign), tag: 'خ_فاصلة_غير_محاذاة'),
          _Choice(label: _formatDec(wrongZero), tag: 'خ_أصفار_محاذاة_مهملة'),
          _Choice(label: _formatDec(wrongCarry), tag: 'خ_حمل_مفقود'),
        ],
        difficulty: 6,
      );
    }
    final t1 = _mkDec(1, 1);
    final t2 = _mkDec(1, 2);
    final t3 = _mkDec(1, 3);
    final t4 = _mkDec(1, 4);
    final correct = _addDec(_addDec(t1, t2), _addDec(t3, t4));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'signature': 'series'},
      promptAr:
          'احسب ${_formatDec(t1)} + ${_formatDec(t2)} + ${_formatDec(t3)} + ${_formatDec(t4)}',
      explanationAr: 'حوّل كل حد إلى نفس عدد خانات بعد الفاصلة ثم اجمع',
      choices: [
        _Choice(label: _formatDec(correct, 4), tag: 'OK'),
        _Choice(label: _formatDec(_mkDec(1111, 3)), tag: 'خ_فاصلة_غير_محاذاة'),
        _Choice(label: _formatDec(_mkDec(4, 1)), tag: 'خ_أصفار_محاذاة_مهملة'),
        _Choice(label: _formatDec(_mkDec(111, 2)), tag: 'خ_حمل_مفقود'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _carryBorrow(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cb_signature',
      'cb_borrow_chain',
      'cb_add_chain',
    ]);
    if (template == 'cb_signature') {
      final a = _mkDec(9275, 2);
      final b = _mkDec(125, 2);
      final correct = _addDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '9275|2', 'b': '125|2'},
        promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)}',
        explanationAr: 'راقب الحمل عبر الأعمدة حتى تصل إلى الناتج الصحيح',
        choices: [
          _Choice(label: _formatDec(correct, 2), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(9375, 2)), tag: 'خ_حمل_مفقود'),
          _Choice(label: _formatDec(_mkDec(942, 1)), tag: 'خ_فاصلة_غير_محاذاة'),
          _Choice(
            label: _formatDec(_mkDec(9300, 2)),
            tag: 'خ_أصفار_محاذاة_مهملة',
          ),
        ],
        difficulty: 6,
      );
    }
    if (template == 'cb_borrow_chain') {
      final a = _mkDec(4990, 3);
      final b = _mkDec(495, 3);
      final correct = _subDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '4990|3', 'b': '495|3'},
        promptAr: 'احسب ${_formatDec(a, 3)} − ${_formatDec(b, 3)}',
        explanationAr: 'في الطرح المتسلسل قد تحتاج استلافا عبر أكثر من خانة',
        choices: [
          _Choice(label: _formatDec(correct, 3), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(4495, 3)), tag: 'خ_استلاف_مكسور'),
          _Choice(label: _formatDec(_mkDec(4005, 3)), tag: 'خ_حمل_مفقود'),
          _Choice(
            label: _formatDec(_mkDec(4495, 2)),
            tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
          ),
        ],
        difficulty: 7,
      );
    }
    final rng = _seededRng(context, [template]);
    final a = _mkDec(_rngIntRange(rng, 3000, 9000), 2);
    final b = _mkDec(_rngIntRange(rng, 1000, 3000), 2);
    final correct = _addDec(a, b);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        'a': '${a.intValue}|${a.scale}',
        'b': '${b.intValue}|${b.scale}',
      },
      promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)}',
      explanationAr: 'انتبه للحمل خصوصا عندما تتكرر تسعات في الأعمدة',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue - 100, 2)),
          tag: 'خ_حمل_مفقود',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue + 10, 2)),
          tag: 'خ_استلاف_مكسور',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, 1)),
          tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _mixedOps(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'mo_signature',
      'mo_three_terms',
      'mo_reduce',
    ]);
    if (template == 'mo_signature') {
      final a = _mkDec(765, 2);
      final b = _mkDec(735, 2);
      final c = _mkDec(720, 2);
      final correct = _subDec(_addDec(a, b), c);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '765|2', 'b': '735|2', 'c': '720|2'},
        promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)} − ${_formatDec(c)}',
        explanationAr: 'اجمع المتشابه أولا للوصول إلى عدد متناغم ثم اطرح',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(
            label: _formatDec(_addDec(a, _subDec(c, b))),
            tag: 'خ_ترتيب_تنفيذ_خاطئ',
          ),
          _Choice(
            label: _formatDec(_addDec(_addDec(a, b), c)),
            tag: 'خ_ترتيب_تنفيذ_خاطئ',
          ),
          _Choice(
            label: _formatDec(_subDec(a, _addDec(b, c))),
            tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
          ),
        ],
        difficulty: 6,
      );
    }
    final rng = _seededRng(context, [template]);
    final a = _mkDec(_rngIntRange(rng, 500, 1500), 2);
    final b = _mkDec(_rngIntRange(rng, 500, 1500), 2);
    final c = _mkDec(_rngIntRange(rng, 200, 900), 2);
    final correct = _subDec(_addDec(a, b), c);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        'a': '${a.intValue}|2',
        'b': '${b.intValue}|2',
        'c': '${c.intValue}|2',
      },
      promptAr: 'احسب ${_formatDec(a)} + ${_formatDec(b)} − ${_formatDec(c)}',
      explanationAr: 'الترتيب الذكي يقلل الأخطاء في الفاصلة والحمل',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(
          label: _formatDec(_addDec(a, _subDec(c, b))),
          tag: 'خ_ترتيب_تنفيذ_خاطئ',
        ),
        _Choice(
          label: _formatDec(_addDec(_addDec(a, b), c)),
          tag: 'خ_تجربة_بدون_استبعاد',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, 1)),
          tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _intMinusDecimal(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'im_signature',
      'im_tiny',
      'im_regular',
    ]);
    if (template == 'im_signature') {
      final a = _mkDec(1000, 3);
      final b = _mkDec(999, 3);
      final correct = _subDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '1000|3', 'b': '999|3'},
        promptAr: 'احسب ${_formatDec(a, 3)} − ${_formatDec(b, 3)}',
        explanationAr: 'احذف الفاصلة مؤقتا ثم اطرح كأعداد صحيحة ثم أعد الفاصلة',
        choices: [
          _Choice(label: _formatDec(correct, 3), tag: 'OK'),
          _Choice(
            label: _formatDec(_mkDec(1, 0)),
            tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
          ),
          _Choice(
            label: _formatDec(_mkDec(1000 - 9990, 3)),
            tag: 'خ_استلاف_مكسور',
          ),
          _Choice(
            label: _formatDec(_mkDec(1000 - 999, 2)),
            tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
          ),
        ],
        difficulty: 7,
      );
    }
    final rng = _seededRng(context, [template]);
    final scale = _rngIntRange(rng, 3, 6);
    final unit = _pow10(scale);
    final a = _mkDec(unit, scale);
    final b = _mkDec(unit - _rngIntRange(rng, 1, 9), scale);
    final correct = _subDec(a, b);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'scale': scale, 'b': b.intValue},
      promptAr: 'احسب ${_formatDec(a, scale)} − ${_formatDec(b, scale)}',
      explanationAr:
          'المسألة تعطي كسرا صغيرا جدا لذلك يلزم حفظ عدد خانات الفاصلة',
      choices: [
        _Choice(label: _formatDec(correct, scale), tag: 'OK'),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, 0)),
          tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue * 10, scale)),
          tag: 'خ_أصفار_محاذاة_مهملة',
        ),
        _Choice(
          label: _formatDec(
            _mkDec(correct.intValue - 1 < 1 ? 1 : correct.intValue - 1, scale),
          ),
          tag: 'خ_استلاف_مكسور',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _multiplyPlaces(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'mp_signature',
      'mp_internal_zero',
      'mp_random',
    ]);
    if (template == 'mp_signature') {
      final a = _mkDec(3, 2);
      final b = _mkDec(3, 2);
      final correct = _mulDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '3|2', 'b': '3|2'},
        promptAr: 'احسب ${_formatDec(a, 2)} × ${_formatDec(b, 2)}',
        explanationAr: 'نضرب الأرقام ثم نجمع خانات الفاصلة من العاملين',
        choices: [
          _Choice(label: _formatDec(correct, 4), tag: 'OK'),
          _Choice(
            label: _formatDec(_mkDec(9, 2)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
          _Choice(
            label: _formatDec(_mkDec(9, 3)),
            tag: 'خ_أصفار_بعد_الفاصلة_خارجية',
          ),
          _Choice(
            label: _formatDec(_mkDec(9, 0)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
        ],
        difficulty: 7,
      );
    }
    if (template == 'mp_internal_zero') {
      final a = _mkDec(12, 2);
      final b = _mkDec(75, 3);
      final correct = _mulDec(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '12|2', 'b': '75|3'},
        promptAr: 'احسب ${_formatDec(a, 2)} × ${_formatDec(b, 3)}',
        explanationAr:
            'قد تظهر أصفار داخلية بين الفاصلة والرقم الأول في الناتج',
        choices: [
          _Choice(label: _formatDec(correct, 5), tag: 'OK'),
          _Choice(
            label: _formatDec(_mkDec(correct.intValue, 3)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
          _Choice(
            label: _formatDec(_mkDec(correct.intValue * 10, 5)),
            tag: 'خ_أصفار_بعد_الفاصلة_خارجية',
          ),
          _Choice(
            label: _formatDec(_mkDec(correct.intValue, 1)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
        ],
        difficulty: 7,
      );
    }
    final rng = _seededRng(context, [template]);
    final a = _mkDec(_rngIntRange(rng, 11, 99), _rngIntRange(rng, 1, 2));
    final b = _mkDec(_rngIntRange(rng, 11, 99), _rngIntRange(rng, 1, 2));
    final correct = _mulDec(a, b);
    final downScale = correct.scale - 1 < 0 ? 0 : correct.scale - 1;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {
        'a': '${a.intValue}|${a.scale}',
        'b': '${b.intValue}|${b.scale}',
      },
      promptAr: 'احسب ${_formatDec(a)} × ${_formatDec(b)}',
      explanationAr: 'عدد خانات الفاصلة في الناتج يساوي مجموع خانات العاملين',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, downScale)),
          tag: 'خ_جمع_خانات_الفاصلة_خطأ',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, correct.scale + 1)),
          tag: 'خ_أصفار_بعد_الفاصلة_خارجية',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue * 10, correct.scale)),
          tag: 'خ_إعادة_الفاصلة_بمكان_خاطئ',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _powersPlaces(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'pp_two_tenths',
      'pp_two_hundredths',
      'pp_random',
    ]);
    if (template == 'pp_two_tenths') {
      final a = _mkDec(2, 1);
      final correct = _mulDec(_mulDec(a, a), a);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '2|1', 'p': 3},
        promptAr: 'احسب ${_formatDec(a)} أس ${_formatInt(3)}',
        explanationAr: 'كرر الضرب ثلاث مرات وتتجمع خانات الفاصلة',
        choices: [
          _Choice(label: _formatDec(correct, 3), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(8, 1)), tag: 'خ_أس_عشري_مسيء'),
          _Choice(
            label: _formatDec(_mkDec(8, 2)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
          _Choice(label: _formatDec(_mkDec(6, 3)), tag: 'خ_تجربة_بدون_استبعاد'),
        ],
        difficulty: 7,
      );
    }
    if (template == 'pp_two_hundredths') {
      final a = _mkDec(2, 2);
      final correct = _mulDec(_mulDec(a, a), a);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '2|2', 'p': 3},
        promptAr: 'احسب ${_formatDec(a, 2)} أس ${_formatInt(3)}',
        explanationAr:
            'كل تكرار يضيف خانتين بعد الفاصلة لأن الأساس يحوي خانتين',
        choices: [
          _Choice(label: _formatDec(correct, 6), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(8, 3)), tag: 'خ_أس_عشري_مسيء'),
          _Choice(
            label: _formatDec(_mkDec(8, 4)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
          _Choice(
            label: _formatDec(_mkDec(8, 2)),
            tag: 'خ_جمع_خانات_الفاصلة_خطأ',
          ),
        ],
        difficulty: 8,
      );
    }
    final rng = _seededRng(context, [template]);
    final base = _mkDec(_rngIntRange(rng, 11, 29), 2);
    final correct = _mulDec(base, base);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'base': '${base.intValue}|2', 'p': 2},
      promptAr: 'احسب ${_formatDec(base)} أس ${_formatInt(2)}',
      explanationAr: 'في مربع العشري تتضاعف خانات الفاصلة',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, 2)),
          tag: 'خ_أس_عشري_مسيء',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue, 3)),
          tag: 'خ_جمع_خانات_الفاصلة_خطأ',
        ),
        _Choice(
          label: _formatDec(_mkDec(correct.intValue + 1, correct.scale)),
          tag: 'خ_تجربة_بدون_استبعاد',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _compareWeight(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cw_signature',
      'cw_between',
      'cw_random',
    ]);
    if (template == 'cw_signature') {
      final a = _mkDec(401, 2);
      final b = _mkDec(410, 2);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '401|2', 'b': '410|2'},
        promptAr: 'أي عدد أكبر: ${_formatDec(a)} أم ${_formatDec(b)} ؟',
        explanationAr: 'بعد توحيد الخانات نقارن الأعداد كأعداد صحيحة',
        choices: const [
          _Choice(label: 'الثاني أكبر', tag: 'OK'),
          _Choice(label: 'الأول أكبر', tag: 'خ_وزن_خانات_مقلوب'),
          _Choice(label: 'متساويان', tag: 'خ_أصفار_محاذاة_مهملة'),
          _Choice(label: 'لا يمكن الحسم', tag: 'خ_تجربة_بدون_استبعاد'),
        ],
        difficulty: 6,
      );
    }
    if (template == 'cw_between') {
      final low = _mkDec(312, 2);
      final high = _mkDec(314, 2);
      final ok = _mkDec(313, 2);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'low': '312|2', 'high': '314|2'},
        promptAr: 'أي عدد يقع بين ${_formatDec(low)} و ${_formatDec(high)} ؟',
        explanationAr:
            'العدد الواقع بينهما يجب أن يكون أكبر من الأول وأصغر من الثاني',
        choices: [
          _Choice(label: _formatDec(ok), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(3125, 3)), tag: 'خ_وزن_خانات_مقلوب'),
          _Choice(
            label: _formatDec(_mkDec(311, 2)),
            tag: 'خ_تجربة_بدون_استبعاد',
          ),
          _Choice(
            label: _formatDec(_mkDec(315, 2)),
            tag: 'خ_تجربة_بدون_استبعاد',
          ),
        ],
        difficulty: 6,
      );
    }
    final rng = _seededRng(context, [template]);
    final a = _mkDec(_rngIntRange(rng, 100, 999), 2);
    final b = _mkDec(_rngIntRange(rng, 100, 999), 2);
    final cmp = _cmpDec(a, b);
    final correctLabel = cmp > 0
        ? 'الأول أكبر'
        : (cmp < 0 ? 'الثاني أكبر' : 'متساويان');
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '${a.intValue}|2', 'b': '${b.intValue}|2'},
      promptAr: 'قارن بين ${_formatDec(a)} و ${_formatDec(b)}',
      explanationAr: 'وازن الخانات ثم قارن من اليسار إلى اليمين',
      choices: [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: 'الأول أكبر', tag: 'خ_وزن_خانات_مقلوب'),
        _Choice(label: 'الثاني أكبر', tag: 'خ_وزن_خانات_مقلوب'),
        _Choice(label: 'متساويان', tag: 'خ_أصفار_محاذاة_مهملة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _compareNegatives(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cn_signature',
      'cn_random',
      'cn_between',
    ]);
    if (template == 'cn_signature') {
      final a = _mkDec(-3, 1);
      final b = _mkDec(-8, 1);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '-3|1', 'b': '-8|1'},
        promptAr: 'أي عدد أكبر: ${_formatDec(a)} أم ${_formatDec(b)} ؟',
        explanationAr: 'بين السالبين يكون الأقرب للصفر هو الأكبر',
        choices: const [
          _Choice(label: 'الأول أكبر', tag: 'OK'),
          _Choice(label: 'الثاني أكبر', tag: 'خ_منطق_السالبين_معكوس'),
          _Choice(label: 'متساويان', tag: 'خ_تجربة_بدون_استبعاد'),
          _Choice(label: 'لا يمكن الحسم', tag: 'خ_تجربة_بدون_استبعاد'),
        ],
        difficulty: 6,
      );
    }
    if (template == 'cn_between') {
      final low = _mkDec(-90, 2);
      final high = _mkDec(-20, 2);
      final ok = _mkDec(-35, 2);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'low': '-90|2', 'high': '-20|2'},
        promptAr: 'أي عدد يقع بين ${_formatDec(low)} و ${_formatDec(high)} ؟',
        explanationAr:
            'اختر العدد الواقع عددي ا بين الطرفين مع مراعاة إشارة السالب',
        choices: [
          _Choice(label: _formatDec(ok), tag: 'OK'),
          _Choice(
            label: _formatDec(_mkDec(-95, 2)),
            tag: 'خ_منطق_السالبين_معكوس',
          ),
          _Choice(
            label: _formatDec(_mkDec(-10, 2)),
            tag: 'خ_منطق_السالبين_معكوس',
          ),
          _Choice(
            label: _formatDec(_mkDec(35, 2)),
            tag: 'خ_تجربة_بدون_استبعاد',
          ),
        ],
        difficulty: 6,
      );
    }
    final rng = _seededRng(context, [template]);
    final a = _mkDec(-_rngIntRange(rng, 10, 99), 2);
    final b = _mkDec(-_rngIntRange(rng, 10, 99), 2);
    final cmp = _cmpDec(a, b);
    final correctLabel = cmp > 0
        ? 'الأول أكبر'
        : (cmp < 0 ? 'الثاني أكبر' : 'متساويان');
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '${a.intValue}|2', 'b': '${b.intValue}|2'},
      promptAr: 'قارن بين ${_formatDec(a)} و ${_formatDec(b)}',
      explanationAr: 'الأقرب للصفر بين السالبين هو القيمة الأكبر',
      choices: [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: 'الأول أكبر', tag: 'خ_منطق_السالبين_معكوس'),
        _Choice(label: 'الثاني أكبر', tag: 'خ_منطق_السالبين_معكوس'),
        _Choice(label: 'متساويان', tag: 'خ_تجربة_بدون_استبعاد'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _divideWeight(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'dw_signature',
      'dw_five_over',
      'dw_fifty_over_half',
    ]);
    if (template == 'dw_signature') {
      final a = _mkDec(1, 1);
      final b = _mkDec(1, 2);
      final correct = _divideExact(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '1|1', 'b': '1|2'},
        promptAr: 'احسب ${_formatDec(a)} ÷ ${_formatDec(b)}',
        explanationAr: 'وازن الخانات في الطرفين ثم احذف الفواصل',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(1, 1)), tag: 'خ_وزن_طرف_واحد'),
          _Choice(label: _formatDec(_mkDec(100, 0)), tag: 'خ_وزن_طرف_واحد'),
          _Choice(label: _formatDec(_mkDec(1, 2)), tag: 'خ_تجربة_بدون_استبعاد'),
        ],
        difficulty: 7,
      );
    }
    if (template == 'dw_five_over') {
      final a = _mkDec(5, 0);
      final b = _mkDec(2, 2);
      final correct = _divideExact(a, b);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '5|0', 'b': '2|2'},
        promptAr: 'احسب ${_formatDec(a)} ÷ ${_formatDec(b, 2)}',
        explanationAr:
            'حرك الفاصلة في الطرفين بنفس العدد حتى يصبح المقسوم عليه صحيحا',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(25, 0)), tag: 'خ_وزن_طرف_واحد'),
          _Choice(label: _formatDec(_mkDec(2500, 0)), tag: 'خ_وزن_طرف_واحد'),
          _Choice(
            label: _formatDec(_mkDec(100, 0)),
            tag: 'خ_تجربة_بدون_استبعاد',
          ),
        ],
        difficulty: 7,
      );
    }
    final a = _mkDec(50, 0);
    final b = _mkDec(5, 1);
    final correct = _divideExact(a, b);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '50|0', 'b': '5|1'},
      promptAr: 'احسب ${_formatDec(a)} ÷ ${_formatDec(b)}',
      explanationAr: 'القسمة على نصف تعادل الضرب في اثنين',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(label: _formatDec(_mkDec(10, 0)), tag: 'خ_وزن_طرف_واحد'),
        _Choice(label: _formatDec(_mkDec(5, 0)), tag: 'خ_تجربة_بدون_استبعاد'),
        _Choice(label: _formatDec(_mkDec(1000, 0)), tag: 'خ_وزن_طرف_واحد'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _powers10Shift(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'su_expression',
      'su_kilogram',
      'su_power_shift',
    ]);
    if (template == 'su_expression') {
      final a = _mkDec(35, 2);
      final part1 = _mkDec(a.intValue * _pow10(3), a.scale);
      final part2 = _mkDec(a.intValue * _pow10(5), a.scale);
      final part3 = _mkDec(a.intValue * _pow10(7), a.scale);
      final correct = _addDec(_addDec(part1, part2), part3);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '35|2'},
        promptAr:
            'احسب ${_formatDec(a)} × ١٠ أس ٣ + ${_formatDec(a)} × ١٠ أس ٥ + ${_formatDec(a)} × ١٠ أس ٧',
        explanationAr: 'كل قوة عشرة تحرك الفاصلة يمينا بعدد الأس',
        choices: [
          _Choice(label: _formatDec(correct), tag: 'OK'),
          _Choice(
            label: _formatDec(_mkDec(correct.intValue, correct.scale + 2)),
            tag: 'خ_اتجاه_تحريك_الفاصلة',
          ),
          _Choice(
            label: _formatDec(_mkDec(correct.intValue * 10, correct.scale)),
            tag: 'خ_اتجاه_تحريك_الفاصلة',
          ),
          _Choice(
            label: _formatDec(
              _mkDec(correct.intValue - part3.intValue, correct.scale),
            ),
            tag: 'خ_تجربة_بدون_استبعاد',
          ),
        ],
        difficulty: 8,
      );
    }
    if (template == 'su_kilogram') {
      final kg = _mkDec(15, 1);
      final correct = _mkDec(1500, 0);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'kg': '15|1'},
        promptAr: 'حوّل ${_formatDec(kg)} كجم إلى جم',
        explanationAr: 'كل كجم يساوي ألف جم',
        choices: [
          _Choice(label: '${_formatDec(correct)} جم', tag: 'OK'),
          _Choice(
            label: '${_formatDec(_mkDec(150, 0))} جم',
            tag: 'خ_تحويل_وحدة',
          ),
          _Choice(
            label: '${_formatDec(_mkDec(15, 0))} جم',
            tag: 'خ_تحويل_وحدة',
          ),
          _Choice(
            label: '${_formatDec(_mkDec(15000, 0))} جم',
            tag: 'خ_اتجاه_تحريك_الفاصلة',
          ),
        ],
        difficulty: 6,
      );
    }
    final rng = _seededRng(context, [template]);
    final base = _mkDec(_rngIntRange(rng, 11, 95), 2);
    final shift = _rngIntRange(rng, 1, 4);
    final correct = _mkDec(base.intValue * _pow10(shift), base.scale);
    final prevShift = shift - 1 < 0 ? 0 : shift - 1;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'base': '${base.intValue}|2', 'shift': shift},
      promptAr: 'ما نتيجة ${_formatDec(base)} × ١٠ أس ${_formatInt(shift)} ؟',
      explanationAr: 'في الضرب بقوى العشرة تتحرك الفاصلة إلى اليمين',
      choices: [
        _Choice(label: _formatDec(correct), tag: 'OK'),
        _Choice(
          label: _formatDec(_mkDec(base.intValue, base.scale + shift)),
          tag: 'خ_اتجاه_تحريك_الفاصلة',
        ),
        _Choice(
          label: _formatDec(
            _mkDec(base.intValue * _pow10(prevShift), base.scale),
          ),
          tag: 'خ_اتجاه_تحريك_الفاصلة',
        ),
        _Choice(
          label: _formatDec(
            _mkDec(base.intValue * _pow10(shift + 1), base.scale),
          ),
          tag: 'خ_تحويل_وحدة',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _roundOptions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'rw_budget',
      'rw_option_test',
      'rw_approx',
    ]);
    if (template == 'rw_budget') {
      final budget = _mkDec(1000, 2);
      final quarter = _mkDec(75, 2);
      final remain = _subDec(budget, quarter);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'budget': '1000|2', 'quarter': '75|2'},
        promptAr:
            'معك ${_formatDec(budget)} دينار، دفعت ${_formatDec(quarter)} دينار وهي تمثل ٣⁄٤ دينار، كم تبقى؟',
        explanationAr:
            'افهم أن ٣⁄٤ دينار تساوي ٠٫٧٥ دينار ثم اطرح من الميزانية',
        choices: [
          _Choice(label: _formatDec(remain), tag: 'OK'),
          _Choice(
            label: _formatDec(_addDec(budget, quarter)),
            tag: 'خ_فهم_٣⁄٤',
          ),
          _Choice(label: _formatDec(_mkDec(25, 2)), tag: 'خ_فهم_٣⁄٤'),
          _Choice(label: _formatDec(_mkDec(250, 2)), tag: 'خ_تقريب_خاطئ'),
        ],
        difficulty: 7,
      );
    }
    if (template == 'rw_option_test') {
      final k = _mkDec(57, 1);
      final result = _mkDec(228, 1);
      final x = _divideExact(result, k);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'k': '57|1', 'result': '228|1'},
        promptAr:
            'إذا كان س × ${_formatDec(k)} = ${_formatDec(result)} فأي قيمة مناسبة ل س؟',
        explanationAr: 'اختبر الخيارات بسرعة واستبعد غير المعقول قبل الإكمال',
        choices: [
          _Choice(label: _formatDec(x), tag: 'OK'),
          _Choice(label: _formatDec(_mkDec(3, 0)), tag: 'خ_تجربة_بدون_استبعاد'),
          _Choice(label: _formatDec(_mkDec(5, 0)), tag: 'خ_تجربة_بدون_استبعاد'),
          _Choice(label: _formatDec(_mkDec(40, 1)), tag: 'خ_تقريب_خاطئ'),
        ],
        difficulty: 7,
      );
    }
    final a = _mkDec(981, 1);
    final b = _mkDec(49, 1);
    final nearExact = _mkDec(2002, 2);
    final approx = _mkDec(20, 0);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '981|1', 'b': '49|1'},
      promptAr: 'تقريبا كم يساوي ${_formatDec(a)} ÷ ${_formatDec(b)} ؟',
      explanationAr: 'قرب العددين إلى قيم متناغمة ثم اقسم لتقدير سريع',
      choices: [
        _Choice(label: _formatDec(approx), tag: 'OK'),
        _Choice(label: _formatDec(nearExact), tag: 'خ_تجربة_بدون_استبعاد'),
        _Choice(label: _formatDec(_mkDec(2, 0)), tag: 'خ_تقريب_خاطئ'),
        _Choice(label: _formatDec(_mkDec(200, 0)), tag: 'خ_تقريب_خاطئ'),
      ],
      difficulty: 7,
    );
  }

  String _pickTemplate(
    FoundationGenerationContext context,
    List<String> templates,
  ) {
    final rng = _seededRng(context, const ['tpl']);
    return templates[_rngIntRange(rng, 0, templates.length - 1)];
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

  _Dec _mkDec(int intValue, int scale) =>
      _Dec(intValue: intValue, scale: scale);

  _Dec _trimDec(_Dec d) {
    var intValue = d.intValue;
    var scale = d.scale;
    while (scale > 0 && intValue % 10 == 0) {
      intValue ~/= 10;
      scale -= 1;
    }
    return _Dec(intValue: intValue, scale: scale);
  }

  ({int aInt, int bInt, int scale}) _align(_Dec a, _Dec b) {
    final scale = a.scale > b.scale ? a.scale : b.scale;
    final aInt = a.intValue * _pow10(scale - a.scale);
    final bInt = b.intValue * _pow10(scale - b.scale);
    return (aInt: aInt, bInt: bInt, scale: scale);
  }

  _Dec _addDec(_Dec a, _Dec b) {
    final x = _align(a, b);
    return _Dec(intValue: x.aInt + x.bInt, scale: x.scale);
  }

  _Dec _subDec(_Dec a, _Dec b) {
    final x = _align(a, b);
    return _Dec(intValue: x.aInt - x.bInt, scale: x.scale);
  }

  _Dec _mulDec(_Dec a, _Dec b) {
    return _Dec(intValue: a.intValue * b.intValue, scale: a.scale + b.scale);
  }

  int _cmpDec(_Dec a, _Dec b) {
    final x = _align(a, b);
    if (x.aInt < x.bInt) return -1;
    if (x.aInt > x.bInt) return 1;
    return 0;
  }

  _Dec _divideExact(_Dec dividend, _Dec divisor) {
    if (divisor.intValue == 0) {
      throw ArgumentError('قسمة على صفر');
    }
    var k = 0;
    while (k <= 8) {
      final num = dividend.intValue * _pow10(k + divisor.scale);
      final den = divisor.intValue * _pow10(dividend.scale);
      if (den != 0 && num % den == 0) {
        return _mkDec(num ~/ den, k);
      }
      k += 1;
    }
    throw StateError('نتيجة قسمة غير منتهية');
  }

  int _pow10(int n) {
    var out = 1;
    for (var i = 0; i < n; i++) {
      out *= 10;
    }
    return out;
  }

  String _formatInt(int n) {
    final sign = n < 0 ? '−' : '';
    final abs = n.abs().toString();
    final sb = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      final code = abs.codeUnitAt(i);
      sb.write(_digits[code - 48]);
    }
    return '$sign$sb';
  }

  String _formatDec(_Dec dec, [int? fixedScale]) {
    final normalized = fixedScale == null
        ? _trimDec(dec)
        : _Dec(intValue: dec.intValue, scale: fixedScale);
    final sign = normalized.intValue < 0 ? '−' : '';
    final abs = normalized.intValue.abs();
    if (normalized.scale == 0) {
      return '$sign${_formatInt(abs)}';
    }
    final raw = abs.toString().padLeft(normalized.scale + 1, '0');
    final whole = raw.substring(0, raw.length - normalized.scale);
    final frac = raw.substring(raw.length - normalized.scale);
    final wholeAr = whole
        .split('')
        .map((d) => _digits[d.codeUnitAt(0) - 48])
        .join();
    final fracAr = frac
        .split('')
        .map((d) => _digits[d.codeUnitAt(0) - 48])
        .join();
    return '$sign$wholeAr٫$fracAr';
  }

  int _mixSeed(int seed, int step, String axisId) {
    var hash = 2166136261;
    final text = '$seed|$step|$axisId';
    for (var i = 0; i < text.length; i++) {
      hash ^= text.codeUnitAt(i);
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserDecimalsOpsReplayJsonByKey[key];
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

class _Rng {
  _Rng(int seed) : _state = seed == 0 ? 1 : seed;

  int _state;

  int nextInt() {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state;
  }

  int intInRange(int min, int max) {
    final span = max - min + 1;
    return min + (nextInt() % span);
  }

  double oneDecimal(int min, int max) {
    final whole = intInRange(min, max);
    final frac = intInRange(0, 9);
    final sign = min < 0 && intInRange(0, 1) == 0 ? -1 : 1;
    return sign * (whole + frac / 10.0);
  }

  double twoDecimal(int min, int max) {
    final whole = intInRange(min, max);
    final frac = intInRange(0, 99);
    return whole + frac / 100.0;
  }
}

class _Choice {
  const _Choice({required this.label, required this.tag});

  final String label;
  final String tag;
}

class _SeededRng {
  _SeededRng(this._seed);

  int _seed;

  int nextUint32() {
    _seed = (_seed + 0x6d2b79f5) & 0xffffffff;
    var x = _imul32(_seed ^ (_seed >>> 15), 1 | _seed);
    x ^= (x + _imul32(x ^ (x >>> 7), 61 | x)) & 0xffffffff;
    return (x ^ (x >>> 14)) & 0xffffffff;
  }

  double nextDouble() => nextUint32() / 4294967296;

  int _imul32(int a, int b) {
    final ah = (a >> 16) & 0xffff;
    final al = a & 0xffff;
    final bh = (b >> 16) & 0xffff;
    final bl = b & 0xffff;
    return ((al * bl) + ((((ah * bl) + (al * bh)) & 0xffff) << 16)) &
        0xffffffff;
  }
}

class _Dec {
  const _Dec({required this.intValue, required this.scale});

  final int intValue;
  final int scale;
}
