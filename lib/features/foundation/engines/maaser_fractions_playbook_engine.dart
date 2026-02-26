import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_fractions_playbook_replay.dart';

class MaaserFractionsPlaybookEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserFractionsPlaybook';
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
      'ax_addSub_unify' => _addSubUnify(context, rng),
      'ax_signs_mixed' => _signsMixed(context, rng),
      'ax_simplify_early' => _simplifyEarly(context, rng),
      'ax_mul_fractions' => _mulFractions(context, rng),
      'ax_div_reciprocal' => _divReciprocal(context, rng),
      'ax_compound_ops' => _compoundOps(context, rng),
      'ax_compare_fractions' => _compareFractions(context, rng),
      'ax_between0and1_rules' => _betweenZeroOneRules(context, rng),
      'ax_fraction_equations' => _fractionEquations(context, rng),
      'ax_word_problems_remainder' => _wordProblems(context, rng),
      _ => _addSubUnify(context, rng),
    };
  }

  FoundationGeneratedItem _addSubUnify(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'same_den',
      'lcm_add',
      'den_twenty_seven',
      'sub_unify',
    ]);
    final rng = _seededRng(context, [template]);

    if (template == 'same_den') {
      final denList = <int>[8, 10, 12, 14];
      final den = denList[_rngIntRange(rng, 0, 3)];
      var a = _rngIntRange(rng, 1, den - 2);
      var b = _rngIntRange(rng, 1, den - 1);
      while (_gcd(a + b, den) == 1) {
        a = _rngIntRange(rng, 1, den - 2);
        b = _rngIntRange(rng, 1, den - 1);
      }
      final correct = _rat(a + b, den);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': a, 'b': b, 'den': den},
        promptAr:
            'احسب ${_formatFrac(a, den)} + ${_formatFrac(b, den)} في أبسط صورة',
        explanationAr: 'عند تساوي المقام نجمع البسطين ثم نختصر الناتج',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(
            label: _formatFracRaw(a + b, den + den),
            tag: 'خ_جمع_المقامات',
          ),
          _Choice(label: _formatFracRaw(a + b, den), tag: 'خ_نسي_تبسيط'),
          _Choice(label: _formatFracRaw(a + b, den + 1), tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'lcm_add') {
      final d1 = _rngIntRange(rng, 3, 9);
      var d2 = _rngIntRange(rng, 4, 10);
      while (d1 == d2) {
        d2 = _rngIntRange(rng, 4, 10);
      }
      final a = _rngIntRange(rng, 1, d1 - 1);
      final b = _rngIntRange(rng, 1, d2 - 1);
      final correct = _addRat(_rat(a, d1), _rat(b, d2));
      final mm = _lcm(d1, d2);
      final gg = _gcd(d1, d2);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': a, 'd1': d1, 'b': b, 'd2': d2},
        promptAr:
            'احسب ${_formatFrac(a, d1)} + ${_formatFrac(b, d2)} في أبسط صورة',
        explanationAr: 'وحّد المقام باستخدام المضاعف المشترك الأصغر ثم اجمع',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(
            label: _formatFracRaw(a + b, mm),
            tag: 'خ_توحيد_مقام_نسي_بسط',
          ),
          _Choice(label: _formatFracRaw(a + b, d1 + d2), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(a + b, gg), tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'den_twenty_seven') {
      final a = _rngIntRange(rng, 1, 2);
      final b = _rngIntRange(rng, 1, 8);
      final correct = _addRat(_rat(a, 3), _rat(b, 9));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': a, 'b': b, 'target': 27},
        promptAr:
            'احسب ${_formatFrac(a, 3)} + ${_formatFrac(b, 9)} مع توحيد المقام إلى ${_formatInt(27)}',
        explanationAr:
            'التوحيد إلى سبعة وعشرين يعني ضرب بسط ومقام الكسر الأول في تسعة والثاني في ثلاثة',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(
            label: _formatFracRaw(a + b, 27),
            tag: 'خ_توحيد_مقام_نسي_بسط',
          ),
          _Choice(label: _formatFracRaw(a + b, 12), tag: 'خ_جمع_المقامات'),
          _Choice(
            label: _formatFracRaw(a * 9 + b * 2, 27),
            tag: 'خ_م_مشترك_خاطئ',
          ),
        ],
        difficulty: 6,
      );
    }

    final a = _rngIntRange(rng, 4, 9);
    final b = _rngIntRange(rng, 1, 4);
    final correct = _subRat(_rat(a, 10), _rat(b, 5));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': a, 'b': b},
      promptAr:
          'احسب ${_formatFrac(a, 10)} − ${_formatFrac(b, 5)} في أبسط صورة',
      explanationAr: 'في الطرح نثبت مقاما مشتركا ثم نطرح البسطين',
      choices: [
        _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
        _Choice(label: _formatFracRaw(a - b, 10), tag: 'خ_توحيد_مقام_نسي_بسط'),
        _Choice(label: _formatFracRaw(a - b, 5), tag: 'خ_جمع_المقامات'),
        _Choice(
          label: _formatFracRaw((a * 1) - (b * 2), 20),
          tag: 'خ_نسي_تبسيط',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _signsMixed(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'sign_balance',
      'mixed_add',
      'mixed_convert',
      'neg_mixed',
    ]);
    final rng = _seededRng(context, [template]);

    if (template == 'sign_balance') {
      final den = _rngIntRange(rng, 5, 9);
      final a = _rngIntRange(rng, 2, den - 1);
      final b = _rngIntRange(rng, 1, a - 1);
      final correct = _addRat(_rat(-a, den), _rat(b, den));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': a, 'b': b, 'den': den},
        promptAr: 'احسب ${_formatFrac(-a, den)} + ${_formatFrac(b, den)}',
        explanationAr:
            'عند جمع إشارتين مختلفتين نطرح القيم المطلقة ونأخذ إشارة الأكبر',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(a + b, den), tag: 'خ_إشارة_الأكبر'),
          _Choice(
            label: _formatFracRaw(a - b, den + den),
            tag: 'خ_جمع_المقامات',
          ),
          _Choice(
            label: _formatFracRaw((a - b).abs(), den + 1),
            tag: 'خ_م_مشترك_خاطئ',
          ),
        ],
        difficulty: 6,
      );
    }

    if (template == 'mixed_add') {
      final whole = _rngIntRange(rng, 1, 3);
      final part = _rngIntRange(rng, 1, 2);
      final den = 3;
      final first = _rat(whole * den + part, den);
      final second = _rat(2, den);
      final correct = _addRat(first, second);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'whole': whole, 'part': part, 'den': den},
        promptAr:
            'احسب ${_formatMixed(first.n, first.d)} + ${_formatFrac(second.n, second.d)}',
        explanationAr: 'حوّل العدد الكسري إلى كسر غير فعلي ثم اجمع',
        choices: [
          _Choice(label: _formatMixed(correct.n, correct.d), tag: 'OK'),
          _Choice(
            label: _formatFracRaw(whole + part + 2, den),
            tag: 'خ_تحويل_كسري_خطأ',
          ),
          _Choice(
            label: _formatFracRaw(first.n + second.n, first.d + second.d),
            tag: 'خ_جمع_المقامات',
          ),
          _Choice(
            label: _formatFracRaw(first.n + second.n, first.d),
            tag: 'خ_نسي_تبسيط',
          ),
        ],
        difficulty: 6,
      );
    }

    if (template == 'mixed_convert') {
      final whole = _rngIntRange(rng, 2, 5);
      final den = _rngIntRange(rng, 4, 7);
      final part = _rngIntRange(rng, 1, den - 1);
      final correctN = whole * den + part;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'whole': whole, 'part': part, 'den': den},
        promptAr: 'حوّل ${_formatMixed(correctN, den)} إلى كسر غير فعلي',
        explanationAr: 'نضرب العدد الصحيح في المقام ثم نضيف البسط',
        choices: [
          _Choice(label: _formatFracRaw(correctN, den), tag: 'OK'),
          _Choice(
            label: _formatFracRaw(whole + part, den),
            tag: 'خ_تحويل_كسري_خطأ',
          ),
          _Choice(
            label: _formatFracRaw(correctN, den + whole),
            tag: 'خ_م_مشترك_خاطئ',
          ),
          _Choice(
            label: _formatFracRaw(whole * den - part, den),
            tag: 'خ_إشارة_الأكبر',
          ),
        ],
        difficulty: 5,
      );
    }

    final correct = _addRat(_rat(-3, 2), _rat(3, 2));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': -3, 'b': 3, 'den': 2},
      promptAr: 'احسب ${_formatMixed(-3, 2)} + ${_formatFrac(3, 2)}',
      explanationAr: 'حوّل ثم اجمع، الكميتان متعاكستان فتكون النتيجة صفرا',
      choices: [
        _Choice(label: _formatInt(correct.n), tag: 'OK'),
        _Choice(label: _formatInt(-3), tag: 'خ_إشارة_الأكبر'),
        _Choice(label: _formatFracRaw(0, 2), tag: 'خ_تحويل_كسري_خطأ'),
        _Choice(label: _formatFracRaw(6, 4), tag: 'خ_جمع_المقامات'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _simplifyEarly(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'one_over_self',
      'like_terms',
      'early_gate',
      'simplest_form',
    ]);

    if (template == 'one_over_self') {
      final correct = _addRat(_rat(11, 11), _rat(2, 5));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 11, 'b': 11},
        promptAr: 'احسب ${_formatFrac(11, 11)} + ${_formatFrac(2, 5)}',
        explanationAr: 'أي عدد على نفسه يساوي واحدا ثم نجمع مع الكسر الآخر',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(13, 16), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(57, 5), tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: _formatFracRaw(35, 25), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'like_terms') {
      final correct = _subRat(_addRat(_rat(2, 7), _rat(3, 7)), _rat(1, 7));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'den': 7},
        promptAr:
            'احسب ${_formatFrac(2, 7)} + ${_formatFrac(3, 7)} − ${_formatFrac(1, 7)}',
        explanationAr: 'عند تشابه المقام نجمع ونطرح مباشرة ثم نختصر إن لزم',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(6, 7), tag: 'خ_ترتيب_عمليات'),
          _Choice(label: _formatFracRaw(4, 21), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(8, 14), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'early_gate') {
      final correct = _addRat(_rat(4, 6), _rat(1, 3));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 4, 'b': 6, 'c': 1, 'd': 3},
        promptAr:
            'احسب ${_formatFrac(4, 6)} + ${_formatFrac(1, 3)} في أبسط صورة',
        explanationAr:
            'اختصر ${_formatFrac(4, 6)} أولا إلى ${_formatFrac(2, 3)} ثم أكمل',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(5, 6), tag: 'خ_توحيد_مقام_نسي_بسط'),
          _Choice(label: _formatFracRaw(5, 9), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(6, 6), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': 12, 'b': 18},
      promptAr: 'أي اختيار هو أبسط صورة للكسر ${_formatFracRaw(12, 18)} ؟',
      explanationAr: 'أبسط صورة تعني قسمة البسط والمقام على أكبر قاسم مشترك',
      choices: [
        _Choice(label: _formatFrac(12, 18), tag: 'OK'),
        _Choice(label: _formatFracRaw(12, 18), tag: 'خ_نسي_تبسيط'),
        _Choice(label: _formatFracRaw(3, 4), tag: 'خ_اختصار_غير_صحيح'),
        _Choice(label: _formatFracRaw(1, 2), tag: 'خ_م_مشترك_خاطئ'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _mulFractions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cross_cancel',
      'int_with_frac',
      'negative_mul',
      'mixed_mul',
    ]);

    if (template == 'cross_cancel') {
      final correct = _mulRat(_rat(6, 15), _rat(10, 12));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '6/15', 'b': '10/12'},
        promptAr:
            'احسب ${_formatFrac(6, 15)} × ${_formatFrac(10, 12)} في أبسط صورة',
        explanationAr: 'اختصر تبادليا قبل الضرب ثم اضرب',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(60, 180), tag: 'خ_نسي_تبسيط'),
          _Choice(label: _formatFracRaw(6, 12), tag: 'خ_اختصار_غير_صحيح'),
          _Choice(label: _formatFracRaw(15, 6), tag: 'خ_ضرب_تبادلي_معكوس'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'int_with_frac') {
      final correct = _mulRat(_rat(3, 1), _rat(4, 9));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 3, 'b': '4/9'},
        promptAr: 'احسب ${_formatInt(3)} × ${_formatFrac(4, 9)}',
        explanationAr: 'حوّل العدد الصحيح إلى مقام واحد ثم اضرب',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(4, 9), tag: 'خ_تحويل_كسري_خطأ'),
          _Choice(label: _formatFracRaw(4, 27), tag: 'خ_ضرب_تبادلي_معكوس'),
          _Choice(label: _formatFracRaw(12, 9), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'negative_mul') {
      final correct = _mulRat(_rat(-2, 3), _rat(9, 10));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '-2/3', 'b': '9/10'},
        promptAr: 'احسب ${_formatFrac(-2, 3)} × ${_formatFrac(9, 10)}',
        explanationAr: 'السالب في الموجب يساوي سالبا مع تطبيق الاختصار',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(3, 5), tag: 'خ_إشارة_الأكبر'),
          _Choice(label: _formatFracRaw(-18, 30), tag: 'خ_نسي_تبسيط'),
          _Choice(label: _formatFracRaw(-2, 10), tag: 'خ_اختصار_غير_صحيح'),
        ],
        difficulty: 6,
      );
    }

    final correct = _mulRat(_rat(3, 2), _rat(4, 9));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '1 1/2', 'b': '4/9'},
      promptAr: 'احسب ${_formatMixed(3, 2)} × ${_formatFrac(4, 9)}',
      explanationAr: 'حوّل العدد الكسري إلى كسر غير فعلي ثم اختصر',
      choices: [
        _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
        _Choice(label: _formatFracRaw(5, 9), tag: 'خ_تحويل_كسري_خطأ'),
        _Choice(label: _formatFracRaw(12, 18), tag: 'خ_نسي_تبسيط'),
        _Choice(label: _formatFracRaw(6, 9), tag: 'خ_اختصار_غير_صحيح'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _divReciprocal(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'basic_div',
      'int_div_frac',
      'negative_div',
      'mixed_div',
    ]);

    if (template == 'basic_div') {
      final correct = _divRat(_rat(3, 4), _rat(2, 5));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '3/4', 'b': '2/5'},
        promptAr: 'احسب ${_formatFrac(3, 4)} ÷ ${_formatFrac(2, 5)}',
        explanationAr: 'نقلب الكسر الثاني ثم نحول القسمة إلى ضرب',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(3 * 2, 4 * 5), tag: 'خ_نسي_القلب'),
          _Choice(label: _formatFracRaw(4 * 2, 3 * 5), tag: 'خ_قلب_الأول'),
          _Choice(label: _formatFracRaw(30, 16), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'int_div_frac') {
      final correct = _divRat(_rat(2, 1), _rat(3, 5));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 2, 'b': '3/5'},
        promptAr: 'احسب ${_formatInt(2)} ÷ ${_formatFrac(3, 5)}',
        explanationAr: 'حوّل العدد الصحيح إلى كسر ثم اقلب المقسوم عليه',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(6, 5), tag: 'خ_نسي_القلب'),
          _Choice(label: _formatFracRaw(5, 6), tag: 'خ_قلب_الأول'),
          _Choice(label: _formatFracRaw(10, 3), tag: 'خ_تحويل_كسري_خطأ'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'negative_div') {
      final correct = _divRat(_rat(-4, 9), _rat(2, 3));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '-4/9', 'b': '2/3'},
        promptAr: 'احسب ${_formatFrac(-4, 9)} ÷ ${_formatFrac(2, 3)}',
        explanationAr: 'اشارة الناتج سالبة لأن الإشارتين مختلفتان',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(-8, 27), tag: 'خ_نسي_القلب'),
          _Choice(label: _formatFracRaw(6, -4), tag: 'خ_قلب_الأول'),
          _Choice(label: _formatFracRaw(2, 3), tag: 'خ_إشارة_الأكبر'),
        ],
        difficulty: 6,
      );
    }

    final correct = _divRat(_rat(5, 2), _rat(3, 4));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '2 1/2', 'b': '3/4'},
      promptAr: 'احسب ${_formatMixed(5, 2)} ÷ ${_formatFrac(3, 4)}',
      explanationAr: 'حوّل العدد الكسري ثم اقلب الكسر الثاني',
      choices: [
        _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
        _Choice(label: _formatFracRaw(15, 8), tag: 'خ_نسي_القلب'),
        _Choice(label: _formatFracRaw(8, 15), tag: 'خ_قلب_الأول'),
        _Choice(label: _formatFracRaw(20, 6), tag: 'خ_نسي_تبسيط'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _compoundOps(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'paren_first',
      'one_over_frac',
      'one_to_kk',
      'dual_reciprocal',
    ]);

    if (template == 'paren_first') {
      final inside = _addRat(_rat(1, 2), _rat(1, 3));
      final correct = _mulRat(inside, _rat(6, 1));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '1/2', 'b': '1/3', 'c': 6},
        promptAr:
            'احسب (${_formatFrac(1, 2)} + ${_formatFrac(1, 3)}) × ${_formatInt(6)}',
        explanationAr: 'ننهي ما داخل القوس ثم نضرب في الخارج',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(5, 2), tag: 'خ_ترتيب_عمليات'),
          _Choice(label: _formatFracRaw(36, 5), tag: 'خ_واحد_على_كسر'),
          _Choice(label: _formatFracRaw(12, 5), tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'one_over_frac') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '2/5'},
        promptAr: 'احسب ${_formatInt(1)} ÷ ${_formatFrac(2, 5)}',
        explanationAr: 'واحد مقسوما على كسر يساوي مقلوب هذا الكسر',
        choices: [
          _Choice(label: _formatFracRaw(5, 2), tag: 'OK'),
          _Choice(label: _formatFracRaw(2, 5), tag: 'خ_نسي_القلب'),
          _Choice(label: _formatInt(5), tag: 'خ_واحد_على_كسر'),
          _Choice(label: _formatFracRaw(1, 10), tag: 'خ_قلب_الأول'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'one_to_kk') {
      final correct = _subRat(_addRat(_rat(1, 1), _rat(3, 4)), _rat(1, 2));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 1, 'b': '3/4', 'c': '1/2'},
        promptAr:
            'احسب ${_formatInt(1)} + ${_formatFrac(3, 4)} − ${_formatFrac(1, 2)}',
        explanationAr: 'حوّل الواحد إلى كسر مكافئ بالمقام المناسب ثم احسب',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(1, 4), tag: 'خ_ترتيب_عمليات'),
          _Choice(label: _formatFracRaw(7, 8), tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: _formatFracRaw(5, 6), tag: 'خ_جمع_المقامات'),
        ],
        difficulty: 7,
      );
    }

    final correct = _addRat(
      _divRat(_rat(1, 1), _rat(2, 7)),
      _divRat(_rat(1, 1), _rat(5, 2)),
    );
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'a': '2/7', 'b': '5/2'},
      promptAr:
          'احسب ${_formatInt(1)}⁄(${_formatFrac(2, 7)}) + ${_formatInt(1)}⁄(${_formatFrac(5, 2)})',
      explanationAr: 'واحد على كسر يعني قلبه ثم نجمع الناتجين',
      choices: [
        _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
        _Choice(label: _formatFracRaw(39, 14), tag: 'خ_واحد_على_كسر'),
        _Choice(label: _formatFracRaw(31, 10), tag: 'خ_نسي_القلب'),
        _Choice(label: _formatFracRaw(27, 10), tag: 'خ_ترتيب_عمليات'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _compareFractions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cross_cmp',
      'over_one',
      'sign_cmp',
      'dec_to_frac',
    ]);

    if (template == 'cross_cmp') {
      final left = _rat(5, 8);
      final right = _rat(3, 5);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '5/8', 'b': '3/5'},
        promptAr:
            'أي عبارة صحيحة: ${_formatFrac(left.n, left.d)} و ${_formatFrac(right.n, right.d)} ؟',
        explanationAr: 'بالضرب التبادلي: خمسة في خمسة أكبر من ثلاثة في ثمانية',
        choices: [
          _Choice(label: 'الأول أكبر', tag: 'OK'),
          _Choice(label: 'الثاني أكبر', tag: 'خ_ضرب_تبادلي_معكوس'),
          _Choice(label: 'متساويان', tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: 'الأول أصغر', tag: 'خ_إشارة_الأكبر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'over_one') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '9/8', 'b': '7/9', 'c': '4/5', 'd': '6/7'},
        promptAr: 'أي كسر أكبر من واحد؟',
        explanationAr: 'إذا كان البسط أكبر من المقام فالكسر أكبر من واحد',
        choices: [
          _Choice(label: _formatFracRaw(9, 8), tag: 'OK'),
          _Choice(label: _formatFracRaw(7, 9), tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: _formatFracRaw(4, 5), tag: 'خ_تحويل_كسري_خطأ'),
          _Choice(label: _formatFracRaw(6, 7), tag: 'خ_نسي_تبسيط'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'sign_cmp') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': '-2/3', 'b': '-3/4'},
        promptAr:
            'أي عدد أكبر: ${_formatFrac(-2, 3)} أم ${_formatFrac(-3, 4)} ؟',
        explanationAr: 'بين السالبين الأكبر هو الأقرب إلى الصفر',
        choices: [
          _Choice(label: 'الأول أكبر', tag: 'OK'),
          _Choice(label: 'الثاني أكبر', tag: 'خ_إشارة_الأكبر'),
          _Choice(label: 'متساويان', tag: 'خ_ضرب_تبادلي_معكوس'),
          _Choice(label: 'لا يمكن الحسم', tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'decimal': 0.75},
      promptAr: 'أي كسر يساوي ${_formatDecimal(0.75, 2)} ؟',
      explanationAr: 'سبعون جزءا وخمسة وسبعون من مئة تساوي ثلاثة على أربعة',
      choices: [
        _Choice(label: _formatFracRaw(3, 4), tag: 'OK'),
        _Choice(label: _formatFracRaw(7, 5), tag: 'خ_تحويل_كسري_خطأ'),
        _Choice(label: _formatFracRaw(75, 10), tag: 'خ_م_مشترك_خاطئ'),
        _Choice(label: _formatFracRaw(5, 7), tag: 'خ_ضرب_تبادلي_معكوس'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _betweenZeroOneRules(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'power_drop',
      'power_compare',
      'reciprocal_up',
      'ordering',
    ]);

    if (template == 'power_drop') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'s': '3/5'},
        promptAr: 'إذا كانت س = ${_formatFrac(3, 5)} فأي قيمة هي الأكبر؟',
        explanationAr:
            'عندما تكون س بين الصفر والواحد فإن مقلوبها أكبر من س ومن س أس اثنين',
        choices: [
          _Choice(label: '١⁄س', tag: 'OK'),
          _Choice(label: 'س', tag: 'خ_قاعدة_صفر_واحد_معكوسة'),
          _Choice(label: 'س أس ٢', tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: 'متساويات', tag: 'خ_واحد_على_كسر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'power_compare') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'s': '4/5'},
        promptAr: 'أي عبارة صحيحة إذا س = ${_formatFrac(4, 5)} ؟',
        explanationAr: 'زيادة الأس تقلل القيمة عندما تكون س بين الصفر والواحد',
        choices: [
          _Choice(label: 'س أس ٣ أصغر من س أس ٢', tag: 'OK'),
          _Choice(
            label: 'س أس ٣ أكبر من س أس ٢',
            tag: 'خ_قاعدة_صفر_واحد_معكوسة',
          ),
          _Choice(label: 'س أس ٣ يساوي س أس ٢', tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: 'س أس ٣ أكبر من واحد', tag: 'خ_واحد_على_كسر'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'reciprocal_up') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'s': '2/3'},
        promptAr: 'إذا كانت س = ${_formatFrac(2, 3)} فأي مقارنة صحيحة؟',
        explanationAr: 'مقلوب الكسر بين الصفر والواحد يكون أكبر منه',
        choices: [
          _Choice(label: '١⁄س أكبر من س', tag: 'OK'),
          _Choice(label: '١⁄س أصغر من س', tag: 'خ_قاعدة_صفر_واحد_معكوسة'),
          _Choice(label: '١⁄س يساوي س', tag: 'خ_واحد_على_كسر'),
          _Choice(label: 'س أكبر من واحد', tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'s': '1/4'},
      promptAr:
          'عندما س = ${_formatFrac(1, 4)} ما الترتيب الصحيح من الأكبر إلى الأصغر؟',
      explanationAr: 'في هذا المجال يكون المقلوب هو الأكبر ثم س ثم س أس اثنين',
      choices: [
        _Choice(label: '١⁄س ثم س ثم س أس ٢', tag: 'OK'),
        _Choice(label: 'س ثم ١⁄س ثم س أس ٢', tag: 'خ_قاعدة_صفر_واحد_معكوسة'),
        _Choice(label: 'س أس ٢ ثم س ثم ١⁄س', tag: 'خ_م_مشترك_خاطئ'),
        _Choice(label: 'س ثم س أس ٢ ثم ١⁄س', tag: 'خ_واحد_على_كسر'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _fractionEquations(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'one_over_x',
      'simple_linear',
      'zero_fraction',
      'goal_transform',
    ]);

    if (template == 'one_over_x') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'left': '1/x', 'right': 2},
        promptAr: 'حل المعادلة: ${_formatInt(1)}⁄س = ${_formatInt(2)}',
        explanationAr: 'إذا كان واحد على س يساوي اثنين فإن س يساوي نصفا',
        choices: [
          _Choice(label: _formatFracRaw(1, 2), tag: 'OK'),
          _Choice(label: _formatInt(2), tag: 'خ_واحد_على_س_فخ'),
          _Choice(label: _formatInt(1), tag: 'خ_نسي_القلب'),
          _Choice(label: _formatFracRaw(2, 1), tag: 'خ_قلب_الأول'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'simple_linear') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'den': 5, 'rhs': 3},
        promptAr: 'حل المعادلة: س⁄${_formatInt(5)} = ${_formatInt(3)}',
        explanationAr: 'نضرب الطرفين في خمسة لعزل س',
        choices: [
          _Choice(label: _formatInt(15), tag: 'OK'),
          _Choice(label: _formatFracRaw(3, 5), tag: 'خ_ترتيب_عمليات'),
          _Choice(label: _formatInt(8), tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: _formatInt(5), tag: 'خ_تحويل_كسري_خطأ'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'zero_fraction') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'expr': 'x-3', 'den': 4},
        promptAr:
            'حل المعادلة: (س − ${_formatInt(3)})⁄${_formatInt(4)} = ${_formatInt(0)}',
        explanationAr: 'الكسر يساوي صفرا عندما يكون البسط صفرا والمقام غير صفر',
        choices: [
          _Choice(label: _formatInt(3), tag: 'OK'),
          _Choice(label: _formatInt(0), tag: 'خ_واحد_على_س_فخ'),
          _Choice(label: _formatInt(4), tag: 'خ_م_مشترك_خاطئ'),
          _Choice(label: _formatInt(-3), tag: 'خ_ترتيب_عمليات'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'lhsCoef': 3, 'rhs': 9, 'factor': '10/3'},
      promptAr:
          'إذا كانت ${_formatInt(3)}س = ${_formatInt(9)} فأي معادلة مكافئة صحيحة بعد الضرب في ${_formatFracRaw(10, 3)} ؟',
      explanationAr:
          'الضرب في نفس العدد للطرفين يحافظ على التكافؤ: عشرة س تساوي ثلاثين',
      choices: [
        _Choice(label: '${_formatInt(10)}س = ${_formatInt(30)}', tag: 'OK'),
        _Choice(
          label: '${_formatInt(10)}س = ${_formatInt(9)}',
          tag: 'خ_ترتيب_عمليات',
        ),
        _Choice(
          label: '${_formatInt(3)}س = ${_formatInt(30)}',
          tag: 'خ_م_مشترك_خاطئ',
        ),
        _Choice(
          label: '${_formatInt(10)}س = ${_formatInt(27)}',
          tag: 'خ_واحد_على_س_فخ',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _wordProblems(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cake_remainder',
      'diagram_parts',
      'tank_fill',
      'distribution',
    ]);

    if (template == 'cake_remainder') {
      final correct = _subRat(_rat(1, 1), _rat(3, 8));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'used': '3/8'},
        promptAr: 'أكلت ندى ${_formatFrac(3, 8)} من الكعكة. ما الكسر المتبقي؟',
        explanationAr: 'المتبقي يساوي الكل ناقص الجزء المستهلك',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(3, 8), tag: 'خ_المتبقي_خاطئ'),
          _Choice(label: _formatFracRaw(11, 8), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(5, 16), tag: 'خ_تجزئة_رسم_خاطئة'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'diagram_parts') {
      final shaded = _rat(9, 12);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'total': 12, 'shaded': 9},
        promptAr:
            'رسم مقسم إلى ${_formatInt(12)} أجزاء متساوية، مظلل منها ${_formatInt(9)} أجزاء. ما الكسر في أبسط صورة؟',
        explanationAr: 'النسبة هي تسعة من اثني عشر ثم نختصر إلى ثلاثة من أربعة',
        choices: [
          _Choice(label: _formatFrac(shaded.n, shaded.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(9, 12), tag: 'خ_نسي_تبسيط'),
          _Choice(label: _formatFracRaw(3, 12), tag: 'خ_تجزئة_رسم_خاطئة'),
          _Choice(label: _formatFracRaw(9, 3), tag: 'خ_م_مشترك_خاطئ'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'tank_fill') {
      final correct = _addRat(_rat(2, 5), _rat(1, 4));
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'first': '2/5', 'second': '1/4'},
        promptAr:
            'خزان امتلأ أولاً بمقدار ${_formatFrac(2, 5)} من سعته، ثم أضيف ${_formatFrac(1, 4)} من السعة. كم صار ممتلئا؟',
        explanationAr: 'نحول إلى مقام مشترك ثم نجمع الكسرين',
        choices: [
          _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
          _Choice(label: _formatFracRaw(3, 9), tag: 'خ_جمع_المقامات'),
          _Choice(label: _formatFracRaw(3, 5), tag: 'خ_توحيد_مقام_نسي_بسط'),
          _Choice(label: _formatFracRaw(7, 20), tag: 'خ_المتبقي_خاطئ'),
        ],
        difficulty: 6,
      );
    }

    final correct = _divRat(_rat(3, 4), _rat(3, 1));
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'total': '3/4', 'cups': 3},
      promptAr:
          'لدينا ${_formatFrac(3, 4)} لتر عصير يوزع بالتساوي على ${_formatInt(3)} أكواب. كم نصيب كل كوب؟',
      explanationAr: 'التوزيع بالتساوي يعني قسمة الكمية على عدد الأكواب',
      choices: [
        _Choice(label: _formatFrac(correct.n, correct.d), tag: 'OK'),
        _Choice(label: _formatFracRaw(9, 4), tag: 'خ_المتبقي_خاطئ'),
        _Choice(label: _formatFracRaw(3, 12), tag: 'خ_نسي_تبسيط'),
        _Choice(label: _formatFracRaw(4, 9), tag: 'خ_نسي_القلب'),
      ],
      difficulty: 6,
    );
  }

  int _gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = y;
      y = x % y;
      x = t;
    }
    return x == 0 ? 1 : x;
  }

  int _lcm(int a, int b) => ((a * b).abs()) ~/ _gcd(a, b);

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

  _Rat _rat(int n, int d) {
    if (d == 0) throw ArgumentError('مقام يساوي صفرا');
    final sign = d < 0 ? -1 : 1;
    final nn = n * sign;
    final dd = d.abs();
    final g = _gcd(nn, dd);
    return _Rat(n: nn ~/ g, d: dd ~/ g);
  }

  _Rat _addRat(_Rat a, _Rat b) => _rat(a.n * b.d + b.n * a.d, a.d * b.d);

  _Rat _subRat(_Rat a, _Rat b) => _rat(a.n * b.d - b.n * a.d, a.d * b.d);

  _Rat _mulRat(_Rat a, _Rat b) => _rat(a.n * b.n, a.d * b.d);

  _Rat _divRat(_Rat a, _Rat b) {
    if (b.n == 0) throw ArgumentError('قسمة على صفر');
    return _rat(a.n * b.d, a.d * b.n);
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

  String _formatFrac(int n, int d) {
    final s = _rat(n, d);
    if (s.d == 1) {
      return _formatInt(s.n);
    }
    final sign = s.n < 0 ? '−' : '';
    return '$sign${_formatInt(s.n.abs())}⁄${_formatInt(s.d)}';
  }

  String _formatFracRaw(int n, int d) {
    if (d == 0) throw ArgumentError('مقام صفر');
    final sign = n * d < 0 ? '−' : '';
    return '$sign${_formatInt(n.abs())}⁄${_formatInt(d.abs())}';
  }

  String _formatMixed(int n, int d) {
    final s = _rat(n, d);
    final sign = s.n < 0 ? '−' : '';
    final absN = s.n.abs();
    if (absN < s.d) {
      return _formatFrac(s.n, s.d);
    }
    final whole = absN ~/ s.d;
    final rem = absN % s.d;
    if (rem == 0) {
      return '$sign${_formatInt(whole)}';
    }
    return '$sign${_formatInt(whole)} ${_formatInt(rem)}⁄${_formatInt(s.d)}';
  }

  String _formatDecimal(double value, int digits) {
    if (!value.isFinite || value.isNaN) {
      throw ArgumentError('عشري غير صالح');
    }
    final sign = value < 0 ? '−' : '';
    final fixed = value.abs().toStringAsFixed(digits);
    final parts = fixed.split('.');
    final whole = parts[0];
    final frac = parts.length > 1 ? parts[1] : '';
    return frac.isNotEmpty
        ? '$sign${_toArabicDigits(whole)}٫${_toArabicDigits(frac)}'
        : '$sign${_toArabicDigits(whole)}';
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
    final raw = kMaaserFractionsReplayJsonByKey[key];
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
}

class _Choice {
  const _Choice({required this.label, required this.tag});

  final String label;
  final String tag;
}

class _Rat {
  const _Rat({required this.n, required this.d});

  final int n;
  final int d;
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
