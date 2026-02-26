import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_equations_algebra_replay.dart';

class MaaserEquationsAlgebraEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserEquationsAlgebra';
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
      'decisionGate' => _decisionGate(context, rng),
      'linearBalance' => _linearBalance(context, rng),
      'solutionCountIdentity' => _solutionCountIdentity(context, rng),
      'fractionsEquations' => _fractionsEquations(context, rng),
      'placeValueAddition' => _placeValueAddition(context, rng),
      'systemsElimination' => _systemsElimination(context, rng),
      'compareReasoning' => _compareReasoning(context, rng),
      'inequalities' => _inequalities(context, rng),
      'sightCancel' => _sightCancel(context, rng),
      'algebraIdentities' => _algebraIdentities(context, rng),
      'slopeLines' => _slopeLines(context, rng),
      'proportions' => _proportions(context, rng),
      'lcmMeetings' => _lcmMeetings(context, rng),
      'gcdTiling' => _gcdTiling(context, rng),
      'examMix' => _examMix(context, rng),
      _ => _decisionGate(context, rng),
    };
  }

  FoundationGeneratedItem _decisionGate(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _selectTemplate(context, const [
      'dg_id',
      'dg_ratio',
      'dg_lcm',
    ]);
    if (template == 'dg_id') {
      return _buildItemWithChoices(
        context,
        template,
        {'template': template},
        'تعبير فيه س مربع ناقص عدد مربع كامل، ما المسار الأسرع؟',
        'وجود فرق مربعين يعني التحليل المباشر',
        const [
          _Choice(label: 'فرق مربعين', tag: 'OK'),
          _Choice(label: 'مقارنة نسب', tag: 'خ_اختيار_مسار_خاطئ'),
          _Choice(label: 'م م أصغر', tag: 'خ_خلط_م_م_أصغر'),
          _Choice(label: 'ق م أكبر', tag: 'خ_خلط_ق_م_أكبر'),
        ],
        4,
      );
    }
    if (template == 'dg_ratio') {
      return _buildItemWithChoices(
        context,
        template,
        {'template': template},
        'مسألة تقول ثلاثة أقلام تقابل خمسة دفاتر، والمطلوب قيمة مجهولة، ما المسار؟',
        'هذه مسألة تناسب والأنسب الضرب التبادلي',
        const [
          _Choice(label: 'التناسب', tag: 'OK'),
          _Choice(label: 'عزل س خطي', tag: 'خ_اختيار_مسار_خاطئ'),
          _Choice(label: 'ميل مستقيم', tag: 'خ_خلط_الميل'),
          _Choice(label: 'حل نظام', tag: 'خ_اختيار_مسار_خاطئ'),
        ],
        4,
      );
    }
    return _buildItemWithChoices(
      context,
      template,
      {'template': template},
      'شخص يعود كل ست دقائق وآخر كل ثمان دقائق، ما الأداة الصحيحة لحساب أول التقاء؟',
      'في تكرار مواعيد نستخدم م م أصغر',
      const [
        _Choice(label: 'م م أصغر', tag: 'OK'),
        _Choice(label: 'ق م أكبر', tag: 'خ_خلط_ق_م_أكبر'),
        _Choice(label: 'متباينة', tag: 'خ_اختيار_مسار_خاطئ'),
        _Choice(label: 'مقارنة', tag: 'خ_اختيار_مسار_خاطئ'),
      ],
      4,
    );
  }

  String _selectTemplate(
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

  FoundationGeneratedItem _buildItemWithChoices(
    FoundationGenerationContext context,
    String templateId,
    Map<String, Object?> params,
    String promptAr,
    String explanationAr,
    List<_Choice> rawChoices,
    int difficulty,
  ) {
    final choices = _ensureUniqueChoices(rawChoices);
    final rng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
        'shuffle',
      ]),
    );
    final shuffled = _shuffleChoice(choices, rng);
    final correctIndex = shuffled.indexWhere((c) => c.tag == 'OK');
    return FoundationGeneratedItem(
      itemId:
          'itm:$_engineId:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      params: params,
      promptAr: promptAr,
      choicesAr: shuffled.map((e) => e.label).toList(growable: false),
      correctIndex: correctIndex < 0 ? 0 : correctIndex,
      explanationAr: explanationAr,
      distractorTags: shuffled.map((e) => e.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
    );
  }

  List<_Choice> _ensureUniqueChoices(List<_Choice> choices) {
    if (choices.length != 4) {
      throw StateError('يلزم أربعة خيارات');
    }
    final used = <String>{};
    final out = <_Choice>[];
    for (var i = 0; i < choices.length; i++) {
      final c = choices[i];
      var label = c.label;
      var k = 1;
      while (used.contains(label) || label.trim().isEmpty) {
        label = '${c.label} خيار ${_formatInt(i + k)}';
        k += 1;
      }
      used.add(label);
      out.add(_Choice(label: label, tag: c.tag));
    }
    return out;
  }

  List<_Choice> _shuffleChoice(List<_Choice> list, _SeededRng rng) {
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

  FoundationGeneratedItem _linearBalance(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final a = _rngIntRange(rng, 2, 9);
    final x = _rngIntRange(rng, 2, 20);
    final b = _rngIntRange(rng, 1, 18);
    final c = a * x + b;
    return _buildItemWithChoices(
      context,
      'lb_basic',
      {'a': a, 'b': b, 'c': c},
      'حل المعادلة ${_formatInt(a)} س + ${_formatInt(b)} = ${_formatInt(c)}',
      'اطرح الحد الثابت ثم اقسم على معامل س',
      [
        _Choice(label: _formatInt(x), tag: 'OK'),
        _Choice(label: _formatInt(x + 1), tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(
          label: _formatInt((x - 1) < 1 ? 1 : (x - 1)),
          tag: 'خ_جمع_بدل_طرح',
        ),
        _Choice(label: _formatInt(a + x), tag: 'خ_طرح_بدل_جمع'),
      ],
      6,
    );
  }

  FoundationGeneratedItem _solutionCountIdentity(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _selectTemplate(context, const [
      'sc_identity',
      'sc_no_solution',
      'sc_one',
    ]);
    final rng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        template,
      ]),
    );
    if (template == 'sc_identity') {
      final a = _rngIntRange(rng, 2, 7);
      final b = _rngIntRange(rng, 1, 9);
      return _buildItemWithChoices(
        context,
        template,
        {'a': a, 'b': b},
        'ما حالة المعادلة ${_formatInt(a)} س + ${_formatInt(b)} = ${_formatInt(a)} س + ${_formatInt(b)} ؟',
        'الطرفان متطابقان لكل قيمة من س',
        const [
          _Choice(label: 'حلول لا نهائية', tag: 'OK'),
          _Choice(label: 'لا حل', tag: 'خ_تسرع_بدون_تحقق'),
          _Choice(label: 'حل واحد', tag: 'خ_حلول_متعددة_مزعومة'),
          _Choice(label: 'غير معلوم', tag: 'خ_معطيات_غير_كافية'),
        ],
        6,
      );
    }
    if (template == 'sc_no_solution') {
      final a = _rngIntRange(rng, 2, 7);
      final b = _rngIntRange(rng, 1, 9);
      return _buildItemWithChoices(
        context,
        template,
        {'a': a, 'b': b},
        'ما حالة المعادلة ${_formatInt(a)} س + ${_formatInt(b)} = ${_formatInt(a)} س + ${_formatInt(b + 2)} ؟',
        'المعاملات متساوية والثوابت مختلفة إذن لا حل',
        const [
          _Choice(label: 'لا حل', tag: 'OK'),
          _Choice(label: 'حل واحد', tag: 'خ_تسرع_بدون_تحقق'),
          _Choice(label: 'حلول لا نهائية', tag: 'خ_حلول_متعددة_مزعومة'),
          _Choice(label: 'متساوية', tag: 'خ_جمع_بدل_طرح'),
        ],
        6,
      );
    }
    final a = _rngIntRange(rng, 2, 7);
    final x = _rngIntRange(rng, 1, 15);
    final b = _rngIntRange(rng, 2, 9);
    final c = a * x + b;
    return _buildItemWithChoices(
      context,
      template,
      {'a': a, 'b': b, 'c': c},
      'ما حالة المعادلة ${_formatInt(a)} س + ${_formatInt(b)} = ${_formatInt(c)} ؟',
      'معامل س غير صفري إذن يوجد حل واحد',
      const [
        _Choice(label: 'حل واحد', tag: 'OK'),
        _Choice(label: 'لا حل', tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(label: 'حلول لا نهائية', tag: 'خ_حلول_متعددة_مزعومة'),
        _Choice(label: 'متطابقة', tag: 'خ_تسرع_بدون_تحقق'),
      ],
      5,
    );
  }

  FoundationGeneratedItem _fractionsEquations(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final den = _rngIntRange(rng, 2, 9);
    final x = _rngIntRange(rng, 2, 18);
    final rightNum = x;
    return _buildItemWithChoices(
      context,
      'fe_basic',
      {'den': den, 'x': x},
      'إذا كان س⁄${_formatInt(den)} = ${_formatFrac(rightNum, den)} فأوجد س',
      'عند تساوي المقامين تتساوى البسوط مباشرة',
      [
        _Choice(label: _formatInt(x), tag: 'OK'),
        _Choice(label: _formatInt(x + den), tag: 'خ_خطأ_توحيد_المقام'),
        _Choice(label: _formatFrac(den, x), tag: 'خ_نسي_المقلوب'),
        _Choice(
          label: _formatInt((x - 1) < 1 ? 1 : (x - 1)),
          tag: 'خ_تسرع_بدون_تحقق',
        ),
      ],
      6,
    );
  }

  FoundationGeneratedItem _placeValueAddition(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final hundreds = _rngIntRange(rng, 2, 9) * 100;
    final tens = _rngIntRange(rng, 1, 9) * 10;
    final ones = _rngIntRange(rng, 1, 9);
    final sum = hundreds + tens + ones;
    final correct = (sum / 10).floor();
    return _buildItemWithChoices(
      context,
      'pv_add_div10',
      {'hundreds': hundreds, 'tens': tens, 'ones': ones},
      'اجمع ${_formatInt(hundreds)} و${_formatInt(tens)} و${_formatInt(ones)} ثم اقسم الناتج على ${_formatInt(10)}',
      'اجمع القيم حسب الخانات ثم احذف خانة الآحاد عند القسمة على عشرة',
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(sum), tag: 'خ_نسي_التحقق'),
        _Choice(label: _formatInt(correct + 1), tag: 'خ_نسي_قيمة_الخانة'),
        _Choice(
          label: _formatInt((correct - 1) < 1 ? 1 : (correct - 1)),
          tag: 'خ_تسرع_بدون_تحقق',
        ),
      ],
      5,
    );
  }

  FoundationGeneratedItem _systemsElimination(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final x = _rngIntRange(rng, 2, 14);
    final y = _rngIntRange(rng, 1, 10);
    final s = x + y;
    final d = x - y;
    return _buildItemWithChoices(
      context,
      'sys_sum_diff',
      {'s': s, 'd': d, 'x': x, 'y': y},
      'حل النظام س + ص = ${_formatInt(s)} و س − ص = ${_formatInt(d)} فما قيمة س؟',
      'بجمع المعادلتين نحصل على اثنين س ثم نقسم على اثنين',
      [
        _Choice(label: _formatInt(x), tag: 'OK'),
        _Choice(label: _formatInt(y), tag: 'خ_جمع_بدل_طرح'),
        _Choice(label: _formatInt(s), tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(
          label: _formatInt((x - 1) < 1 ? 1 : (x - 1)),
          tag: 'خ_نسي_التحقق',
        ),
      ],
      7,
    );
  }

  FoundationGeneratedItem _compareReasoning(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _selectTemplate(context, const [
      'cmp_zero_product',
      'cmp_insufficient',
    ]);
    final rng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        template,
      ]),
    );
    if (template == 'cmp_zero_product') {
      final a = _rngIntRange(rng, 1, 9);
      final b = _rngIntRange(rng, 1, 9);
      return _buildItemWithChoices(
        context,
        template,
        {'a': a, 'b': b},
        'إذا كان (س − ${_formatInt(a)}) × (س − ${_formatInt(b)}) = ${_formatInt(0)} فما عدد حلول س؟',
        'حاصل الضرب يساوي صفرا عندما يساوي أحد العوامل صفرا',
        const [
          _Choice(label: 'حلان', tag: 'OK'),
          _Choice(label: 'حل واحد', tag: 'خ_تسرع_بدون_تحقق'),
          _Choice(label: 'لا حل', tag: 'خ_جمع_بدل_طرح'),
          _Choice(label: 'لا يمكن الحسم', tag: 'خ_معطيات_غير_كافية'),
        ],
        7,
      );
    }
    final total = _rngIntRange(rng, 10, 30);
    return _buildItemWithChoices(
      context,
      template,
      {'total': total},
      'لدينا عددان مجموعهما ${_formatInt(total)} فقط، هل يمكن تحديد أيهما أكبر؟',
      'المجموع وحده لا يكفي للمقارنة بين العددين',
      const [
        _Choice(label: 'لا يمكن الحسم', tag: 'OK'),
        _Choice(label: 'الأول أكبر', tag: 'خ_معطيات_غير_كافية'),
        _Choice(label: 'الثاني أكبر', tag: 'خ_معطيات_غير_كافية'),
        _Choice(label: 'متساويان', tag: 'خ_معطيات_غير_كافية'),
      ],
      6,
    );
  }

  FoundationGeneratedItem _inequalities(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final x = _rngIntRange(rng, 2, 8);
    final c = _rngIntRange(rng, 1, 9);
    final rhs = -2 * x + c;
    return _buildItemWithChoices(
      context,
      'ineq_flip',
      {'c': c, 'rhs': rhs},
      'حل المتباينة −٢س + ${_formatInt(c)} > ${_formatInt(rhs)}',
      'بعد طرح الثابت نقسم على عدد سالب فينقلب اتجاه المتباينة',
      [
        _Choice(label: 'س < ${_formatInt(x)}', tag: 'OK'),
        _Choice(label: 'س > ${_formatInt(x)}', tag: 'خ_نسي_قلب_المتباينة'),
        _Choice(label: 'س = ${_formatInt(x)}', tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(label: 'س < ${_formatInt(x + 1)}', tag: 'خ_عكس_الإشارة'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _sightCancel(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final a = _rngIntRange(rng, 3, 12);
    final b = _rngIntRange(rng, 1, a - 1);
    final correct = a + b;
    return _buildItemWithChoices(
      context,
      'sc_cancel',
      {'a': a, 'b': b},
      'بس ط ${_formatFrac(a * a - b * b, a - b)} بالنظر',
      'استخدم فرق مربعين ثم اختصر العامل المشترك',
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(a - b), tag: 'خ_نسي_فرق_مربعين'),
        _Choice(label: _formatInt(a * b), tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(
          label: _formatInt((correct - 1) < 1 ? 1 : (correct - 1)),
          tag: 'خ_نسي_التحقق',
        ),
      ],
      7,
    );
  }

  FoundationGeneratedItem _algebraIdentities(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _selectTemplate(context, const [
      'id_diff_squares',
      'id_square_complete',
    ]);
    final rng = _SeededRng(
      _rngHashInt([
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        template,
      ]),
    );
    if (template == 'id_diff_squares') {
      final a = _rngIntRange(rng, 3, 11);
      final b = _rngIntRange(rng, 1, a - 1);
      final correct = (a + b) * (a - b);
      return _buildItemWithChoices(
        context,
        template,
        {'a': a, 'b': b},
        'احسب ${_formatInt(a)} مربع − ${_formatInt(b)} مربع',
        'فرق مربعين يساوي مجموعا في فرق',
        [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(a * a + b * b), tag: 'خ_نسي_فرق_مربعين'),
          _Choice(label: _formatInt((a - b) * (a - b)), tag: 'خ_نسي_حد_أوسط'),
          _Choice(label: _formatInt(a * b), tag: 'خ_تسرع_بدون_تحقق'),
        ],
        7,
      );
    }
    final a = _rngIntRange(rng, 2, 9);
    final b = _rngIntRange(rng, 1, 8);
    final mid = 2 * a * b;
    return _buildItemWithChoices(
      context,
      template,
      {'a': a, 'b': b},
      'في ( ${_formatInt(a)} + ${_formatInt(b)} ) مربع، ما قيمة الحد الأوسط؟',
      'الحد الأوسط في المربع الكامل يساوي اثنين ضرب الأول ضرب الثاني',
      [
        _Choice(label: _formatInt(mid), tag: 'OK'),
        _Choice(label: _formatInt(a * b), tag: 'خ_نسي_حد_أوسط'),
        _Choice(label: _formatInt(a * a + b * b), tag: 'خ_نسي_فرق_مربعين'),
        _Choice(label: _formatInt(mid + 2), tag: 'خ_تسرع_بدون_تحقق'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _slopeLines(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final x1 = _rngIntRange(rng, 1, 6);
    final x2 = _rngIntRange(rng, x1 + 1, x1 + 6);
    final m = _rngIntRange(rng, 1, 5);
    final y1 = _rngIntRange(rng, 2, 9);
    final y2 = y1 + m * (x2 - x1);
    return _buildItemWithChoices(
      context,
      'sl_points',
      {'x1': x1, 'y1': y1, 'x2': x2, 'y2': y2},
      'ما ميل المستقيم المار بالنقطتين ( ${_formatInt(x1)} ، ${_formatInt(y1)} ) و ( ${_formatInt(x2)} ، ${_formatInt(y2)} ) ؟',
      'الميل يساوي فرق الصادات على فرق السينات',
      [
        _Choice(label: _formatInt(m), tag: 'OK'),
        _Choice(label: _formatFrac(x2 - x1, y2 - y1), tag: 'خ_خلط_الميل'),
        _Choice(label: _formatInt(m + 1), tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(
          label: _formatInt((m - 1) < 1 ? 1 : (m - 1)),
          tag: 'خ_خلط_الميل',
        ),
      ],
      7,
    );
  }

  FoundationGeneratedItem _proportions(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final a = _rngIntRange(rng, 2, 9);
    final b = _rngIntRange(rng, 2, 9);
    final c = _rngIntRange(rng, 2, 9);
    final x = ((b * c) / a).round();
    final xSafe = a * x == b * c ? x : (b * c);
    return _buildItemWithChoices(
      context,
      'pr_cross',
      {'a': a, 'b': b, 'c': c, 'x': xSafe},
      'إذا كان ${_formatFrac(a, b)} = ${_formatFrac(c, xSafe)} فأوجد س',
      'نستخدم الضرب التبادلي ثم نقسم لعزل س',
      [
        _Choice(label: _formatInt(xSafe), tag: 'OK'),
        _Choice(label: _formatInt(a * c), tag: 'خ_خلط_تناسب'),
        _Choice(
          label: _formatInt((b - c) < 1 ? 1 : (b - c)),
          tag: 'خ_خلط_تناسب',
        ),
        _Choice(label: _formatInt(xSafe + 1), tag: 'خ_تسرع_بدون_تحقق'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _lcmMeetings(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final a = _rngIntRange(rng, 3, 12);
    final b = _rngIntRange(rng, 4, 14);
    final correct = _lcm(a, b);
    return _buildItemWithChoices(
      context,
      'lcm_meet',
      {'a': a, 'b': b},
      'شخص يعود كل ${_formatInt(a)} دقائق وآخر كل ${_formatInt(b)} دقائق، بعد كم دقيقة يلتقيان أول مرة؟',
      'الالتقاء الأول يساوي م م أصغر للمدتين',
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(_gcd(a, b)), tag: 'خ_خلط_م_م_أصغر'),
        _Choice(label: _formatInt(a + b), tag: 'خ_خلط_م_م_أصغر'),
        _Choice(label: _formatInt(a > b ? a : b), tag: 'خ_تسرع_بدون_تحقق'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _gcdTiling(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([_engineId, context.axisId, context.seed, context.stepIndex]),
    );
    final g = _rngIntRange(rng, 2, 9);
    final a = g * _rngIntRange(rng, 2, 9);
    final b = g * _rngIntRange(rng, 2, 9);
    final correct = _gcd(a, b);
    return _buildItemWithChoices(
      context,
      'gcd_tile',
      {'a': a, 'b': b},
      'لدينا لوحة ${_formatInt(a)} × ${_formatInt(b)} ونريد أكبر مربع متساو دون كسر، ما طول الضلع؟',
      'أكبر ضلع متساو يساوي ق م أكبر للبعدين',
      [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(_lcm(a, b)), tag: 'خ_خلط_ق_م_أكبر'),
        _Choice(label: _formatInt(a < b ? a : b), tag: 'خ_تسرع_بدون_تحقق'),
        _Choice(label: _formatInt(correct + 1), tag: 'خ_نسي_التحقق'),
      ],
      7,
    );
  }

  FoundationGeneratedItem _examMix(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final template = _selectTemplate(context, const [
      'mx_linear',
      'mx_ratio',
      'mx_lcm',
    ]);
    final source = template == 'mx_linear'
        ? _linearBalance(
            FoundationGenerationContext(
              engineId: context.engineId,
              axisId: 'linearBalance',
              seed: context.seed,
              stepIndex: context.stepIndex,
            ),
            _Rng(1),
          )
        : (template == 'mx_ratio'
              ? _proportions(
                  FoundationGenerationContext(
                    engineId: context.engineId,
                    axisId: 'proportions',
                    seed: context.seed,
                    stepIndex: context.stepIndex,
                  ),
                  _Rng(1),
                )
              : _lcmMeetings(
                  FoundationGenerationContext(
                    engineId: context.engineId,
                    axisId: 'lcmMeetings',
                    seed: context.seed,
                    stepIndex: context.stepIndex,
                  ),
                  _Rng(1),
                ));
    final sourceParams = source.params ?? const <String, Object?>{};
    return FoundationGeneratedItem(
      itemId: 'itm:$_engineId:examMix:${context.seed}:${context.stepIndex}',
      engineId: source.engineId,
      axisId: 'examMix',
      templateId: 'mix:${source.templateId}',
      params: {...sourceParams, 'mix_template': template},
      promptAr: source.promptAr,
      choicesAr: source.choicesAr,
      correctIndex: source.correctIndex,
      explanationAr: source.explanationAr,
      distractorTags: source.distractorTags,
      difficulty: source.difficulty,
      figureAltAr: source.figureAltAr,
      figureMeta: source.figureMeta,
      figureSvg: source.figureSvg,
    );
  }

  /*
   * Legacy implementations removed by migration:
   * _proportions/_lcmMeetings/_gcdTiling/_examMix are now Foundation-literal above.
   */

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

  int _lcm(int a, int b) => (a ~/ _gcd(a, b)) * b;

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

  String _formatFrac(int num, int den) {
    if (den == 0) throw ArgumentError('مقام صفر');
    final sign = num * den < 0 ? '−' : '';
    final n = num.abs();
    final d = den.abs();
    final g = _gcd(n, d);
    return '$sign${_formatInt(n ~/ g)}⁄${_formatInt(d ~/ g)}';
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
    final raw = kMaaserEquationsAlgebraReplayJsonByKey[key];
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
