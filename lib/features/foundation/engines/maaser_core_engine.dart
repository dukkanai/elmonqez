import 'dart:convert';
import 'dart:math';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_core_replay.dart';

class MaaserCoreEngineAdapter implements FoundationEngineAdapter {
  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    switch (context.axisId) {
      case 'axis:sop':
        return _generateSop(context, rng);
      case 'axis:harmonious':
        return _generateHarmonious(context, rng);
      case 'axis:factor':
        return _generateFactor(context, rng);
      case 'axis:sequence_sum':
        return _generateSequenceSum(context, rng);
      case 'axis:parity_sums':
        return _generateParitySums(context, rng);
      case 'axis:big_mul_div':
        return _generateBigMulDiv(context, rng);
      case 'axis:repeated_add':
        return _generateRepeatedAdd(context, rng);
      case 'axis:comprehensive':
        return _generateComprehensive(context, rng);
      default:
        return _generateSop(context, rng);
    }
  }

  FoundationGeneratedItem _generateSop(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final a = _rngIntRange(rng, 2, 9);
    final b = _rngIntRange(rng, 2, 9);
    final c = _rngIntRange(rng, 2, 9);
    final d = _rngIntRange(rng, 2, 6);
    final e = _rngIntRange(rng, 2, 3);
    final variant = _rngIntRange(rng, 1, 3);

    late final String prompt;
    late final num correct;
    late final num wrongMulOrder;
    late final num wrongParens;
    late final num wrongExponent;

    if (variant == 1) {
      prompt = '$a + $b × ($c - $d) ^ $e';
      final par = c - d;
      correct = a + b * pow(par, e);
      wrongMulOrder = (a + b) * pow(par, e);
      wrongParens = a + b * c - pow(d, e);
      wrongExponent = a + b * (par * e);
    } else if (variant == 2) {
      prompt = '($a + $b) × $c ÷ $d';
      final top = (a + b) * c;
      final safeD = top % d == 0 ? d : 1;
      correct = top / safeD;
      wrongMulOrder = a + b * c / safeD;
      wrongParens = a + b * c - safeD;
      wrongExponent = (a + b) * pow(c, 2) / safeD;
    } else {
      final top = a * b + c;
      final safeD = top % d == 0 ? d : 1;
      prompt = '$a × $b + $c ÷ $safeD';
      correct = a * b + c / safeD;
      wrongMulOrder = (a * b + c) / safeD;
      wrongParens = a * (b + c) / safeD;
      wrongExponent = pow(a, b) + c / safeD;
    }

    final normalized = _normalizeChoicesSeeded(correct, [
      wrongMulOrder,
      wrongParens,
      wrongExponent,
    ], rng);
    final choices = normalized.choices;
    final mapping = normalized.mapping;
    final correctIndex = normalized.correctIndex;

    const tags = <String>[
      'SOP_LEFT_TO_RIGHT_WRONG',
      'SOP_IGNORE_PARENS',
      'SOP_EXPONENT_AS_MUL',
      'SOP_ADD_BEFORE_MUL',
    ];
    final distractorTags = <String>[];
    for (final value in mapping) {
      if (value == correct) {
        distractorTags.add('');
      } else if (value == wrongMulOrder) {
        distractorTags.add(tags[0]);
      } else if (value == wrongParens) {
        distractorTags.add(tags[1]);
      } else if (value == wrongExponent) {
        distractorTags.add(tags[2]);
      } else {
        distractorTags.add(tags[3]);
      }
    }

    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'sop:v$variant',
      promptAr: 'احسب قيمة التعبير: $prompt',
      choicesAr: choices,
      correctIndex: correctIndex,
      explanationAr:
          'احترم ترتيب العمليات: الأقواس والأسس أولًا ثم الضرب/القسمة ثم الجمع/الطرح.',
      difficulty: 6,
      distractorTags: distractorTags,
      params: {'a': a, 'b': b, 'c': c, 'd': d, 'e': e, 'variant': variant},
    );
  }

  FoundationGeneratedItem _generateBigMulDiv(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final sub = _rngIntRange(rng, 1, 5);

    if (sub == 1) {
      final a = _rngIntRange(rng, 12, 99);
      final b = _rngIntRange(rng, 12, 99);
      final correct = (a * b) % 10;
      final normalized = _normalizeChoicesSeeded(correct, [
        (a + b) % 10,
        ((a % 10) + (b % 10)) % 10,
        (a * b) % 100,
      ], rng);
      final distractorTags = normalized.choices
          .map((c) => num.parse(c) == correct ? '' : 'UNITS_DIGIT_MISS')
          .toList(growable: false);
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'big:units_mul',
        promptAr: 'ما رقم الآحاد في ناتج $a × $b؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'يكفي ضرب رقمَي الآحاد ثم أخذ الآحاد.',
        difficulty: 6,
        distractorTags: distractorTags,
        params: {'a': a, 'b': b, 'sub': sub},
      );
    }

    if (sub == 2) {
      final divisor = _rngIntRange(rng, 7, 19);
      final quotient = _rngIntRange(rng, 11, 49);
      final dividend = divisor * quotient;
      final options = _shuffleNums([
        quotient,
        quotient + 1,
        quotient - 1,
        quotient + 2,
      ], rng);
      var correctIndex = options.indexOf(quotient);
      if (correctIndex < 0) correctIndex = 0;
      if (correctIndex > 3) correctIndex = 3;
      final distractorTags = options
          .map((v) => v == quotient ? '' : 'ZERO_TRAP')
          .toList(growable: false);
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'big:division',
        promptAr: 'إذا كان $dividend ÷ $divisor = س، فما قيمة س؟',
        choicesAr: options.take(4).map((v) => '$v').toList(growable: false),
        correctIndex: correctIndex,
        explanationAr: 'تحقق بالضرب العكسي بسرعة.',
        difficulty: 5,
        distractorTags: distractorTags,
        params: {'dividend': dividend, 'divisor': divisor, 'sub': sub},
      );
    }

    if (sub == 3) {
      final a = _rngIntRange(rng, 20, 99);
      final b = _rngIntRange(rng, 20, 99);
      final lastTwo = (a * b) % 100;
      final tens = lastTwo ~/ 10;
      final normalized = _normalizeChoicesSeeded(tens, [
        lastTwo % 10,
        (tens + 1) % 10,
        (tens + 9) % 10,
      ], rng);
      final distractorTags = normalized.choices
          .map((c) => num.parse(c) == tens ? '' : 'TENS_DIGIT_MISS')
          .toList(growable: false);
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'big:tens',
        promptAr: 'ما خانة العشرات من آخر رقمين في ناتج $a × $b؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'احسب آخر رقمين ذهنيًا ثم خذ خانة العشرات.',
        difficulty: 7,
        distractorTags: distractorTags,
        params: {'a': a, 'b': b, 'sub': sub},
      );
    }

    if (sub == 4) {
      final a = _rngIntRange(rng, 18, 42);
      final b = _rngIntRange(rng, 11, 29);
      final c = _rngIntRange(rng, 4, 13);
      final correct = a * (b + c);
      final normalized = _normalizeChoicesSeeded(correct, [
        a * b + c,
        (a + b) * c,
        a * b + a * c + a,
      ], rng);
      final distractorTags = normalized.choices
          .map((text) => num.parse(text) == correct ? '' : 'ZERO_TRAP')
          .toList(growable: false);
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'big:grouping',
        promptAr: 'احسب بسرعة: $a × ($b + $c)',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'الإبدال والتجميع يقللان الخطوات الذهنية.',
        difficulty: 6,
        distractorTags: distractorTags,
        params: {'a': a, 'b': b, 'c': c, 'sub': sub},
      );
    }

    final a = _rngIntRange(rng, 80, 140);
    final b = _rngIntRange(rng, 80, 140);
    final c = a + _rngIntRange(rng, -8, 8);
    final d = b + _rngIntRange(rng, -8, 8);
    final left = a * b;
    final right = c * d;
    final correct = left > right ? 1 : (left < right ? -1 : 0);
    const labels = <String>[
      'الأول أكبر',
      'الثاني أكبر',
      'متساويان',
      'لا يمكن الجزم',
    ];
    final labelByValue = <int, String>{
      1: labels[0],
      -1: labels[1],
      0: labels[2],
      2: labels[3],
    };
    final candidateValues = _shuffleNums([
      1,
      -1,
      0,
      2,
    ], rng).map((v) => v.round()).toList(growable: false);
    final choices = candidateValues
        .map((v) => labelByValue[v] ?? labels[3])
        .toList(growable: false);
    var correctIndex = candidateValues.indexOf(correct);
    if (correctIndex < 0) correctIndex = 0;
    if (correctIndex > 3) correctIndex = 3;
    final distractorTags = List<String>.generate(
      choices.length,
      (idx) => idx == correctIndex ? '' : 'DELTA_COMPARE_WRONG',
      growable: false,
    );
    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'big:delta',
      promptAr: 'قارن بسرعة بين $a×$b و $c×$d.',
      choicesAr: choices,
      correctIndex: correctIndex,
      explanationAr: 'استخدم طريقة الفرق بدل الضرب الكامل.',
      difficulty: 8,
      distractorTags: distractorTags,
      params: {'a': a, 'b': b, 'c': c, 'd': d, 'sub': sub},
    );
  }

  FoundationGeneratedItem _generateHarmonious(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final decimalMode = _rngIntRange(rng, 0, 1);

    if (decimalMode == 1) {
      final nums = <num>[0.1, 0.2, 0.3, 0.4, 0.6, 0.7, 0.8, 0.9];
      final list = _shuffleNums(nums, rng).take(9).toList(growable: false);
      final sum = list.fold<num>(0, (acc, value) => acc + value);
      final correct = num.parse(sum.toStringAsFixed(2));
      final normalized = _normalizeChoicesSeeded(correct, [
        correct + 0.1,
        correct - 0.1,
        correct + 1,
      ], rng);
      final distractorTags = <String>[];
      for (final choice in normalized.choices) {
        final v = num.parse(choice);
        if (v == correct) {
          distractorTags.add('');
        } else if ((v - correct).abs() == 0.1) {
          distractorTags.add('HARM_DECIMAL_PLACE');
        } else if ((v - correct).abs() == 1) {
          distractorTags.add('HARM_PAIR_MISCOUNT');
        } else {
          distractorTags.add('HARM_FILTER_ONES_TENS_MISS');
        }
      }
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'harm:decimal',
        promptAr:
            'اجمع الأعداد التالية بسرعة: ${list.map(_decimalText).join(' + ')}',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'كوّن أزواجًا تكمل 1 لتقليل الحمل الذهني.',
        difficulty: 6,
        distractorTags: distractorTags,
        params: {'count': list.length},
      );
    }

    final pairCount = _rngIntRange(rng, 3, 5);
    final list = <num>[];
    for (var i = 0; i < pairCount; i++) {
      final a = _rngIntRange(rng, 10, 90);
      list.add(a);
      list.add(100 - a);
    }
    final extra = _rngIntRange(rng, 2, 40) * 10;
    list.add(extra);
    final shuffled = _shuffleNums(list, rng);
    final correct = shuffled.fold<num>(0, (acc, value) => acc + value);
    final normalized = _normalizeChoicesSeeded(correct, [
      correct + 100,
      correct - 100,
      correct + 10,
    ], rng);
    final distractorTags = <String>[];
    for (final choice in normalized.choices) {
      final v = num.parse(choice);
      if (v == correct) {
        distractorTags.add('');
      } else if ((v - correct).abs() == 10) {
        distractorTags.add('HARM_FILTER_ONES_TENS_MISS');
      } else if ((v - correct).abs() == 100) {
        distractorTags.add('HARM_PAIR_MISCOUNT');
      } else {
        distractorTags.add('HARM_DECIMAL_PLACE');
      }
    }

    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'harm:int',
      promptAr:
          'المجموع النهائي للأعداد التالية يساوي؟ ${shuffled.map(_decimalText).join(' + ')}',
      choicesAr: normalized.choices,
      correctIndex: normalized.correctIndex,
      explanationAr: 'اجمع الأزواج التي تعطي 100 ثم أضف الباقي.',
      difficulty: 5,
      distractorTags: distractorTags,
      params: {'pairCount': pairCount, 'extra': extra},
    );
  }

  FoundationGeneratedItem _generateFactor(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    const factors = <int>[5, 7, 11];
    final factor = factors[_rngIntRange(rng, 0, factors.length - 1)];
    final inner = <int>[
      _rngIntRange(rng, 2, 9),
      _rngIntRange(rng, 2, 9),
      _rngIntRange(rng, 2, 9),
    ];
    final values = inner.map((n) => n * factor).toList(growable: false);
    final correct = values[0] + values[1] + values[2];
    final wrongA = values[0] + values[1] + inner[2];
    final wrongB = (inner[0] + inner[1] + inner[2]) * (factor - 1);
    final wrongC = values[0] + values[1] + values[2] + factor;
    final normalized = _normalizeChoicesSeeded(correct, [
      wrongA,
      wrongB,
      wrongC,
    ], rng);
    final distractorTags = <String>[];
    for (final choice in normalized.choices) {
      final v = num.parse(choice);
      if (v == correct) {
        distractorTags.add('');
      } else if (v == wrongA) {
        distractorTags.add('FACTOR_NOT_EXTRACTED');
      } else if (v == wrongB) {
        distractorTags.add('FACTOR_WRONG_COMMON');
      } else {
        distractorTags.add('FACTOR_SUM_INSIDE_ERROR');
      }
    }

    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'factor:basic',
      promptAr: 'احسب بسرعة باستخدام العامل المشترك: ${values.join(' + ')}',
      choicesAr: normalized.choices,
      correctIndex: normalized.correctIndex,
      explanationAr: 'اسحب العامل المشترك ثم اجمع ما بداخله.',
      difficulty: 5,
      distractorTags: distractorTags,
      params: {
        'factor': factor,
        'a': values[0],
        'b': values[1],
        'c': values[2],
      },
    );
  }

  FoundationGeneratedItem _generateSequenceSum(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final variant = _rngIntRange(rng, 1, 4);

    if (variant == 1) {
      final n = _rngIntRange(rng, 12, 80);
      final correct = _seqSum(n);
      final normalized = _normalizeChoicesSeeded(correct, [
        n * (n + 1),
        correct - n,
        correct + n,
      ], rng);
      final distractorTags = <String>[];
      for (final choice in normalized.choices) {
        final v = num.parse(choice);
        if (v == correct) {
          distractorTags.add('');
        } else if (v == n * (n + 1)) {
          distractorTags.add('SEQ_FORGET_DIV2');
        } else if (v == correct - n) {
          distractorTags.add('SEQ_OFF_BY_ONE');
        } else {
          distractorTags.add('SEQ_INCLUDE_HALVES');
        }
      }
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'seq:1_to_n',
        promptAr: 'ما مجموع الأعداد من ١ إلى $n؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'استخدم الصيغة: ن(ن+١)÷٢.',
        difficulty: 5,
        distractorTags: distractorTags,
        params: {'n': n},
      );
    }

    if (variant == 2) {
      final m = _rngIntRange(rng, 2, 35);
      final n = _rngIntRange(rng, m + 5, m + 45);
      final correct = _seqSum(n) - _seqSum(m - 1);
      final normalized = _normalizeChoicesSeeded(correct, [
        _seqSum(n) - _seqSum(m),
        _seqSum(n - m),
        correct + (n - m),
      ], rng);
      final distractorTags = <String>[];
      for (final choice in normalized.choices) {
        final v = num.parse(choice);
        if (v == correct) {
          distractorTags.add('');
        } else if (v == _seqSum(n) - _seqSum(m)) {
          distractorTags.add('SEQ_OFF_BY_ONE');
        } else if (v == _seqSum(n - m)) {
          distractorTags.add('SEQ_SQUARE_WRONG_ORDER');
        } else {
          distractorTags.add('SEQ_INCLUDE_HALVES');
        }
      }
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'seq:m_to_n',
        promptAr: 'ما مجموع الأعداد من $m إلى $n؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr:
            'مجموع من م إلى ن = مجموع من ١ إلى ن ناقص مجموع من ١ إلى (م-١).',
        difficulty: 6,
        distractorTags: distractorTags,
        params: {'m': m, 'n': n},
      );
    }

    if (variant == 3) {
      final first = _rngIntRange(rng, 1, 5) * 10;
      final last = _rngIntRange(rng, first ~/ 10 + 4, 9) * 10;
      final count = ((last - first) ~/ 10) + 1;
      final correct = ((first + last) * count) / 2;
      final normalized = _normalizeChoicesSeeded(correct, [
        correct - 10,
        correct + 10,
        (first + last) * count,
      ], rng);
      final distractorTags = <String>[];
      for (final choice in normalized.choices) {
        final v = num.parse(choice);
        if (v == correct) {
          distractorTags.add('');
        } else if (v == (first + last) * count) {
          distractorTags.add('SEQ_FORGET_DIV2');
        } else if ((v - correct).abs() == 10) {
          distractorTags.add('SEQ_OFF_BY_ONE');
        } else {
          distractorTags.add('SEQ_SQUARE_WRONG_ORDER');
        }
      }
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'seq:step10',
        promptAr: 'مجموع المتتالية $first، ${first + 10} ... $last يساوي؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr: 'المتتالية الحسابية: (الأول + الأخير) × عدد الحدود / 2.',
        difficulty: 6,
        distractorTags: distractorTags,
        params: {'first': first, 'last': last},
      );
    }

    final n = _rngIntRange(rng, 8, 18);
    final sumValue = _seqSum(n);
    final options = _shuffleNums([n, n + 1, n - 1, n + 2], rng);
    var correctIndex = options.indexOf(n);
    if (correctIndex < 0) correctIndex = 0;
    if (correctIndex > 3) correctIndex = 3;
    final distractorTags = <String>[];
    for (final option in options.take(4)) {
      if (option == n) {
        distractorTags.add('');
      } else if (option == n + 1 || option == n - 1) {
        distractorTags.add('SEQ_OFF_BY_ONE');
      } else {
        distractorTags.add('SEQ_SQUARE_WRONG_ORDER');
      }
    }
    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'seq:inverse',
      promptAr: 'إذا كان مجموع ١ إلى ن يساوي $sumValue، فما قيمة ن؟',
      choicesAr: options.take(4).map((v) => '$v').toList(growable: false),
      correctIndex: correctIndex,
      explanationAr: 'حل المعادلة: ن(ن+١)÷٢ = المجموع.',
      difficulty: 7,
      distractorTags: distractorTags,
      params: {'sumValue': sumValue},
    );
  }

  FoundationGeneratedItem _generateParitySums(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final evenMax = _rngIntRange(rng, 20, 80);
    final oddMax = evenMax - 1;
    final evenCount = (evenMax / 2).floor();
    final oddCount = (oddMax + 1) / 2;
    final evenSum = evenCount * (evenCount + 1);
    final oddSum = oddCount * oddCount;
    final correct = oddSum - evenSum;
    final normalized = _normalizeChoicesSeeded(correct, [
      oddSum + evenSum,
      oddCount * (oddCount + 1),
      evenCount * evenCount,
    ], rng);
    final wrongA = oddSum + evenSum;
    final wrongB = oddCount * (oddCount + 1);
    final wrongC = evenCount * evenCount;
    final distractorTags = <String>[];
    for (final choice in normalized.choices) {
      final v = num.parse(choice);
      if (v == correct) {
        distractorTags.add('');
      } else if (v == wrongB || v == wrongC) {
        distractorTags.add('PARITY_WRONG_FORMULA');
      } else if (v == wrongA) {
        distractorTags.add('PARITY_SIGN_ERROR');
      } else {
        distractorTags.add('PARITY_WRONG_COUNT');
      }
    }
    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'parity:diff',
      promptAr:
          'احسب (مجموع الأعداد الفردية من ١ إلى $oddMax) − (مجموع الأعداد الزوجية من ٢ إلى $evenMax).',
      choicesAr: normalized.choices,
      correctIndex: normalized.correctIndex,
      explanationAr: 'الفردي حتى (٢ك-١) = ك²، والزوجي حتى ٢ك = ك(ك+١).',
      difficulty: 6,
      distractorTags: distractorTags,
      params: {'oddMax': oddMax, 'evenMax': evenMax},
    );
  }

  FoundationGeneratedItem _generateRepeatedAdd(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final mode = _rngIntRange(rng, 0, 1);
    final k = _rngIntRange(rng, 4, 25);

    if (mode == 0) {
      final x = _rngIntRange(rng, 2, 18);
      final correct = x * k;
      final normalized = _normalizeChoicesSeeded(correct, [
        x + k,
        x * (k - 1),
        correct + k,
      ], rng);
      final distractorTags = <String>[];
      for (final value in normalized.mapping) {
        if (value == correct) {
          distractorTags.add('');
        } else if (value == x + k) {
          distractorTags.add('REP_ADD_K_PLUS_X');
        } else if (value == x * (k - 1)) {
          distractorTags.add('REP_MUL_WRONG_K');
        } else {
          distractorTags.add('REP_FRACTION_NO_SIMPLIFY');
        }
      }
      return FoundationGeneratedItem(
        itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'rep:int',
        promptAr: 'العدد $x مكرر $k مرات. ما الناتج؟',
        choicesAr: normalized.choices,
        correctIndex: normalized.correctIndex,
        explanationAr:
            'الجمع المتكرر يتحول مباشرة إلى ضرب: القيمة × عدد التكرارات.',
        difficulty: 4,
        distractorTags: distractorTags,
        params: {'x': x, 'k': k},
      );
    }

    const denominators = <int>[2, 4, 5, 8, 10, 20, 40];
    final denominator =
        denominators[_rngIntRange(rng, 0, denominators.length - 1)];
    final numerator = _rngIntRange(rng, 1, denominator - 1);
    final resultNumerator = numerator * k;
    final simplified = _fractionText(resultNumerator, denominator);
    final wrongA = _fractionText(resultNumerator, denominator * 2);
    final wrongB = _fractionText(numerator + k, denominator);
    final wrongC = _fractionText(resultNumerator + denominator, denominator);
    final values = _shuffleTexts([simplified, wrongA, wrongB, wrongC], rng);
    var correctIndex = values.indexOf(simplified);
    if (correctIndex < 0) correctIndex = 0;
    if (correctIndex > 3) correctIndex = 3;

    final distractorTags = <String>[];
    for (final value in values) {
      if (value == simplified) {
        distractorTags.add('');
      } else if (value == wrongB) {
        distractorTags.add('REP_ADD_K_PLUS_X');
      } else if (value == wrongA) {
        distractorTags.add('REP_FRACTION_NO_SIMPLIFY');
      } else {
        distractorTags.add('REP_MUL_WRONG_K');
      }
    }

    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'rep:fraction',
      promptAr:
          '${_fractionText(numerator, denominator)} مكرر $k مرة. ما الناتج المبسط؟',
      choicesAr: values.take(4).toList(growable: false),
      correctIndex: correctIndex,
      explanationAr: 'اضرب البسط في عدد التكرارات ثم بسّط الكسر.',
      difficulty: 5,
      distractorTags: distractorTags,
      params: {'numerator': numerator, 'denominator': denominator, 'k': k},
    );
  }

  FoundationGeneratedItem _generateComprehensive(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId, 'comp']),
    );
    const weak = <String>['axis:sop', 'axis:repeated_add'];
    const strongPool = <String>[
      'axis:harmonious',
      'axis:factor',
      'axis:sequence_sum',
      'axis:parity_sums',
      'axis:big_mul_div',
    ];
    final pickWeak = rng.nextDouble() < 0.6;
    final sourceAxis = pickWeak
        ? weak[_rngIntRange(rng, 0, weak.length - 1)]
        : strongPool[_rngIntRange(rng, 0, strongPool.length - 1)];
    final delegated = _generateAxisById(
      FoundationGenerationContext(
        engineId: context.engineId,
        axisId: sourceAxis,
        seed: context.seed,
        stepIndex: context.stepIndex,
      ),
    );

    return FoundationGeneratedItem(
      itemId: delegated.itemId,
      engineId: delegated.engineId,
      axisId: 'axis:comprehensive',
      templateId: 'comprehensive:$sourceAxis:${delegated.templateId}',
      promptAr: 'تدريب شامل | ${delegated.promptAr}',
      choicesAr: delegated.choicesAr,
      correctIndex: delegated.correctIndex,
      explanationAr: delegated.explanationAr,
      difficulty: delegated.difficulty,
      distractorTags: delegated.distractorTags,
      params: {...?delegated.params, 'source_axis': sourceAxis},
    );
  }

  FoundationGeneratedItem _generateAxisById(
    FoundationGenerationContext context,
  ) {
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    switch (context.axisId) {
      case 'axis:sop':
        return _generateSop(context, rng);
      case 'axis:harmonious':
        return _generateHarmonious(context, rng);
      case 'axis:factor':
        return _generateFactor(context, rng);
      case 'axis:sequence_sum':
        return _generateSequenceSum(context, rng);
      case 'axis:parity_sums':
        return _generateParitySums(context, rng);
      case 'axis:big_mul_div':
        return _generateBigMulDiv(context, rng);
      case 'axis:repeated_add':
        return _generateRepeatedAdd(context, rng);
      default:
        return _generateSop(context, rng);
    }
  }

  _ChoiceSet _normalizeChoicesSeeded(
    num correct,
    List<num> distractors,
    _SeededRng rng,
  ) {
    final candidates = _uniqueFiniteNumbers([
      correct,
      ...distractors,
    ]).take(8).toList();
    while (candidates.length < 4) {
      candidates.add(correct + _rngIntRange(rng, -9, 9));
    }
    final base = _uniqueFiniteNumbers(candidates).take(4).toList();
    while (base.length < 4) {
      final candidate = correct + _rngIntRange(rng, -9, 9);
      if (!base.contains(candidate)) {
        base.add(candidate);
      }
    }
    if (!base.contains(correct)) {
      if (base.isEmpty) {
        base.add(correct);
      } else {
        base[0] = correct;
      }
    }
    final shuffled = _shuffleNums(base, rng);
    var correctIndex = shuffled.indexOf(correct);
    if (correctIndex < 0) correctIndex = 0;
    if (correctIndex > 3) correctIndex = 3;
    final values = shuffled.take(4).toList(growable: false);
    return _ChoiceSet(
      choices: values.map(_decimalText).toList(growable: false),
      correctIndex: correctIndex,
      mapping: values,
    );
  }

  List<num> _uniqueFiniteNumbers(List<num> values) {
    final out = <num>[];
    for (final value in values) {
      if (!value.isFinite) continue;
      if (!out.contains(value)) out.add(value);
    }
    return out;
  }

  List<num> _shuffleNums(List<num> list, _SeededRng rng) {
    final copy = List<num>.from(list);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }

  List<String> _shuffleTexts(List<String> list, _SeededRng rng) {
    final copy = List<String>.from(list);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }

  String _fractionText(int numerator, int denominator) {
    final g = _gcd(numerator.abs(), denominator.abs());
    final n = numerator ~/ g;
    final d = denominator ~/ g;
    if (d == 1) return '$n';
    return '$n/$d';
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

  int _seqSum(int n) => (n * (n + 1)) ~/ 2;

  String _decimalText(num n) {
    if (n == n.roundToDouble()) return n.round().toString();
    var s = n.toStringAsFixed(2);
    s = s.replaceFirst(RegExp(r'\.00$'), '');
    s = s.replaceFirst(RegExp(r'0$'), '');
    return s;
  }

  int _rngHashInt(List<Object> parts) {
    var h = 2166136261;
    for (final part in parts) {
      final text = '$part';
      for (var i = 0; i < text.length; i++) {
        h ^= text.codeUnitAt(i);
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
    final raw = kMaaserCoreReplayJsonByKey[key];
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

class _ChoiceSet {
  const _ChoiceSet({
    required this.choices,
    required this.correctIndex,
    required this.mapping,
  });

  final List<String> choices;
  final int correctIndex;
  final List<num> mapping;
}

class _SeededRng {
  _SeededRng(this._seed);

  int _seed;

  double nextDouble() {
    _seed = (_seed + 0x6d2b79f5) & 0xffffffff;
    var x = _imul32(_seed ^ (_seed >> 15), 1 | _seed);
    x ^= x + _imul32(x ^ (x >> 7), 61 | x);
    final out = (x ^ (x >> 14)) & 0xffffffff;
    return out / 4294967296;
  }

  int _imul32(int a, int b) {
    final ah = (a >> 16) & 0xffff;
    final al = a & 0xffff;
    final bh = (b >> 16) & 0xffff;
    final bl = b & 0xffff;
    return ((al * bl) + ((((ah * bl) + (al * bh)) & 0xffff) << 16)) &
        0xffffffff;
  }
}
