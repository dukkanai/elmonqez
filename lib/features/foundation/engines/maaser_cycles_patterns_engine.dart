import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_cycles_patterns_replay.dart';

class MaaserCyclesPatternsEngineAdapter implements FoundationEngineAdapter {
  static const List<String> _days = <String>[
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];
  static const List<String> _directions = <String>[
    'يمين',
    'أعلى',
    'يسار',
    'أسفل',
  ];
  static const List<String> _strategyChoices = <String>[
    'دوري الأيام (٧)',
    'دوري الساعات (٢٤)',
    'الخانة في نمط دوري',
    'آحاد القوى والدورية',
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
      'decision_gate' => _decisionGate(context, rng),
      'weekly_cycle_7' => _weeklyCycle(context, rng),
      'hourly_cycle_24' => _hourlyCycle(context, rng),
      'periodic_indexing' => _periodicIndexing(context, rng),
      'units_digit_powers' => _unitsDigitPowers(context, rng),
      'pattern_filter_next_term' => _patternFilter(context, rng),
      'arithmetic_sequence' => _arithmeticSequence(context, rng),
      'fraction_patterns' => _fractionPatterns(context, rng),
      'shape_patterns_text' => _shapePatternsText(context, rng),
      _ => _decisionGate(context, rng),
    };
  }

  FoundationGeneratedItem _decisionGate(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'dg_1_weekly',
      'dg_2_hourly',
      'dg_3_indexing',
      'dg_4_units',
      'dg_5_pattern',
    ]);
    late String prompt;
    late String correctLabel;
    late List<_Choice> choices;
    if (template == 'dg_1_weekly') {
      prompt = 'إذا كان اليوم الثلاثاء، فبعد عشرة أيام ما اليوم المناسب للحل';
      correctLabel = _strategyChoices[0];
      final wrongs = _strategyChoices.where((c) => c != correctLabel).toList();
      choices = [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: wrongs[0], tag: 'خ_تصنيف_دوري_٢٤'),
        _Choice(label: wrongs[1], tag: 'خ_تصنيف_خانة_نمط'),
        _Choice(label: wrongs[2], tag: 'خ_تصنيف_آحاد_قوى'),
      ];
    } else if (template == 'dg_2_hourly') {
      prompt = 'الآن الساعة سبع، وبعد ثلاثين ساعة ما طريقة الحل الأنسب';
      correctLabel = _strategyChoices[1];
      final wrongs = _strategyChoices.where((c) => c != correctLabel).toList();
      choices = [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: wrongs[0], tag: 'خ_تصنيف_دوري_٧'),
        _Choice(label: wrongs[1], tag: 'خ_تصنيف_خانة_نمط'),
        _Choice(label: wrongs[2], tag: 'خ_تصنيف_آحاد_قوى'),
      ];
    } else if (template == 'dg_3_indexing') {
      prompt = 'النمط ألف باء جيم دال يتكرر، ما الحرف في الخانة رقم تسع وعشرين';
      correctLabel = _strategyChoices[2];
      final wrongs = _strategyChoices.where((c) => c != correctLabel).toList();
      choices = [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: wrongs[0], tag: 'خ_تصنيف_دوري_٧'),
        _Choice(label: wrongs[1], tag: 'خ_تصنيف_دوري_٢٤'),
        _Choice(label: wrongs[2], tag: 'خ_تصنيف_آحاد_قوى'),
      ];
    } else if (template == 'dg_4_units') {
      prompt = 'ما آحاد ثلاثة أس سبع عشرة';
      correctLabel = _strategyChoices[3];
      final wrongs = _strategyChoices.where((c) => c != correctLabel).toList();
      choices = [
        _Choice(label: correctLabel, tag: 'OK'),
        _Choice(label: wrongs[0], tag: 'خ_تصنيف_دوري_٧'),
        _Choice(label: wrongs[1], tag: 'خ_تصنيف_دوري_٢٤'),
        _Choice(label: wrongs[2], tag: 'خ_تصنيف_خانة_نمط'),
      ];
    } else {
      prompt = 'المتتابعة واحد ثلاثة ستة عشرة ثم ماذا، ما الاستراتيجية الأنسب';
      choices = [
        _Choice(label: 'فلتر الأنماط العددية', tag: 'OK'),
        _Choice(label: 'دوري الأيام (٧)', tag: 'خ_تصنيف_دوري_٧'),
        _Choice(label: 'دوري الساعات (٢٤)', tag: 'خ_تصنيف_دوري_٢٤'),
        _Choice(label: 'المتتابعة الحسابية', tag: 'خ_تصنيف_متتابعة_حسابية'),
      ];
    }
    final mcq = _buildMcqSeeded(rng, choices);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'template': template},
      promptAr: prompt,
      explanationAr: template == 'dg_5_pattern'
          ? 'حدّد نوع السؤال أولًا، هنا المطلوب فلترة نمط عددي لا دورة أيام ولا دورة ساعات'
          : 'هذا سؤال تصنيف استراتيجية، اختر الأداة قبل أي حساب',
      mcq: mcq,
      difficulty: template == 'dg_5_pattern' ? 4 : 3,
    );
  }

  FoundationGeneratedItem _weeklyCycle(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'w7_after',
      'w7_before',
      'w7_duration_started',
      'w7_year_end',
    ]);
    final startIndex = _rngIntRange(rng, 0, 6);
    final nDays = _rngIntRange(rng, 7, 70);
    if (template == 'w7_after' || template == 'w7_before') {
      final wording = template == 'w7_after' ? 'بعد' : 'قبل';
      final direction = template == 'w7_after' ? 'forward' : 'backward';
      final r = _modPositive(nDays, 7);
      final baseStep = r == 0 ? 6 : r - 1;
      final correct = _weeklyAnswer(startIndex, nDays, wording, direction);
      final missJump = direction == 'forward'
          ? _modPositive(startIndex + baseStep, 7)
          : _modPositive(startIndex - baseStep, 7);
      final reverse = _weeklyAnswer(
        startIndex,
        nDays,
        wording,
        direction == 'forward' ? 'backward' : 'forward',
      );
      final remIssueIndex = r == 0
          ? (wording == 'بعد'
                ? _modPositive(startIndex + 1, 7)
                : _modPositive(startIndex - 1, 7))
          : (wording == 'بعد'
                ? _modPositive(
                    (direction == 'forward' ? startIndex + r : startIndex - r) +
                        1,
                    7,
                  )
                : _modPositive(
                    (direction == 'forward' ? startIndex + r : startIndex - r) -
                        1,
                    7,
                  ));
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _days[correct], tag: 'OK'),
        _Choice(
          label: _days[missJump],
          tag: wording == 'بعد' ? 'خ_قفزة_بعد' : 'خ_قفزة_قبل',
        ),
        _Choice(label: _days[reverse], tag: 'خ_عكس_الاتجاه'),
        _Choice(
          label: _days[remIssueIndex],
          tag: r == 0 ? 'خ_باقي_صفر_كأنه_صفر' : 'خ_ترميز_البواقي',
        ),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'startIndex': startIndex, 'nDays': nDays, 'wording': wording},
        promptAr: template == 'w7_after'
            ? 'إذا كان اليوم ${_days[startIndex]}، فبعد ${_toWordSmall(nDays)} يوما يصبح أي يوم؟'
            : 'إذا كان اليوم ${_days[startIndex]}، فقبل ${_toWordSmall(nDays)} يوما كان أي يوم؟',
        explanationAr:
            'احسب باقي المدة على سبعة ثم راع قفزة الصياغة بعد أو قبل',
        mcq: mcq,
        difficulty: 5,
      );
    }
    if (template == 'w7_duration_started') {
      final endIndex = _rngIntRange(rng, 0, 6);
      final days = _rngIntRange(rng, 8, 40);
      final correct = _weeklyAnswer(endIndex, days, 'تنتهي', 'backward');
      final wrongJump = _weeklyAnswer(endIndex, days, 'قبل', 'backward');
      final reverse = _weeklyAnswer(endIndex, days, 'تنتهي', 'forward');
      final r = _modPositive(days, 7);
      final wrongR = r == 0 ? endIndex : _modPositive(endIndex - r, 7);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _days[correct], tag: 'OK'),
        _Choice(label: _days[wrongJump], tag: 'خ_صياغة_تبدأ_تنتهي_مفقودة'),
        _Choice(label: _days[reverse], tag: 'خ_عكس_الاتجاه'),
        _Choice(label: _days[wrongR], tag: 'خ_ترميز_البواقي'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'endIndex': endIndex, 'days': days},
        promptAr:
            'إجازة مدتها ${_toWordSmall(days)} يوما وانتهت يوم ${_days[endIndex]}، متى بدأت؟',
        explanationAr: 'في صيغة متى بدأت نتحرك للخلف دون قفزة إضافية',
        mcq: mcq,
        difficulty: 6,
      );
    }
    final startDay = _rngIntRange(rng, 0, 6);
    final typeSelector = _rngIntRange(rng, 0, 2);
    final type = typeSelector == 0
        ? 'قياس'
        : (typeSelector == 1 ? 'هجرية' : 'ميلادية');
    final yearLen = type == 'ميلادية' ? 365 : 355;
    final correct = _weeklyAnswer(startDay, yearLen, 'تنتهي', 'forward');
    final wrongType = _weeklyAnswer(
      startDay,
      type == 'ميلادية' ? 355 : 365,
      'تنتهي',
      'forward',
    );
    final wrongCycleIdx = _modPositive(startDay + _modPositive(yearLen, 6), 7);
    final missPhrase = _weeklyAnswer(startDay, yearLen, 'بعد', 'forward');
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _days[correct], tag: 'OK'),
      _Choice(label: _days[missPhrase], tag: 'خ_صياغة_تبدأ_تنتهي_مفقودة'),
      _Choice(label: _days[wrongType], tag: 'خ_سنة_افتراضية_خطأ'),
      _Choice(label: _days[wrongCycleIdx], tag: 'خ_طول_الدورة_خطأ'),
    ]);
    final prompt = type == 'قياس'
        ? 'بدأت سنة قياس يوم ${_days[startDay]}، بأي يوم تنتهي؟'
        : 'بدأت سنة $type يوم ${_days[startDay]}، بأي يوم تنتهي؟';
    return _itemBase(
      context: context,
      templateId: template,
      params: {'startDay': startDay, 'yearLen': yearLen, 'type': type},
      promptAr: prompt,
      explanationAr:
          'في سياق قياس إذا لم يذكر النوع نفترض سنة هجرية طولها ثلاث مئة وخمسة وخمسون',
      mcq: mcq,
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _hourlyCycle(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'h24_after',
      'h24_after_near',
      'h24_remainder_zero',
    ]);
    final startHour = _rngIntRange(rng, 1, 12);
    final hoursAdd = template == 'h24_remainder_zero'
        ? _rngIntRange(rng, 1, 5) * 24
        : _rngIntRange(rng, 13, 120);
    final r = _modPositive(hoursAdd, 24);
    final correct = _modPositive(startHour + r - 1, 12) + 1;
    final wrongMod12 =
        _modPositive(startHour + _modPositive(hoursAdd, 12) - 1, 12) + 1;
    final raw = startHour + r;
    final noWrap = raw > 12 ? raw - 12 : raw;
    final minus = _modPositive(startHour - r - 1, 12) + 1;
    final zeroMist = _modPositive(startHour + 1 - 1, 12) + 1;
    final wrong3Tag = r == 0 ? 'خ_باقي_صفر_كأنه_صفر' : 'خ_طرح_بدل_جمع';
    final wrong3 = r == 0 ? zeroMist : minus;
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(correct), tag: 'OK'),
      _Choice(label: _formatInt(wrongMod12), tag: 'خ_حساب_الباقي'),
      _Choice(label: _formatInt(noWrap), tag: 'خ_لف_الساعة_مفقود'),
      _Choice(label: _formatInt(wrong3), tag: wrong3Tag),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'startHour': startHour, 'hoursAdd': hoursAdd},
      promptAr:
          'الآن الساعة ${_toWordSmall(startHour)}، بعد ${_toWordSmall(hoursAdd)} ساعة كم تصبح؟',
      explanationAr: template == 'h24_after_near'
          ? 'خذ أقرب مضاعف لأربع وعشرين ثم أضف الباقي ولف على ساعة اثنتي عشرة'
          : 'احسب الباقي على أربع وعشرين ثم أضفه إلى ساعة البداية مع اللف',
      mcq: mcq,
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _periodicIndexing(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'idx_list_4',
      'idx_list_5',
      'idx_decimal_digits',
    ]);
    if (template == 'idx_decimal_digits') {
      final cycleDigits = [
        _rngIntRange(rng, 1, 9),
        _rngIntRange(rng, 1, 9),
        _rngIntRange(rng, 1, 9),
        _rngIntRange(rng, 1, 9),
      ];
      final filtered = <int>[];
      for (var i = 0; i < cycleDigits.length; i++) {
        final v = cycleDigits[i];
        if (i > 0 && v == cycleDigits[i - 1]) {
          filtered.add((v % 9) + 1);
        } else {
          filtered.add(v);
        }
      }
      final n = _rngIntRange(rng, 5, 80);
      final l = filtered.length;
      final rem = _modPositive(n, l);
      final correctIdx = rem == 0 ? l - 1 : rem - 1;
      final ok = filtered[correctIdx];
      final wrongZero = filtered[0];
      final wrongMap = filtered[rem % l];
      final wrongSide = filtered[_modPositive(correctIdx + 1, l)];
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(ok), tag: 'OK'),
        _Choice(label: _formatInt(wrongZero), tag: 'خ_باقي_صفر_كأنه_صفر'),
        _Choice(label: _formatInt(wrongMap), tag: 'خ_ترميز_البواقي'),
        _Choice(label: _formatInt(wrongSide), tag: 'خ_يمين_يسار_في_الخانة'),
      ]);
      final cycleText =
          '${_formatInt(filtered[0])}${_formatInt(filtered[1])}${_formatInt(filtered[2])}${_formatInt(filtered[3])}';
      return _itemBase(
        context: context,
        templateId: template,
        params: {'n': n, 'l': l, 'cycle': cycleText},
        promptAr:
            'العدد اثنان٫$cycleText متكرر، ما الرقم في الخانة رقم ${_toWordSmall(n)} بعد الفاصلة؟',
        explanationAr:
            'ابدأ العد من أول خانة بعد الفاصلة مباشرة ثم استخدم باقي القسمة',
        mcq: mcq,
        difficulty: 7,
      );
    }
    final len = template == 'idx_list_4' ? 4 : 5;
    final base = List<int>.generate(
      len,
      (i) => _rngIntRange(rng, 1, 12) + i,
      growable: false,
    );
    final n = _rngIntRange(rng, 6, 120);
    final rem = _modPositive(n, len);
    final correctIndex = rem == 0 ? len - 1 : rem - 1;
    final ok = base[correctIndex];
    final wrongZero = base[0];
    final wrongMap = base[rem % len];
    final wrongL = len == 4 ? len + 1 : len - 1;
    final wrongRem = _modPositive(n, wrongL < 2 ? 2 : wrongL);
    final wrongIndex = wrongRem == 0
        ? (wrongL < 2 ? 1 : wrongL) - 1
        : wrongRem - 1;
    final wrongLen = base[wrongIndex % len];
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(ok), tag: 'OK'),
      _Choice(label: _formatInt(wrongZero), tag: 'خ_باقي_صفر_كأنه_صفر'),
      _Choice(label: _formatInt(wrongMap), tag: 'خ_ترميز_البواقي'),
      _Choice(label: _formatInt(wrongLen), tag: 'خ_طول_الدورة_خطأ'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'n': n, 'len': len},
      promptAr:
          'النمط ${base.map(_formatInt).join(" ثم ")} يتكرر، ما قيمة الخانة رقم ${_toWordSmall(n)}؟',
      explanationAr: 'حدد طول الدورة ثم حوّل رقم الخانة إلى باقي قسمة صحيح',
      mcq: mcq,
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _unitsDigitPowers(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'ud_base_cycle',
      'ud_constant_5_6',
      'ud_minus_one',
    ]);
    if (template == 'ud_minus_one') {
      final n = _rngIntRange(rng, 1, 60);
      final correct = n % 2 == 0 ? '١' : '−١';
      final paritySwap = n % 2 == 0 ? '−١' : '١';
      final remShift = (n + 1) % 2 == 0 ? '١' : '−١';
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: paritySwap, tag: 'خ_فردي_زوجي_معكوس'),
        _Choice(label: remShift, tag: 'خ_حساب_الباقي'),
        _Choice(label: 'صفر', tag: 'خ_ترميز_البواقي'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'n': n},
        promptAr: 'ما قيمة سالب واحد أس ${_toWordSmall(n)}؟',
        explanationAr:
            'إذا كان الأس زوجيا فالنتيجة واحد، وإذا كان فرديا فالنتيجة سالب واحد',
        mcq: mcq,
        difficulty: 5,
      );
    }
    if (template == 'ud_constant_5_6') {
      final base = _rngIntRange(rng, 0, 1) == 0 ? 5 : 6;
      final exp = _rngIntRange(rng, 1, 80);
      final correct = base;
      final fakeCycle = base == 5 ? 1 : 4;
      final fakeCycleTwo = base == 5 ? 9 : 2;
      final remMist = base == 5 ? 0 : 8;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(fakeCycle), tag: 'خ_نسي_ثابت_٥_٦'),
        _Choice(label: _formatInt(fakeCycleTwo), tag: 'خ_طول_الدورة_خطأ'),
        _Choice(label: _formatInt(remMist), tag: 'خ_ترميز_البواقي'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'base': base, 'exp': exp},
        promptAr: 'ما آحاد ${_toWordSmall(base)} أس ${_toWordSmall(exp)}؟',
        explanationAr: 'آحاد خمسة ثابت خمسة وآحاد ستة ثابت ستة لأي أس موجب',
        mcq: mcq,
        difficulty: 5,
      );
    }
    const bases = [2, 3, 4, 7, 8, 9];
    final base = bases[_rngIntRange(rng, 0, bases.length - 1)];
    final exp = _rngIntRange(rng, 2, 90);
    final correct = _unitsFromCycle(base, exp, false);
    final remWrong = _unitsFromCycle(base, exp, true);
    final cycle = _unitsCycles[base]!;
    final zeroWrong = _modPositive(exp, cycle.length) == 0
        ? cycle[0]
        : _unitsFromCycle(base, exp + 1, false);
    final wrongLen = () {
      final wrongLength = cycle.length == 2
          ? cycle.length + 2
          : cycle.length - 1;
      final wl = wrongLength < 2 ? 2 : wrongLength;
      final rem = _modPositive(exp, wl);
      final idx = rem == 0 ? wl - 1 : rem - 1;
      return cycle[idx % cycle.length];
    }();
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(correct), tag: 'OK'),
      _Choice(label: _formatInt(remWrong), tag: 'خ_ترميز_البواقي'),
      _Choice(label: _formatInt(zeroWrong), tag: 'خ_باقي_صفر_كأنه_صفر'),
      _Choice(label: _formatInt(wrongLen), tag: 'خ_طول_الدورة_خطأ'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'base': base, 'exp': exp},
      promptAr: 'ما آحاد ${_toWordSmall(base)} أس ${_toWordSmall(exp)}؟',
      explanationAr: 'حدد دورة آحاد الأساس ثم استخدم باقي الأس على طول الدورة',
      mcq: mcq,
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _patternFilter(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'p_diff_inc',
      'p_diff_double',
      'p_factorial_like',
      'p_alt_ops',
      'p_odd_even',
      'p_fibo',
    ]);
    if (template == 'p_diff_inc') {
      final start = _rngIntRange(rng, 1, 8);
      final d = _rngIntRange(rng, 2, 5);
      final seq = <int>[start];
      var current = start;
      var diff = d;
      for (var i = 0; i < 4; i++) {
        current += diff;
        seq.add(current);
        diff += 1;
      }
      final last = seq.last;
      final prevDiff = d + 3;
      final nextDiff = d + 4;
      final correct = last + nextDiff;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(last + prevDiff), tag: 'خ_فرق_ثابت_مفترض'),
        _Choice(label: _formatInt(last * 2), tag: 'خ_خلط_جمع_وضرب'),
        _Choice(
          label: _formatInt(last + prevDiff * 2),
          tag: 'خ_نمط_مضاعفة_مفقود',
        ),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'start': start, 'd': d},
        promptAr: 'أكمل النمط ${seq.map(_formatInt).join(" ثم ")} ثم ماذا؟',
        explanationAr: 'الفروقات تزيد بمقدار واحد في كل مرة',
        mcq: mcq,
        difficulty: 7,
      );
    }
    if (template == 'p_diff_double') {
      final start = _rngIntRange(rng, 1, 6);
      final seq = <int>[start];
      var current = start;
      var diff = 1;
      for (var i = 0; i < 4; i++) {
        current += diff;
        seq.add(current);
        diff *= 2;
      }
      final last = seq.last;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(last + diff), tag: 'OK'),
        _Choice(label: _formatInt(last + diff ~/ 2), tag: 'خ_فرق_ثابت_مفترض'),
        _Choice(label: _formatInt(last * 2), tag: 'خ_خلط_جمع_وضرب'),
        _Choice(label: _formatInt(last + 3), tag: 'خ_تناوب_مكسور'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'start': start},
        promptAr: 'أكمل النمط ${seq.map(_formatInt).join(" ثم ")} ثم ماذا؟',
        explanationAr: 'الفروقات هنا تتضاعف في كل خطوة',
        mcq: mcq,
        difficulty: 7,
      );
    }
    if (template == 'p_factorial_like') {
      const seq = [1, 1, 2, 6, 24];
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(120), tag: 'OK'),
        _Choice(label: _formatInt(29), tag: 'خ_نمط_تراكمي_مفقود'),
        _Choice(label: _formatInt(96), tag: 'خ_تناوب_مكسور'),
        _Choice(label: _formatInt(48), tag: 'خ_خلط_جمع_وضرب'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'seed': 1},
        promptAr: 'أكمل النمط ${seq.map(_formatInt).join(" ثم ")} ثم ماذا؟',
        explanationAr: 'النمط تراكمي بالضرب وليس بالجمع',
        mcq: mcq,
        difficulty: 8,
      );
    }
    if (template == 'p_alt_ops') {
      final start = _rngIntRange(rng, 2, 5);
      final k = _rngIntRange(rng, 2, 4);
      final m = _rngIntRange(rng, 2, 3);
      final t1 = start + k;
      final t2 = t1 * m;
      final t3 = t2 + k;
      final t4 = t3 * m;
      final seq = [start, t1, t2, t3, t4];
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(t4 + k), tag: 'OK'),
        _Choice(label: _formatInt(t4 * m), tag: 'خ_تناوب_مكسور'),
        _Choice(label: _formatInt(t4 + m), tag: 'خ_خلط_جمع_وضرب'),
        _Choice(label: _formatInt(t4 + (t4 - t3)), tag: 'خ_فرق_ثابت_مفترض'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'start': start, 'k': k, 'm': m},
        promptAr:
            'النمط ${seq.map(_formatInt).join(" ثم ")} يعتمد تناوبا بين جمع وضرب، ما الحد التالي؟',
        explanationAr: 'اتبع ترتيب التناوب نفسه دون كسر',
        mcq: mcq,
        difficulty: 7,
      );
    }
    if (template == 'p_odd_even') {
      final oddStart = _rngIntRange(rng, 1, 5) * 2 - 1;
      final evenStart = _rngIntRange(rng, 1, 4) * 2;
      final seq = [
        oddStart,
        evenStart,
        oddStart + 2,
        evenStart + 2,
        oddStart + 4,
      ];
      final last = seq.last;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(evenStart + 4), tag: 'OK'),
        _Choice(label: _formatInt(oddStart + 6), tag: 'خ_فردي_زوجي_مقلوب'),
        _Choice(label: _formatInt(last + 2), tag: 'خ_فرق_ثابت_مفترض'),
        _Choice(label: _formatInt(last * 2), tag: 'خ_خلط_جمع_وضرب'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'oddStart': oddStart, 'evenStart': evenStart},
        promptAr: 'أكمل النمط ${seq.map(_formatInt).join(" ثم ")} ثم ماذا؟',
        explanationAr: 'توجد سلسلتان متداخلتان فردي وزوجي',
        mcq: mcq,
        difficulty: 7,
      );
    }
    final a = _rngIntRange(rng, 1, 3);
    final b = _rngIntRange(rng, 2, 5);
    final seq = [a, b, a + b, a + 2 * b, 2 * a + 3 * b];
    final last = seq[seq.length - 1];
    final prev = seq[seq.length - 2];
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(last + prev), tag: 'OK'),
      _Choice(label: _formatInt(last + (last - prev)), tag: 'خ_فرق_ثابت_مفترض'),
      _Choice(label: _formatInt(last * 2), tag: 'خ_خلط_جمع_وضرب'),
      _Choice(label: _formatInt(last + 2), tag: 'خ_نمط_مضاعفة_مفقود'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'a': a, 'b': b},
      promptAr: 'أكمل النمط ${seq.map(_formatInt).join(" ثم ")} ثم ماذا؟',
      explanationAr: 'كل حد يساوي مجموع الحدين السابقين',
      mcq: mcq,
      difficulty: 8,
    );
  }

  _SeededRng _seededRng(FoundationGenerationContext context) {
    final seed = _rngHashInt([
      'maaserCyclesPatterns',
      context.axisId,
      context.seed,
      context.stepIndex,
    ]);
    return _SeededRng(seed);
  }

  String _deterministicTemplate(
    FoundationGenerationContext context,
    List<String> templates,
  ) {
    final rng = _SeededRng(
      _rngHashInt([
        'maaserCyclesPatterns',
        context.axisId,
        context.seed,
        context.stepIndex,
        'template',
      ]),
    );
    return templates[_rngIntRange(rng, 0, templates.length - 1)];
  }

  _ChoiceMcq _buildMcqSeeded(_SeededRng rng, List<_Choice> choices) {
    final list = <_Choice>[];
    for (var i = 0; i < choices.length; i++) {
      final c = choices[i];
      if (c.label.isNotEmpty &&
          !choices.take(i).any((x) => x.label == c.label)) {
        list.add(c);
        continue;
      }
      if (_days.contains(c.label)) {
        final alt = _days.firstWhere(
          (d) => !choices.asMap().entries.any(
            (e) => e.key != i && e.value.label == d,
          ),
          orElse: () => _days[0],
        );
        list.add(_Choice(label: alt, tag: c.tag));
        continue;
      }
      if (_directions.contains(c.label)) {
        final alt = _directions.firstWhere(
          (d) => !choices.asMap().entries.any(
            (e) => e.key != i && e.value.label == d,
          ),
          orElse: () => _directions[0],
        );
        list.add(_Choice(label: alt, tag: c.tag));
        continue;
      }
      list.add(
        _Choice(label: '${c.label} بديل ${_formatInt(i + 1)}', tag: c.tag),
      );
    }

    final normalized = <_Choice>[];
    final used = <String>{};
    for (var i = 0; i < list.length; i++) {
      final c = list[i];
      var label = c.label;
      var probe = 1;
      while (used.contains(label)) {
        label = '${c.label} بديل ${_formatInt(i + probe)}';
        probe += 1;
      }
      used.add(label);
      normalized.add(_Choice(label: label, tag: c.tag));
    }

    final shuffled = _shuffleChoice(normalized, rng);
    final correctIndex = shuffled.indexWhere((e) => e.tag == 'OK');
    return _ChoiceMcq(
      choices: shuffled.map((e) => e.label).toList(growable: false),
      correctIndex: correctIndex.clamp(0, 3),
      tags: shuffled.map((e) => e.tag).toList(growable: false),
    );
  }

  FoundationGeneratedItem _itemBase({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required String explanationAr,
    required _ChoiceMcq mcq,
    required int difficulty,
  }) {
    return FoundationGeneratedItem(
      itemId:
          'itm:maaserCyclesPatterns:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      promptAr: promptAr,
      choicesAr: mcq.choices,
      correctIndex: mcq.correctIndex,
      explanationAr: explanationAr,
      distractorTags: mcq.tags,
      difficulty: difficulty.clamp(1, 10),
      params: params,
    );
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

  static const Map<int, List<int>> _unitsCycles = <int, List<int>>{
    2: <int>[2, 4, 8, 6],
    3: <int>[3, 9, 7, 1],
    4: <int>[4, 6],
    7: <int>[7, 9, 3, 1],
    8: <int>[8, 4, 2, 6],
    9: <int>[9, 1],
  };

  int _unitsFromCycle(int base, int exp, bool zeroAsFirst) {
    final cycle = _unitsCycles[base] ?? <int>[base % 10];
    final rem = _modPositive(exp, cycle.length);
    if (zeroAsFirst && rem == 0) return cycle[0];
    final idx = rem == 0 ? cycle.length - 1 : rem - 1;
    return cycle[idx];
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

  int _modPositive(int n, int m) => ((n % m) + m) % m;

  int _weeklyAnswer(
    int startIndex,
    int nDays,
    String wording,
    String direction,
  ) {
    final r = _modPositive(nDays, 7);
    final baseStep = r == 0 ? 6 : (r - 1);
    final movedBase = direction == 'forward'
        ? _modPositive(startIndex + baseStep, 7)
        : _modPositive(startIndex - baseStep, 7);
    if (wording == 'بعد') return _modPositive(movedBase + 1, 7);
    if (wording == 'قبل') return _modPositive(movedBase - 1, 7);
    return movedBase;
  }

  String _toArabicDigits(String value) {
    final sb = StringBuffer();
    for (final rune in value.runes) {
      final ch = String.fromCharCode(rune);
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        sb.write(_digits[ch.codeUnitAt(0) - 48]);
      } else if (ch == '.') {
        sb.write('٫');
      } else if (ch == ',') {
        sb.write('٬');
      } else {
        sb.write(ch);
      }
    }
    return sb.toString();
  }

  String _formatInt(int n) {
    final sign = n < 0 ? '−' : '';
    return '$sign${_toArabicDigits('${n.abs()}')}';
  }

  String _toWordSmall(int n) {
    const map = <int, String>{
      1: 'واحد',
      2: 'اثنان',
      3: 'ثلاثة',
      4: 'أربعة',
      5: 'خمسة',
      6: 'ستة',
      7: 'سبعة',
      8: 'ثمانية',
      9: 'تسعة',
      10: 'عشرة',
      11: 'أحد عشر',
      12: 'اثنا عشر',
      13: 'ثلاثة عشر',
      14: 'أربعة عشر',
      15: 'خمسة عشر',
      16: 'ستة عشر',
      17: 'سبعة عشر',
      18: 'ثمانية عشر',
      19: 'تسعة عشر',
      20: 'عشرون',
      21: 'واحد وعشرون',
      22: 'اثنان وعشرون',
      23: 'ثلاثة وعشرون',
      24: 'أربعة وعشرون',
      25: 'خمسة وعشرون',
      26: 'ستة وعشرون',
      27: 'سبعة وعشرون',
      28: 'ثمانية وعشرون',
      29: 'تسعة وعشرون',
      30: 'ثلاثون',
      40: 'أربعون',
      50: 'خمسون',
      60: 'ستون',
      70: 'سبعون',
      80: 'ثمانون',
      90: 'تسعون',
      100: 'مئة',
      200: 'مئتان',
      300: 'ثلاث مئة',
      355: 'ثلاث مئة وخمسة وخمسون',
      365: 'ثلاث مئة وخمسة وستون',
    };
    return map[n] ?? _formatInt(n);
  }

  FoundationGeneratedItem _arithmeticSequence(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'as_nth_term',
      'as_sum_term_prev3',
      'as_sticks',
      'as_weekly_production',
      'as_first_negative',
    ]);

    if (template == 'as_nth_term') {
      final a1 = _rngIntRange(rng, 2, 12);
      final d = _rngIntRange(rng, 2, 8);
      final n = _rngIntRange(rng, 8, 25);
      final correct = a1 + (n - 1) * d;
      final missMinus1 = a1 + n * d;
      final plusInsteadMul = a1 + (n - 1) + d;
      final wrongFormula = a1 + n * (d - 1);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(missMinus1), tag: 'خ_نسي_نقص_واحد'),
        _Choice(
          label: _formatInt(plusInsteadMul),
          tag: 'خ_جمع_بدل_ضرب_في_الأساس',
        ),
        _Choice(label: _formatInt(wrongFormula), tag: 'خ_صيغة_الحد_النوني_خطأ'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'a1': a1, 'd': d, 'n': n},
        promptAr:
            'متتابعة حسابية حدها الأول ${_toWordSmall(a1)} وأساسها ${_toWordSmall(d)}، ما الحد رقم ${_toWordSmall(n)}؟',
        explanationAr:
            'الحد النوني يساوي الأول زائد ن ناقص واحد مضروب في الأساس',
        mcq: mcq,
        difficulty: 7,
      );
    }

    if (template == 'as_sum_term_prev3') {
      final a1 = _rngIntRange(rng, 3, 9);
      final d = _rngIntRange(rng, 2, 5);
      final n = _rngIntRange(rng, 8, 16);
      final an = a1 + (n - 1) * d;
      final sum = an + (an - d) + (an - 2 * d) + (an - 3 * d);
      final termOnly = an;
      final wrongStep = an + (an - 1) + (an - 2) + (an - 3);
      final missOne = an + (an - d) + (an - 2 * d);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(sum), tag: 'OK'),
        _Choice(label: _formatInt(termOnly), tag: 'خ_مجموع_بدل_حد'),
        _Choice(label: _formatInt(wrongStep), tag: 'خ_صيغة_الحد_النوني_خطأ'),
        _Choice(label: _formatInt(missOne), tag: 'خ_نسي_نقص_واحد'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'a1': a1, 'd': d, 'n': n},
        promptAr:
            'قيمة حد في متتابعة حسابية عند الرتبة ${_toWordSmall(n)} هي ${_toWordSmall(an)}، ما مجموع هذا الحد والثلاثة السابقة له؟',
        explanationAr: 'ارجع ثلاث رتب بالأساس نفسه ثم اجمع الحدود الأربعة',
        mcq: mcq,
        difficulty: 8,
      );
    }

    if (template == 'as_sticks') {
      final n = _rngIntRange(rng, 5, 20);
      final correct = 3 * n + 1;
      final wrongA = 3 * n - 1;
      final wrongB = 4 * n + 1;
      final wrongC = 3 * n;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongA), tag: 'خ_قاعدة_أعواد_خطأ'),
        _Choice(label: _formatInt(wrongB), tag: 'خ_قاعدة_أعواد_خطأ'),
        _Choice(label: _formatInt(wrongC), tag: 'خ_نسي_نقص_واحد'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'n': n},
        promptAr:
            'في نمط أعواد المربعات، عدد الأعواد في الشكل رقم ${_toWordSmall(n)} يساوي أي قيمة؟',
        explanationAr: 'قاعدة الأعواد الخطية هي ثلاثة ن زائد واحد',
        mcq: mcq,
        difficulty: 6,
      );
    }

    if (template == 'as_weekly_production') {
      final weekly = _rngIntRange(rng, 8, 40);
      final useQiyas = _rngIntRange(rng, 0, 1) == 0;
      final weeks = useQiyas ? 50 : 52;
      final correct = weekly * weeks;
      final wrongYear = weekly * (useQiyas ? 52 : 50);
      final wrongOne = correct + weekly;
      final wrongMix = weekly + weeks;
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongYear), tag: 'خ_سنة_افتراضية_خطأ'),
        _Choice(label: _formatInt(wrongOne), tag: 'خ_نسي_نقص_واحد'),
        _Choice(label: _formatInt(wrongMix), tag: 'خ_جمع_بدل_ضرب_في_الأساس'),
      ]);
      final prompt = useQiyas
          ? 'في سياق قياس، مصنع ينتج أسبوعيا ${_toWordSmall(weekly)} قطعة، كم ينتج في سنة؟'
          : 'مصنع ينتج أسبوعيا ${_toWordSmall(weekly)} قطعة في سنة ميلادية، كم ينتج في سنة؟';
      return _itemBase(
        context: context,
        templateId: template,
        params: {
          'weekly': weekly,
          'weeks': weeks,
          'useQiyas': useQiyas ? 1 : 0,
        },
        promptAr: prompt,
        explanationAr:
            'الإنتاج السنوي يساوي إنتاج الأسبوع مضروبا في عدد الأسابيع',
        mcq: mcq,
        difficulty: 7,
      );
    }

    final a1 = _rngIntRange(rng, 5, 20);
    final d = _rngIntRange(rng, 2, 6);
    final nFirstNeg = (a1 ~/ d) + 2;
    final correct = nFirstNeg;
    final early = nFirstNeg - 1;
    final plus = nFirstNeg + 1;
    final asSum = a1 + d;
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(correct), tag: 'OK'),
      _Choice(label: _formatInt(early), tag: 'خ_أول_سالب_مبكر'),
      _Choice(label: _formatInt(plus), tag: 'خ_صيغة_الحد_النوني_خطأ'),
      _Choice(label: _formatInt(asSum), tag: 'خ_مجموع_بدل_حد'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'a1': a1, 'd': d},
      promptAr:
          'متتابعة تبدأ بالقيمة ${_toWordSmall(a1)} وتنقص بمقدار ${_toWordSmall(d)} كل مرة، في أي رتبة يظهر أول حد سالب؟',
      explanationAr:
          'اختبر الحد العام وحدد أول رتبة يصبح عندها الحد أقل من صفر',
      mcq: mcq,
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _fractionPatterns(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'fr_quarter_inc',
      'fr_alt_sub',
      'fr_num_den_plus2',
      'fr_simplify',
    ]);

    if (template == 'fr_quarter_inc') {
      final startNum = _rngIntRange(rng, 1, 4);
      const den = 4;
      final seq = [
        _formatFrac(startNum, den),
        _formatFrac(startNum + 1, den),
        _formatFrac(startNum + 2, den),
      ];
      final correct = _formatFrac(startNum + 3, den);
      final halfInc = _formatFrac(startNum + 4, den);
      final rev = _formatFrac(startNum + 2, den);
      final flip = _formatFrac(den, startNum + 3);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: halfInc, tag: 'خ_زيادة_خطأ'),
        _Choice(label: rev, tag: 'خ_نمطين_مقلوب'),
        _Choice(label: flip, tag: 'خ_بسط_ومقام_مقلوب'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'startNum': startNum},
        promptAr: 'أكمل النمط ${seq.join(" ثم ")} ثم ماذا؟',
        explanationAr: 'الزيادة ثابتة بمقدار ربع في كل مرة',
        mcq: mcq,
        difficulty: 7,
      );
    }

    if (template == 'fr_alt_sub') {
      final startWhole = _rngIntRange(rng, 6, 10);
      final start = startWhole * 2;
      final seq = [
        _formatFrac(start, 2),
        _formatFrac(start - 3, 2),
        _formatFrac(start - 4, 2),
        _formatFrac(start - 7, 2),
      ];
      final correct = _formatFrac(start - 8, 2);
      final swapped = _formatFrac(start - 10, 2);
      final wrongInc = _formatFrac(start - 6, 2);
      final flip = _formatFrac(2, start - 8);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: swapped, tag: 'خ_نمطين_مقلوب'),
        _Choice(label: wrongInc, tag: 'خ_زيادة_خطأ'),
        _Choice(label: flip, tag: 'خ_بسط_ومقام_مقلوب'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'startWhole': startWhole},
        promptAr: 'أكمل النمط ${seq.join(" ثم ")} ثم ماذا؟',
        explanationAr: 'النمط يتناوب بين إنقاص واحد ونصف ثم نصف',
        mcq: mcq,
        difficulty: 8,
      );
    }

    if (template == 'fr_num_den_plus2') {
      final n = _rngIntRange(rng, 1, 4);
      final d = _rngIntRange(rng, 5, 8);
      final seq = [
        _formatFrac(n, d),
        _formatFrac(n + 2, d + 2),
        _formatFrac(n + 4, d + 4),
      ];
      final correct = _formatFrac(n + 6, d + 6);
      final wrongNum = _formatFrac(n + 8, d + 6);
      final wrongDen = _formatFrac(n + 6, d + 8);
      final flip = _formatFrac(d + 6, n + 6);
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: wrongNum, tag: 'خ_زيادة_خطأ'),
        _Choice(label: wrongDen, tag: 'خ_تبسيط_مهمل'),
        _Choice(label: flip, tag: 'خ_بسط_ومقام_مقلوب'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'n': n, 'd': d},
        promptAr: 'أكمل النمط ${seq.join(" ثم ")} ثم ماذا؟',
        explanationAr: 'يزيد البسط والمقام بمقدار اثنين كل خطوة',
        mcq: mcq,
        difficulty: 7,
      );
    }

    final numerator = _rngIntRange(rng, 6, 20);
    final denominator = _rngIntRange(rng, 4, 12);
    final g = _gcd(numerator, denominator);
    final simpN = numerator ~/ g;
    final simpD = denominator ~/ g;
    final correct = _formatFrac(simpN, simpD);
    final mixedWhole = numerator ~/ denominator;
    final mixedNum = numerator % denominator;
    final mixed = mixedNum == 0
        ? _formatInt(mixedWhole)
        : _formatMixed(mixedWhole, mixedNum, denominator);
    final unSimp = _formatFrac(numerator, denominator);
    final flip = _formatFrac(denominator, numerator);
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: correct, tag: 'OK'),
      _Choice(label: unSimp, tag: 'خ_تبسيط_مهمل'),
      _Choice(label: mixed, tag: 'خ_كسر_مخلوط'),
      _Choice(label: flip, tag: 'خ_بسط_ومقام_مقلوب'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'numerator': numerator, 'denominator': denominator},
      promptAr:
          'ما الصورة المبسطة للكسر ${_formatFrac(numerator, denominator)}؟',
      explanationAr:
          'قسّم البسط والمقام على أكبر قاسم مشترك ثم اكتب الصورة الأبسط',
      mcq: mcq,
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _shapePatternsText(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final template = _deterministicTemplate(context, [
      'sh_add_div',
      'sh_mul_div2',
      'sh_directions',
      'sh_mid_rule',
    ]);

    if (template == 'sh_add_div') {
      final a = _rngIntRange(rng, 4, 12);
      final b = _rngIntRange(rng, 4, 12);
      final k = _rngIntRange(rng, 2, 4);
      final correct = ((a + b) / k).floor();
      final mul = ((a * b) / k).floor();
      final wrongDiv = ((a + b) / (k + 1)).floor();
      final wrongRule = ((a + b) / 2).floor();
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(mul), tag: 'خ_ضرب_بدل_جمع'),
        _Choice(label: _formatInt(wrongDiv), tag: 'خ_قسمة_على_عدد_خطأ'),
        _Choice(label: _formatInt(wrongRule), tag: 'خ_قاعدة_شكل_خطأ'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'a': a, 'b': b, 'k': k},
        promptAr:
            'قاعدة شكل نصي تقول اجمع ${_toWordSmall(a)} و${_toWordSmall(b)} ثم اقسم على ${_toWordSmall(k)}، ما الناتج؟',
        explanationAr: 'استخرج القاعدة بدقة، هنا جمع ثم قسمة',
        mcq: mcq,
        difficulty: 6,
      );
    }

    if (template == 'sh_mul_div2') {
      final a = _rngIntRange(rng, 3, 9);
      final b = _rngIntRange(rng, 4, 10);
      final correct = ((a * b) / 2).floor();
      final wrongDiv3 = ((a * b) / 3).floor();
      final sumDiv2 = ((a + b) / 2).floor();
      final div4 = ((a * b) / 4).floor();
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: _formatInt(correct), tag: 'OK'),
        _Choice(label: _formatInt(wrongDiv3), tag: 'خ_قسمة_على_عدد_خطأ'),
        _Choice(label: _formatInt(sumDiv2), tag: 'خ_ضرب_بدل_جمع'),
        _Choice(label: _formatInt(div4), tag: 'خ_قاعدة_شكل_خطأ'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'a': a, 'b': b},
        promptAr:
            'في شكل نصي القاعدة هي اضرب ${_toWordSmall(a)} في ${_toWordSmall(b)} ثم اقسم على اثنين، ما القيمة؟',
        explanationAr: 'طبّق الضرب أولًا ثم القسمة على اثنين',
        mcq: mcq,
        difficulty: 6,
      );
    }

    if (template == 'sh_directions') {
      final step = _rngIntRange(rng, 5, 40);
      final rem = _modPositive(step, _directions.length);
      final idx = rem == 0 ? _directions.length - 1 : rem - 1;
      final correct = _directions[idx];
      final wrongOff = _directions[_modPositive(idx + 1, 4)];
      final wrongSwap = correct == 'يمين'
          ? 'يسار'
          : (correct == 'يسار'
                ? 'يمين'
                : (correct == 'أعلى' ? 'أسفل' : 'أعلى'));
      const wrongRem = 'يمين';
      final mcq = _buildMcqSeeded(rng, [
        _Choice(label: correct, tag: 'OK'),
        _Choice(label: wrongOff, tag: 'خ_اتجاهات_دورية_خطأ'),
        _Choice(label: wrongSwap, tag: 'خ_اتجاهات_دورية_خطأ'),
        _Choice(label: wrongRem, tag: 'خ_حساب_الباقي'),
      ]);
      return _itemBase(
        context: context,
        templateId: template,
        params: {'step': step},
        promptAr:
            'دورة الاتجاهات هي يمين ثم أعلى ثم يسار ثم أسفل، ما الاتجاه عند الخطوة ${_toWordSmall(step)}؟',
        explanationAr: 'حوّل رقم الخطوة إلى باقي قسمة على طول دورة الاتجاهات',
        mcq: mcq,
        difficulty: 7,
      );
    }

    final left = _rngIntRange(rng, 4, 12);
    final right = _rngIntRange(rng, 5, 15);
    final correct = (left + right) * 2;
    final divWrong = ((left + right) / 2).floor();
    final mulWrong = left * right;
    final ruleWrong = left + right + 2;
    final mcq = _buildMcqSeeded(rng, [
      _Choice(label: _formatInt(correct), tag: 'OK'),
      _Choice(label: _formatInt(divWrong), tag: 'خ_قسمة_على_عدد_خطأ'),
      _Choice(label: _formatInt(mulWrong), tag: 'خ_ضرب_بدل_جمع'),
      _Choice(label: _formatInt(ruleWrong), tag: 'خ_قاعدة_شكل_خطأ'),
    ]);
    return _itemBase(
      context: context,
      templateId: template,
      params: {'left': left, 'right': right},
      promptAr:
          'في شكل نصي الوسط يساوي مجموع الطرفين مضروبا في اثنين، إذا الطرفان ${_toWordSmall(left)} و${_toWordSmall(right)} فما الوسط؟',
      explanationAr: 'اجمع الطرفين ثم اضرب الناتج في اثنين',
      mcq: mcq,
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

  String _formatFrac(int num, int den) {
    if (den == 0) throw ArgumentError('مقام صفر');
    final sign = num * den < 0 ? '−' : '';
    final nAbs = num.abs();
    final dAbs = den.abs();
    final g = _gcd(nAbs, dAbs);
    final nn = nAbs ~/ g;
    final dd = dAbs ~/ g;
    return '$sign${_formatInt(nn)}⁄${_formatInt(dd)}';
  }

  String _formatMixed(int whole, int num, int den) {
    if (num == 0) return _formatInt(whole);
    return '${_formatInt(whole)} ${_formatFrac(num, den)}';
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
    final raw = kMaaserCyclesPatternsReplayJsonByKey[key];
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

class _ChoiceMcq {
  const _ChoiceMcq({
    required this.choices,
    required this.correctIndex,
    required this.tags,
  });

  final List<String> choices;
  final int correctIndex;
  final List<String> tags;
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
