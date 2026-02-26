import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_quick_ops_playbook_replay.dart';

class MaaserQuickOpsPlaybookEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserQuickOpsPlaybook';
  static const List<String> _fallbackWords = <String>[
    'أول',
    'ثان',
    'ثالث',
    'رابع',
    'خامس',
  ];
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
      'axis_decision_gate' => _decisionGate(context, rng),
      'axis_shortcuts' => _shortcuts(context, rng),
      'axis_division_workflows' => _divisionWorkflows(context, rng),
      'axis_decompose_7_11' => _decompose711(context, rng),
      'axis_canceling_fractions' => _cancelingFractions(context, rng),
      'axis_harmonization' => _harmonization(context, rng),
      'axis_divisibility' => _divisibility(context, rng),
      'axis_primes_factorization' => _primesFactorization(context, rng),
      'axis_remainders_contracts' => _remaindersContracts(context, rng),
      'axis_counting_units' => _countingUnits(context, rng),
      'axis_conversions' => _conversions(context, rng),
      _ => _decisionGate(context, rng),
    };
  }

  FoundationGeneratedItem _decisionGate(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'dg_shortcuts',
      'dg_remainders',
      'dg_conversions',
    ]);
    if (template == 'dg_shortcuts') {
      return _buildItemWithChoices(
        context,
        template,
        'سؤال يطلب قسمة عدد كبير على خمس وعشرين بسرعة ذهنية، ما الاستراتيجية الأنسب؟',
        'هنا الأسرع هو اختصار القسمة على خمس وعشرين بتحويلها إلى قسمة على مئة ثم ضرب',
        {'template': template, 'strategy': 'shortcuts'},
        const [
          _Choice(label: 'اختصارات الضرب والقسمة', tag: 'OK'),
          _Choice(label: 'قواعد القابلية', tag: 'خ_اختيار_استراتيجية_خاطئة'),
          _Choice(label: 'البواقي والعكس', tag: 'خ_خلط_باقي_ونتيجة'),
          _Choice(label: 'التحويلات والمقارنات', tag: 'خ_خطأ_تحويل_وحدات'),
        ],
        4,
      );
    }
    if (template == 'dg_remainders') {
      return _buildItemWithChoices(
        context,
        template,
        'المطلوب باقي قسمة عدد على سبعة بسرعة، ما المحور الأنسب؟',
        'عند طلب الباقي نبدأ مباشرة بمحور البواقي والعكس',
        {'template': template, 'strategy': 'remainders'},
        const [
          _Choice(label: 'البواقي والعكس', tag: 'OK'),
          _Choice(label: 'اختصار الكسور', tag: 'خ_اختيار_استراتيجية_خاطئة'),
          _Choice(label: 'مسارات القسمة', tag: 'خ_خلط_ضرب_وقسمة'),
          _Choice(label: 'الأوليات والتحليل', tag: 'خ_فلترة_أولية_ضعيفة'),
        ],
        4,
      );
    }
    return _buildItemWithChoices(
      context,
      template,
      'السؤال يحول من كيلومتر إلى متر ثم يقارن، ما الاستراتيجية الأقرب؟',
      'التحويل إلى وحدة موحدة هو البداية الصحيحة',
      {'template': template, 'strategy': 'conversions'},
      const [
        _Choice(label: 'التحويلات والمقارنات', tag: 'OK'),
        _Choice(label: 'قواعد القابلية', tag: 'خ_اختيار_استراتيجية_خاطئة'),
        _Choice(label: 'اختصارات الضرب والقسمة', tag: 'خ_خطأ_تقريب'),
        _Choice(label: 'كم داخل كم', tag: 'خ_نسي_العدد_الصحيح_فقط'),
      ],
      4,
    );
  }

  String _pickTemplate(
    FoundationGenerationContext context,
    List<String> templates,
  ) {
    final rng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        'tpl',
      ]),
    );
    return templates[_rngIntRange(rng, 0, templates.length - 1)];
  }

  List<_Choice> _normalizeFourChoices(List<_Choice> choices) {
    if (choices.length != 4) {
      throw StateError('عدد الخيارات يجب أن يساوي أربعة');
    }
    final out = <_Choice>[];
    final used = <String>{};
    for (var i = 0; i < choices.length; i++) {
      final base = choices[i];
      var label = base.label;
      var hop = 0;
      while (used.contains(label) || label.trim().isEmpty) {
        final suffix = _fallbackWords[(hop + i) % _fallbackWords.length];
        label = '${base.label} $suffix'.trim();
        hop += 1;
      }
      used.add(label);
      out.add(_Choice(label: label, tag: base.tag));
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

  FoundationGeneratedItem _buildItemWithChoices(
    FoundationGenerationContext context,
    String templateId,
    String promptAr,
    String explanationAr,
    Map<String, Object?> params,
    List<_Choice> choices,
    int difficulty,
  ) {
    final shuffleRng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
        'shuffle',
      ]),
    );
    final normalized = _normalizeFourChoices(choices);
    final shuffled = _shuffleChoices(normalized, shuffleRng);
    final correctIndex = shuffled.indexWhere((c) => c.tag == 'OK');
    return FoundationGeneratedItem(
      itemId:
          'itm:$_engineId:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      promptAr: promptAr,
      choicesAr: shuffled.map((c) => c.label).toList(growable: false),
      correctIndex: correctIndex < 0 ? 0 : correctIndex,
      explanationAr: explanationAr,
      distractorTags: shuffled.map((c) => c.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
      params: params,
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

  FoundationGeneratedItem _shortcuts(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const ['sc_mul_25', 'sc_div_5']);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'sc_mul_25') {
      final n = _rngIntRange(rng, 12, 48) * 4;
      final correct = n * 25;
      final miss25 = n * 5;
      final place = (correct / 10).floor();
      final wrongOp = n + 25;
      return _buildItemWithChoices(
        context,
        template,
        '${_formatInt(n)} × ${_formatInt(25)} يساوي كم؟',
        'الضرب في خمس وعشرين يساوي القسمة على أربعة ثم الضرب في مئة',
        {'n': n, 'k': 25},
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(miss25), tag: 'خ_نسي_عامل_٥_أو_٢٥'),
          _Choice(label: _formatInt(place), tag: 'خ_خطأ_تحريك_الفاصلة'),
          _Choice(label: _formatInt(wrongOp), tag: 'خ_خلط_ضرب_وقسمة'),
        ],
        5,
      );
    }
    final n = _rngIntRange(rng, 25, 150);
    final correct = n * 2;
    final wrongDiv = (n / 2).floor();
    final place = n * 20;
    final missZero = n;
    return _buildItemWithChoices(
      context,
      template,
      '${_formatInt(n)} ÷ ${_formatInt(5)} يساوي كم؟',
      'القسمة على خمسة تكافئ الضرب في اثنين ثم القسمة على عشرة',
      {'n': n, 'd': 5},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongDiv), tag: 'خ_خلط_ضرب_وقسمة'),
        _Choice(label: _formatInt(place), tag: 'خ_خطأ_تحريك_الفاصلة'),
        _Choice(label: _formatInt(missZero), tag: 'خ_نسي_إنزال_الأصفار'),
      ],
      5,
    );
  }

  String _toArabicDigitsFromString(String raw) {
    final out = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        out.write(_digits[code - 48]);
      } else if (ch == '.') {
        out.write('٫');
      } else if (ch == ',') {
        out.write('٬');
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  String _formatInt(int n) {
    final sign = n < 0 ? '−' : '';
    return '$sign${_toArabicDigitsFromString('${n.abs()}')}';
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

  String _formatFrac(int num, int den) {
    if (den == 0) throw ArgumentError('مقام صفر');
    final sign = num * den < 0 ? '−' : '';
    final nn = num.abs();
    final dd = den.abs();
    final g = _gcd(nn, dd);
    return '$sign${_formatInt(nn ~/ g)}⁄${_formatInt(dd ~/ g)}';
  }

  FoundationGeneratedItem _divisionWorkflows(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const ['dw_decompose', 'dw_zeros']);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'dw_decompose') {
      final q = _rngIntRange(rng, 12, 40);
      final d = _rngIntRange(rng, 3, 9);
      final n = q * d;
      final wrongPlus = q + d;
      final wrongPlace = q * 10;
      final wrongVal = q - 1 < 1 ? 1 : q - 1;
      return _buildItemWithChoices(
        context,
        template,
        '${_formatInt(n)} ÷ ${_formatInt(d)} يساوي كم؟',
        'اختر تجزئة مناسبة للمقسوم تسه ل القسمة المباشرة',
        {'n': n, 'd': d},
        [
          _Choice(label: _formatInt(q), tag: 'OK'),
          _Choice(label: _formatInt(wrongPlus), tag: 'خ_خلط_ضرب_وقسمة'),
          _Choice(label: _formatInt(wrongPlace), tag: 'خ_نسي_قيمة_الخانة'),
          _Choice(label: _formatInt(wrongVal), tag: 'خ_خطأ_تجزئة_العدد'),
        ],
        6,
      );
    }
    final base = _rngIntRange(rng, 12, 80);
    final n = base * 100;
    const d = 25;
    final correct = base * 4;
    final missZero = base;
    final wrong25 = base * 25;
    final wrongMinus = correct - 4 < 1 ? 1 : correct - 4;
    return _buildItemWithChoices(
      context,
      template,
      '${_formatInt(n)} ÷ ${_formatInt(d)} يساوي كم؟',
      'وجود أصفار كثيرة يدعم تحويل القسمة إلى قسمة على مئة ثم ضرب',
      {'n': n, 'd': d},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(missZero), tag: 'خ_نسي_إنزال_الأصفار'),
        _Choice(label: _formatInt(wrong25), tag: 'خ_نسي_عامل_٥_أو_٢٥'),
        _Choice(label: _formatInt(wrongMinus), tag: 'خ_نسي_قيمة_الخانة'),
      ],
      6,
    );
  }

  FoundationGeneratedItem _decompose711(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const ['d711_mul11', 'd711_mul7']);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'd711_mul11') {
      final n = _rngIntRange(rng, 21, 89);
      final correct = n * 11;
      final wrong10 = n * 10;
      final wrong12 = n * 12;
      final wrongAdd = n + 11;
      return _buildItemWithChoices(
        context,
        template,
        '${_formatInt(n)} × ${_formatInt(11)} يساوي كم؟',
        'اضرب في عشرة ثم أضف العدد نفسه',
        {'n': n, 'k': 11},
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(wrong10), tag: 'خ_خطأ_تجزئة_العدد'),
          _Choice(label: _formatInt(wrong12), tag: 'خ_خطأ_قاعدة_١١'),
          _Choice(label: _formatInt(wrongAdd), tag: 'خ_خلط_ضرب_وقسمة'),
        ],
        6,
      );
    }
    final n = _rngIntRange(rng, 12, 60);
    final correct = n * 7;
    final wrong6 = n * 6;
    final wrong8 = n * 8;
    final wrongAdd = n + 7;
    return _buildItemWithChoices(
      context,
      template,
      '${_formatInt(n)} × ${_formatInt(7)} يساوي كم؟',
      'استخدم سبعة تساوي خمسة زائد اثنان أو عشرة ناقص ثلاثة',
      {'n': n, 'k': 7},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrong6), tag: 'خ_خطأ_قاعدة_٧'),
        _Choice(label: _formatInt(wrong8), tag: 'خ_خطأ_تجزئة_العدد'),
        _Choice(label: _formatInt(wrongAdd), tag: 'خ_خلط_ضرب_وقسمة'),
      ],
      6,
    );
  }

  FoundationGeneratedItem _cancelingFractions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cf_simplify',
      'cf_cancel_prod',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'cf_simplify') {
      final g = _rngIntRange(rng, 2, 9);
      final a = _rngIntRange(rng, 2, 8);
      final b = _rngIntRange(rng, 2, 8);
      final num = a * g;
      final den = b * g;
      final correct = _formatFrac(num, den);
      final noCancel = _formatFrac(num, den).replaceAll('⁄', ' على ');
      final wrongFlip = _formatFrac(den, num);
      final wrongHalf = _formatFrac(a, den);
      return _buildItemWithChoices(
        context,
        template,
        'ما تبسيط ${_formatFrac(num, den)} ؟',
        'اقسم البسط والمقام على العامل المشترك الأكبر',
        {'num': num, 'den': den},
        [
          _Choice(label: correct, tag: 'OK'),
          _Choice(label: noCancel, tag: 'خ_خطأ_اختصار_مشترك'),
          _Choice(label: wrongFlip, tag: 'خ_خطأ_اختصار_مشترك'),
          _Choice(label: wrongHalf, tag: 'خ_خطأ_تجزئة_العدد'),
        ],
        7,
      );
    }
    final a = _rngIntRange(rng, 2, 9);
    final b = _rngIntRange(rng, 2, 9);
    final c = _rngIntRange(rng, 2, 9);
    final num1 = a * c;
    final den1 = b;
    final num2 = b;
    final den2 = c;
    final correct = _formatInt(a);
    final wrongMul = _formatInt(a * b);
    final wrongNoCancel = _formatFrac(num1 * num2, den1 * den2);
    final wrongFlip = _formatFrac(den1 * den2, num1 * num2);
    return _buildItemWithChoices(
      context,
      template,
      'احسب ${_formatFrac(num1, den1)} × ${_formatFrac(num2, den2)} بعد الاختصار',
      'اختصر المتشابه قبل الضرب فتتبسط المسألة مباشرة',
      {'num1': num1, 'den1': den1, 'num2': num2, 'den2': den2},
      [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: wrongMul, tag: 'خ_خطأ_اختصار_مشترك'),
        _Choice(label: wrongNoCancel, tag: 'خ_خطأ_اختصار_مشترك'),
        _Choice(label: wrongFlip, tag: 'خ_خطأ_اختصار_مشترك'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _harmonization(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'hz_round_mul',
      'hz_round_div',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'hz_round_mul') {
      final a = _rngIntRange(rng, 91, 109);
      final b = _rngIntRange(rng, 18, 32);
      final ra = a < 100 ? 100 : 110;
      final rb = b < 25 ? 20 : 30;
      final correct = ra * rb;
      final wrongNoRound = a * b;
      final wrongOneSide = ra * b;
      final wrongMove = (correct / 10).floor();
      return _buildItemWithChoices(
        context,
        template,
        'تقريبا كم يساوي ${_formatInt(a)} × ${_formatInt(b)} ؟',
        'قرب العاملين إلى قيم متناغمة سهلة ثم اضرب',
        {'a': a, 'b': b, 'ra': ra, 'rb': rb},
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(wrongNoRound), tag: 'خ_خطأ_تقريب'),
          _Choice(label: _formatInt(wrongOneSide), tag: 'خ_خطأ_تقريب'),
          _Choice(label: _formatInt(wrongMove), tag: 'خ_خطأ_تحريك_الفاصلة'),
        ],
        6,
      );
    }
    final a = _rngIntRange(rng, 360, 640);
    final b = _rngIntRange(rng, 18, 32);
    final ra = ((a / 100).round()) * 100;
    final rb = b < 25 ? 20 : 30;
    final correct = (ra / rb).round();
    final wrongExact = (a / b).round();
    final wrongMul = (ra * rb).round();
    final wrongMove = ((correct * 10).round()) < 1 ? 1 : (correct * 10).round();
    return _buildItemWithChoices(
      context,
      template,
      'تقريبا كم يساوي ${_formatInt(a)} ÷ ${_formatInt(b)} ؟',
      'قرب المقسوم والمقسوم عليه إلى أعداد متناغمة ثم اقسم',
      {'a': a, 'b': b, 'ra': ra, 'rb': rb},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongExact), tag: 'خ_خطأ_تقريب'),
        _Choice(label: _formatInt(wrongMul), tag: 'خ_خلط_ضرب_وقسمة'),
        _Choice(label: _formatInt(wrongMove), tag: 'خ_خطأ_تحريك_الفاصلة'),
      ],
      6,
    );
  }

  FoundationGeneratedItem _divisibility(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'dv_pick_rule',
      'dv_yes_no',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    const ruleSet = <int>[2, 3, 4, 5, 6, 8, 9, 11];
    final divisor = ruleSet[_rngIntRange(rng, 0, ruleSet.length - 1)];
    if (template == 'dv_pick_rule') {
      final base = _rngIntRange(rng, 12, 70);
      final correctNumber = base * divisor;
      final wrongA = correctNumber + 1;
      final wrongB = correctNumber + 2;
      final wrongC = correctNumber + 3;
      final codeMap = <int, String>{
        2: 'خ_خطأ_قاعدة_٢',
        3: 'خ_خطأ_قاعدة_٣',
        4: 'خ_خطأ_قاعدة_٤',
        5: 'خ_خطأ_قاعدة_٥',
        6: 'خ_خطأ_قاعدة_٦',
        7: 'خ_خطأ_قاعدة_٧',
        8: 'خ_خطأ_قاعدة_٨',
        9: 'خ_خطأ_قاعدة_٩',
        11: 'خ_خطأ_قاعدة_١١',
      };
      final code = codeMap[divisor] ?? 'خ_خطأ_قاعدة_٣';
      return _buildItemWithChoices(
        context,
        template,
        'أي عدد يقبل القسمة على ${_formatInt(divisor)} ؟',
        'اختبر القاعدة المناسبة بدل القسمة المطولة',
        {'divisor': divisor, 'base': base},
        [
          _Choice(label: _formatInt(correctNumber), tag: 'OK'),
          _Choice(label: _formatInt(wrongA), tag: code),
          _Choice(label: _formatInt(wrongB), tag: code),
          _Choice(label: _formatInt(wrongC), tag: code),
        ],
        7,
      );
    }
    final q = _rngIntRange(rng, 12, 40);
    final n = q * 11;
    return _buildItemWithChoices(
      context,
      template,
      'هل ${_formatInt(n)} يقبل القسمة على ${_formatInt(11)} ؟',
      'مجموع منازل الفردي ومنازل الزوجي وفارقها يحدد القابلية لأحد عشر',
      {'n': n, 'd': 11},
      const [
        _Choice(label: 'نعم', tag: 'OK'),
        _Choice(label: 'لا', tag: 'خ_خطأ_قاعدة_١١'),
        _Choice(label: 'نعم بالتقريب', tag: 'خ_خطأ_قاعدة_١١'),
        _Choice(label: 'غير محدد', tag: 'خ_فلترة_أولية_ضعيفة'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _primesFactorization(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'pf_prime_check',
      'pf_factorization',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'pf_prime_check') {
      const primes = <int>[11, 13, 17, 19, 23, 29];
      final p = primes[_rngIntRange(rng, 0, primes.length - 1)];
      final c1 = p * 3;
      final c2 = p * 5;
      const c3 = 1;
      return _buildItemWithChoices(
        context,
        template,
        'أي عدد أولي مما يأتي؟',
        'العدد الأولي لا يقبل القسمة إلا على واحد ونفسه',
        {'p': p},
        [
          _Choice(label: _formatInt(p), tag: 'OK'),
          _Choice(label: _formatInt(c1), tag: 'خ_فلترة_أولية_ضعيفة'),
          _Choice(label: _formatInt(c2), tag: 'خ_فلترة_أولية_ضعيفة'),
          _Choice(label: _formatInt(c3), tag: 'خ_اعتبار_١_أولي'),
        ],
        7,
      );
    }
    final a = _rngIntRange(rng, 2, 9);
    final b = _rngIntRange(rng, 2, 9);
    final n = a * b;
    final correct = '${_formatInt(a)} × ${_formatInt(b)}';
    final wrongPlus = '${_formatInt(a + b)} × ${_formatInt(1)}';
    final wrongSwap = '${_formatInt(n)} × ${_formatInt(1)}';
    final wrongLcm = '${_formatInt(a * b * 2)} × ${_formatInt(1)}';
    return _buildItemWithChoices(
      context,
      template,
      'أي تحليل صحيح للعدد ${_formatInt(n)} إلى عوامل أولية؟',
      'فكك العدد إلى حاصل ضرب عوامل أولية فقط',
      {'n': n, 'a': a, 'b': b},
      [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: wrongPlus, tag: 'خ_خطأ_تحليل_لعوامل'),
        _Choice(label: wrongSwap, tag: 'خ_فلترة_أولية_ضعيفة'),
        _Choice(label: wrongLcm, tag: 'خ_خطأ_م_م_أ'),
      ],
      8,
    );
  }

  FoundationGeneratedItem _remaindersContracts(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const ['rm_basic', 'rm_reverse']);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'rm_basic') {
      final d = _rngIntRange(rng, 3, 12);
      final q = _rngIntRange(rng, 5, 40);
      final r = _rngIntRange(rng, 1, (d - 1) < 1 ? 1 : (d - 1));
      final n = q * d + r;
      final wrongQ = q;
      final wrongDiff = d - r;
      final wrongMul = q * d;
      return _buildItemWithChoices(
        context,
        template,
        'ما باقي قسمة ${_formatInt(n)} على ${_formatInt(d)} ؟',
        'الباقي يساوي العدد ناقص أقرب مضاعف أصغر للمقسوم عليه',
        {'n': n, 'd': d, 'q': q, 'r': r},
        [
          _Choice(label: _formatInt(r), tag: 'OK'),
          _Choice(label: _formatInt(wrongQ), tag: 'خ_خلط_باقي_ونتيجة'),
          _Choice(label: _formatInt(wrongDiff), tag: 'خ_خطأ_أقرب_مضاعف'),
          _Choice(label: _formatInt(wrongMul), tag: 'خ_خلط_باقي_ونتيجة'),
        ],
        8,
      );
    }
    final d = _rngIntRange(rng, 4, 12);
    final q = _rngIntRange(rng, 6, 20);
    final r = _rngIntRange(rng, 1, (d - 1) < 1 ? 1 : (d - 1));
    final n = q * d + r;
    final wrongNoR = q * d;
    final wrongSum = q + d + r;
    final wrongSub = q * d - r;
    return _buildItemWithChoices(
      context,
      template,
      'عدد إذا قسم على ${_formatInt(d)} كان الخارج ${_formatInt(q)} والباقي ${_formatInt(r)}، ما العدد؟',
      'اعكس العملية بالصيغة العدد يساوي المقسوم عليه × الخارج زائد الباقي',
      {'d': d, 'q': q, 'r': r},
      [
        _Choice(label: _formatInt(n), tag: 'OK'),
        _Choice(label: _formatInt(wrongNoR), tag: 'خ_نسي_عكس_العمليات'),
        _Choice(label: _formatInt(wrongSum), tag: 'خ_خلط_باقي_ونتيجة'),
        _Choice(label: _formatInt(wrongSub), tag: 'خ_نسي_عكس_العمليات'),
      ],
      8,
    );
  }

  FoundationGeneratedItem _countingUnits(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cu_how_many_in',
      'cu_fraction_in_fraction',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'cu_how_many_in') {
      final total = _rngIntRange(rng, 30, 180);
      final unit = _rngIntRange(rng, 3, 12);
      final correct = (total / unit).floor();
      final wrongRound = (total / unit).round();
      final wrongCeil = (total / unit).ceil();
      final wrongMul = total * unit;
      return _buildItemWithChoices(
        context,
        template,
        'كم ${_formatInt(unit)} داخل ${_formatInt(total)} ؟',
        'احسب القسمة وخذ الجزء الصحيح إذا كان السؤال عد وحدات كاملة',
        {'total': total, 'unit': unit},
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(wrongRound), tag: 'خ_نسي_العدد_الصحيح_فقط'),
          _Choice(label: _formatInt(wrongCeil), tag: 'خ_نسي_العدد_الصحيح_فقط'),
          _Choice(label: _formatInt(wrongMul), tag: 'خ_خلط_ضرب_وقسمة'),
        ],
        7,
      );
    }
    final a = _rngIntRange(rng, 3, 12);
    final b = _rngIntRange(rng, 2, 9);
    final c = _rngIntRange(rng, 2, 9);
    final d = _rngIntRange(rng, 2, 9);
    final ratio = (a * d) / (b * c);
    final correct = ratio.floor();
    final wrongExact = ratio.round();
    final wrongInvert = ((b * c) / ((a * d) < 1 ? 1 : (a * d))).floor();
    final wrongFrac = _formatFrac(a * d, b * c);
    return _buildItemWithChoices(
      context,
      template,
      'ما الجزء الصحيح من ${_formatFrac(a, b)} ÷ ${_formatFrac(c, d)} ؟',
      'حوّل القسمة إلى ضرب بالمقلوب ثم استخرج الجزء الصحيح فقط',
      {'a': a, 'b': b, 'c': c, 'd': d},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongExact), tag: 'خ_نسي_العدد_الصحيح_فقط'),
        _Choice(label: _formatInt(wrongInvert), tag: 'خ_خطأ_كسر_داخل_كسر'),
        _Choice(label: wrongFrac, tag: 'خ_نسي_العدد_الصحيح_فقط'),
      ],
      8,
    );
  }

  FoundationGeneratedItem _conversions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _pickTemplate(context, const [
      'cv_metric',
      'cv_square_cube',
    ]);
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    if (template == 'cv_metric') {
      final km = _rngIntRange(rng, 2, 18);
      final correct = km * 1000;
      final wrong100 = km * 100;
      final wrong10000 = km * 10000;
      final wrongSame = km;
      return _buildItemWithChoices(
        context,
        template,
        'كم متر في ${_formatInt(km)} كيلومتر؟',
        'كل كيلومتر يساوي ألف متر',
        {'km': km},
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(wrong100), tag: 'خ_خطأ_تحويل_وحدات'),
          _Choice(label: _formatInt(wrong10000), tag: 'خ_خطأ_تحويل_وحدات'),
          _Choice(label: _formatInt(wrongSame), tag: 'خ_خطأ_تحويل_وحدات'),
        ],
        7,
      );
    }
    final m = _rngIntRange(rng, 2, 12);
    final correct = m * m;
    final wrongCube = m * m * m;
    final wrongDouble = m * 2;
    final wrongSame = m;
    return _buildItemWithChoices(
      context,
      template,
      'مساحة مربع طول ضلعه ${_formatInt(m)} متر تساوي كم متر مربع؟',
      'المساحة في المربع تساوي طول الضلع × طول الضلع',
      {'m': m},
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongCube), tag: 'خ_خطأ_مربع_ومكعب'),
        _Choice(label: _formatInt(wrongDouble), tag: 'خ_خطأ_تحويل_وحدات'),
        _Choice(label: _formatInt(wrongSame), tag: 'خ_خطأ_تحويل_وحدات'),
      ],
      7,
    );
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
    final raw = kMaaserQuickOpsReplayJsonByKey[key];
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
