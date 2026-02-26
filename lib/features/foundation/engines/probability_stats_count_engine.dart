import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/probability_stats_count_replay.dart';

class ProbabilityStatsCountEngineAdapter implements FoundationEngineAdapter {
  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    switch (context.axisId) {
      case 'a_sample_space':
        return _sampleSpace(context, rng);
      case 'a_prob_basics':
        return _probBasics(context, rng);
      case 'a_prob_complements_unknown':
        return _probComplementsUnknown(context, rng);
      case 'a_prob_compound':
        return _probCompound(context, rng);
      case 'a_prob_without_replacement':
        return _probWithoutReplacement(context, rng);
      case 'a_counting_principle':
        return _countingPrinciple(context, rng);
      case 'a_statistics':
        return _statistics(context, rng);
      case 'a_perm_comb':
        return _permComb(context, rng);
      case 'a_hybrid':
        return _hybrid(context, rng);
      default:
        return _sampleSpace(context, rng);
    }
  }

  FoundationGeneratedItem _sampleSpace(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final seed = _rngHashInt([
      'foundation_probability_stats_count',
      context.axisId,
      context.stepIndex,
      context.seed,
      0,
    ]);
    final rng = _SeededRng(seed);
    final built = _axisSampleSpace(rng);
    final mcq = _buildChoiceMcq(built.correctLabel, built.wrongs, rng);
    return FoundationGeneratedItem(
      itemId:
          'itm:foundation_probability_stats_count:${context.axisId}:${_rngHashInt([seed, built.templateId])}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: built.templateId,
      promptAr: built.promptAr,
      choicesAr: mcq.choices,
      correctIndex: mcq.correctIndex,
      explanationAr: built.explanationAr,
      difficulty: built.difficulty,
      distractorTags: mcq.tags,
      params: built.params,
    );
  }

  _BuiltSampleSpace _axisSampleSpace(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final spinner = _rngIntRange(rng, 3, 8);
      const dice = 6;
      final correct = spinner * dice;
      return _BuiltSampleSpace(
        templateId: 'ss_mixed_spinner_dice',
        promptAr:
            'قرص دوار فيه ${_formatIntAr(spinner)} قطاعات متساوية ونرد عادل. كم عدد نواتج فضاء العينة للتجربة المركبة؟',
        explanationAr:
            'نطبق مبدأ العد: ${_formatIntAr(spinner)} × ${_formatIntAr(dice)} = ${_formatIntAr(correct)}.',
        params: {
          'mode': mode,
          'spinner': spinner,
          'dice': dice,
          'correct': correct,
        },
        correctLabel: _formatIntAr(correct),
        wrongs: [
          _Choice(label: _formatIntAr(spinner + dice), tag: 'خ_نسي_مبدأ_الضرب'),
          _Choice(label: _formatIntAr(spinner), tag: 'خ_عد_فضاء_غير_صحيح'),
          _Choice(label: _formatIntAr(dice), tag: 'خ_خلط_الحدث_والفضاء'),
        ],
        difficulty: 4,
      );
    }
    if (mode == 2) {
      const coins = 2;
      const dice = 6;
      const correct = coins * dice;
      return _BuiltSampleSpace(
        templateId: 'ss_coin_dice',
        promptAr: 'قطعة نقد ونرد عادل. كم عدد النواتج الممكنة؟',
        explanationAr:
            'عدد نواتج قطعة النقد ${_formatIntAr(coins)}، وعدد نواتج النرد ${_formatIntAr(dice)}، إذن الفضاء ${_formatIntAr(correct)}.',
        params: {
          'mode': mode,
          'coins': coins,
          'dice': dice,
          'correct': correct,
        },
        correctLabel: _formatIntAr(correct),
        wrongs: [
          _Choice(label: _formatIntAr(coins + dice), tag: 'خ_نسي_مبدأ_الضرب'),
          _Choice(
            label: _formatIntAr(_coinSidesCount(coins, dice)),
            tag: 'خ_عد_فضاء_غير_صحيح',
          ),
          _Choice(label: _formatIntAr(dice - 1), tag: 'خ_خلط_الحدث_والفضاء'),
        ],
        difficulty: 3,
      );
    }
    final doorsIn = _rngIntRange(rng, 2, 6);
    final doorsOut = _rngIntRange(rng, 2, 6);
    final correct = doorsIn * doorsOut;
    return _BuiltSampleSpace(
      templateId: 'ss_doors',
      promptAr:
          'للقاعة ${_formatIntAr(doorsIn)} أبواب دخول و ${_formatIntAr(doorsOut)} أبواب خروج. كم طريقة مختلفة للدخول والخروج؟',
      explanationAr:
          'نختار باب دخول ثم باب خروج: ${_formatIntAr(doorsIn)} × ${_formatIntAr(doorsOut)} = ${_formatIntAr(correct)}.',
      params: {
        'mode': mode,
        'doorsIn': doorsIn,
        'doorsOut': doorsOut,
        'correct': correct,
      },
      correctLabel: _formatIntAr(correct),
      wrongs: [
        _Choice(
          label: _formatIntAr(doorsIn + doorsOut),
          tag: 'خ_نسي_مبدأ_الضرب',
        ),
        _Choice(
          label: _formatIntAr((doorsIn - doorsOut).abs()),
          tag: 'خ_عد_فضاء_غير_صحيح',
        ),
        _Choice(label: _formatIntAr(doorsIn), tag: 'خ_خلط_الحدث_والفضاء'),
      ],
      difficulty: 4,
    );
  }

  _ChoiceMcq _buildChoiceMcq(
    String correctLabel,
    List<_Choice> wrongs,
    _SeededRng rng,
  ) {
    final byLabel = <String, _Choice>{};
    byLabel[correctLabel] = _Choice(label: correctLabel, tag: 'OK');
    for (final wrong in wrongs) {
      if (wrong.label.isEmpty ||
          wrong.label == correctLabel ||
          wrong.tag == 'OK' ||
          byLabel.containsKey(wrong.label)) {
        continue;
      }
      byLabel[wrong.label] = wrong;
    }

    final options = byLabel.values.toList(growable: true);
    var fillerIndex = 1;
    while (options.length < 4) {
      final label = 'اختيار ${_formatIntAr(fillerIndex)}';
      if (!byLabel.containsKey(label)) {
        final filler = _Choice(label: label, tag: 'خ_تمويه_افتراضي');
        options.add(filler);
        byLabel[label] = filler;
      }
      fillerIndex += 1;
    }

    final shuffled = _shuffleChoice(options.take(4).toList(), rng);
    var correctIndex = shuffled.indexWhere((x) => x.label == correctLabel);
    if (correctIndex < 0) {
      shuffled[0] = _Choice(label: correctLabel, tag: 'OK');
      correctIndex = 0;
    }
    final tags = <String>[];
    for (var i = 0; i < shuffled.length; i++) {
      final choice = shuffled[i];
      tags.add(
        i == correctIndex
            ? 'OK'
            : (choice.tag == 'OK' ? 'خ_تمويه_افتراضي' : choice.tag),
      );
    }
    return _ChoiceMcq(
      choices: shuffled.map((e) => e.label).toList(growable: false),
      correctIndex: correctIndex.clamp(0, 3),
      tags: tags.take(4).toList(growable: false),
    );
  }

  List<_Choice> _shuffleChoice(List<_Choice> list, _SeededRng rng) {
    final copy = List<_Choice>.from(list);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }

  int _coinSidesCount(int coins, int dice) => coins + dice - 1;

  static const List<String> _arabicIndic = [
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

  String _toArabicIndic(String input) {
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        sb.write(_arabicIndic[ch.codeUnitAt(0) - 48]);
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

  String _formatIntAr(int n) {
    final sign = n < 0 ? '−' : '';
    return '$sign${_toArabicIndic('${n.abs()}')}';
  }

  int _rngHashInt(List<Object> parts) {
    var h = 2166136261;
    for (final part in parts) {
      final s = '$part';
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

  FoundationGeneratedItem _probBasics(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisProbBasics(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _statistics(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisStatistics(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _probCompound(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisProbCompound(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _probComplementsUnknown(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisProbUnknown(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _probWithoutReplacement(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisWithoutReplacement(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _countingPrinciple(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisCountingPrinciple(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _permComb(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisPermComb(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _hybrid(FoundationGenerationContext context, _Rng _) {
    final rng = _seededRng(context);
    final built = _axisHybrid(rng);
    return _buildFromBuilt(context, built, rng);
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

  _SeededRng _seededRng(FoundationGenerationContext context) {
    final seed = _rngHashInt([
      'foundation_probability_stats_count',
      context.axisId,
      context.stepIndex,
      context.seed,
      0,
    ]);
    return _SeededRng(seed);
  }

  FoundationGeneratedItem _buildFromBuilt(
    FoundationGenerationContext context,
    _BuiltSampleSpace built,
    _SeededRng rng,
  ) {
    final seed = _rngHashInt([
      'foundation_probability_stats_count',
      context.axisId,
      context.stepIndex,
      context.seed,
      0,
    ]);
    final mcq = _buildChoiceMcq(built.correctLabel, built.wrongs, rng);
    return FoundationGeneratedItem(
      itemId:
          'itm:foundation_probability_stats_count:${context.axisId}:${_rngHashInt([seed, built.templateId])}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: built.templateId,
      promptAr: built.promptAr,
      choicesAr: mcq.choices,
      correctIndex: mcq.correctIndex,
      explanationAr: built.explanationAr,
      difficulty: built.difficulty,
      distractorTags: mcq.tags,
      params: built.params,
    );
  }

  ({int n, int d}) _simplifyFraction(int n, int d) {
    final g = _gcd(n, d);
    var nn = n ~/ g;
    var dd = d ~/ g;
    if (dd < 0) {
      nn = -nn;
      dd = -dd;
    }
    return (n: nn, d: dd);
  }

  String _formatDecimalAr(num n, {int decimals = 2}) {
    final sign = n < 0 ? '−' : '';
    final absValue = n.abs();
    final rounded = ((absValue * _pow10(decimals)).round()) / _pow10(decimals);
    final raw = rounded == rounded.roundToDouble()
        ? '${rounded.round()}'
        : rounded
              .toStringAsFixed(decimals)
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceFirst(RegExp(r'\.$'), '');
    return '$sign${_toArabicIndic(raw)}';
  }

  int _pow10(int p) {
    var out = 1;
    for (var i = 0; i < p; i++) {
      out *= 10;
    }
    return out;
  }

  String _formatFractionAr(int n, int d) {
    final s = _simplifyFraction(n, d);
    if (s.d == 1) return _formatIntAr(s.n);
    return '${_formatIntAr(s.n)}⁄${_formatIntAr(s.d)}';
  }

  Object _jsonNum(num value) {
    return value == value.roundToDouble() ? value.toInt() : value;
  }

  int _nPrCount(int n, int r) {
    if (r < 0 || r > n) return 0;
    var out = 1;
    for (var i = 0; i < r; i++) {
      out *= (n - i);
    }
    return out;
  }

  int _nCrCount(int n, int r) {
    if (r < 0 || r > n) return 0;
    final rr = r < (n - r) ? r : (n - r);
    var numer = 1;
    var denom = 1;
    for (var i = 1; i <= rr; i++) {
      numer *= (n - rr + i);
      denom *= i;
    }
    return (numer / denom).round();
  }

  _BuiltSampleSpace _axisProbBasics(_SeededRng rng) {
    final space = _rngIntRange(rng, 8, 24);
    final favorable = _rngIntRange(rng, 1, space - 1);
    final c = _simplifyFraction(favorable, space);
    final complement = _simplifyFraction(space - favorable, space);
    return _BuiltSampleSpace(
      templateId: 'pb_event_over_space',
      promptAr:
          'تجربة عشوائية لها ${_formatIntAr(space)} ناتجًا متساوي الإمكان، والحدث المطلوب له ${_formatIntAr(favorable)} نواتج. ما احتمال الحدث؟',
      explanationAr:
          'الاحتمال يساوي نواتج الحدث ÷ نواتج الفضاء، إذن ${_formatFractionAr(favorable, space)}.',
      params: {
        'space': space,
        'favorable': favorable,
        'correct_n': c.n,
        'correct_d': c.d,
      },
      correctLabel: _formatFractionAr(c.n, c.d),
      wrongs: [
        _Choice(
          label: _formatFractionAr(space, favorable),
          tag: 'خ_خلط_الحدث_والفضاء',
        ),
        _Choice(
          label: _formatFractionAr(complement.n, complement.d),
          tag: 'خ_عد_فضاء_غير_صحيح',
        ),
        _Choice(
          label: _formatFractionAr(favorable * 2, space),
          tag: 'خ_نسي_تبسيط_الكسر',
        ),
      ],
      difficulty: 5,
    );
  }

  _BuiltSampleSpace _axisProbCompound(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      return _BuiltSampleSpace(
        templateId: 'pc_two_coins_one_head',
        promptAr: 'رُمِيت قطعة نقد عادلة مرتين. ما احتمال ظهور صورة واحدة فقط؟',
        explanationAr:
            'عدد النواتج الممكنة ٤، والنواتج الموافقة ٢، إذن الاحتمال ٢⁄٤ = ١⁄٢.',
        params: {'mode': mode, 'total': 4, 'favorable': 2},
        correctLabel: _formatFractionAr(1, 2),
        wrongs: [
          _Choice(label: _formatFractionAr(1, 4), tag: 'خ_عد_فضاء_غير_صحيح'),
          _Choice(label: _formatFractionAr(3, 4), tag: 'خ_خلط_الحدث_والفضاء'),
          _Choice(label: _formatFractionAr(2, 4), tag: 'خ_نسي_تبسيط_الكسر'),
        ],
        difficulty: 5,
      );
    }
    if (mode == 2) {
      return _BuiltSampleSpace(
        templateId: 'pc_two_dice_sum_nine',
        promptAr: 'رُمِي نردان عادلان مرة واحدة. ما احتمال أن يكون المجموع ٩؟',
        explanationAr: 'النواتج الموافقة ٤ من أصل ٣٦، إذن الاحتمال ٤⁄٣٦ = ١⁄٩.',
        params: {'mode': mode, 'total': 36, 'favorable': 4},
        correctLabel: _formatFractionAr(1, 9),
        wrongs: [
          _Choice(label: _formatFractionAr(4, 36), tag: 'خ_نسي_تبسيط_الكسر'),
          _Choice(label: _formatFractionAr(9, 36), tag: 'خ_عد_فضاء_غير_صحيح'),
          _Choice(label: _formatFractionAr(1, 6), tag: 'خ_خلط_الحدث_والفضاء'),
        ],
        difficulty: 6,
      );
    }
    return _BuiltSampleSpace(
      templateId: 'pc_coin_and_dice',
      promptAr:
          'رُمِيت قطعة نقد عادلة ونرد عادل. ما احتمال ظهور كتابة ورقم زوجي؟',
      explanationAr:
          'احتمال كتابة ١⁄٢ واحتمال زوجي ٣⁄٦ = ١⁄٢، والحدثان مستقلان، إذن الاحتمال ١⁄٤.',
      params: {
        'mode': mode,
        'p_coin_n': 1,
        'p_coin_d': 2,
        'p_even_n': 3,
        'p_even_d': 6,
      },
      correctLabel: _formatFractionAr(1, 4),
      wrongs: [
        _Choice(label: _formatFractionAr(1, 2), tag: 'خ_نسي_مبدأ_الضرب'),
        _Choice(label: _formatFractionAr(3, 12), tag: 'خ_نسي_تبسيط_الكسر'),
        _Choice(label: _formatFractionAr(2, 3), tag: 'خ_عد_فضاء_غير_صحيح'),
      ],
      difficulty: 6,
    );
  }

  _BuiltSampleSpace _axisProbUnknown(_SeededRng rng) {
    final denomOptions = [8, 10, 12, 16];
    final denom = denomOptions[_rngIntRange(rng, 0, denomOptions.length - 1)];
    final a = _rngIntRange(rng, 1, (denom / 3).floor());
    final b = _rngIntRange(rng, 1, (denom / 3).floor());
    final used = a + b;
    final rem = (denom - used) < 1 ? 1 : (denom - used);
    final correct = _simplifyFraction(rem, denom);
    final halfDenom = denom ~/ 2;
    return _BuiltSampleSpace(
      templateId: 'pu_sum_to_one',
      promptAr:
          'احتمال الحدث أ يساوي ${_formatFractionAr(a, denom)}، واحتمال الحدث ب يساوي ${_formatFractionAr(b, denom)}، والأحداث متنافية وتغطي الفضاء كاملًا. ما احتمال الحدث ج؟',
      explanationAr:
          'مجموع الاحتمالات يساوي ${_formatIntAr(1)}، إذن ج = ${_formatIntAr(1)} − ${_formatFractionAr(a + b, denom)} = ${_formatFractionAr(correct.n, correct.d)}.',
      params: {'denom': denom, 'a': a, 'b': b, 'rem': rem},
      correctLabel: _formatFractionAr(correct.n, correct.d),
      wrongs: [
        _Choice(
          label: _formatFractionAr(a + b, denom),
          tag: 'خ_مجموع_الاحتمالات_ليس_واحد',
        ),
        _Choice(
          label: _formatFractionAr(denom - a, denom),
          tag: 'خ_خلط_الحدث_والفضاء',
        ),
        _Choice(
          label: _formatFractionAr(rem, halfDenom < 1 ? 1 : halfDenom),
          tag: 'خ_عد_فضاء_غير_صحيح',
        ),
      ],
      difficulty: 6,
    );
  }

  _BuiltSampleSpace _axisWithoutReplacement(_SeededRng rng) {
    final total = _rngIntRange(rng, 8, 16);
    final namedUpper = (total - 1) < 7 ? (total - 1) : 7;
    final named = _rngIntRange(rng, 3, namedUpper);
    final n = _simplifyFraction(named * (named - 1), total * (total - 1));
    final withReplacement = _simplifyFraction(named * named, total * total);
    return _BuiltSampleSpace(
      templateId: 'pwr_two_named_students',
      promptAr:
          'في فصل فيه ${_formatIntAr(total)} طالبًا، منهم ${_formatIntAr(named)} اسمهم محمد. إذا اختير طالبان عشوائيًا دون إرجاع، فما احتمال أن يكونا محمدين؟',
      explanationAr:
          'الاحتمال = ${_formatFractionAr(named, total)} × ${_formatFractionAr(named - 1, total - 1)} = ${_formatFractionAr(n.n, n.d)}.',
      params: {
        'total': total,
        'named': named,
        'correct_n': n.n,
        'correct_d': n.d,
      },
      correctLabel: _formatFractionAr(n.n, n.d),
      wrongs: [
        _Choice(
          label: _formatFractionAr(withReplacement.n, withReplacement.d),
          tag: 'خ_تعامل_بدون_ارجاع_كانه_بارجاع',
        ),
        _Choice(
          label: _formatFractionAr(named - 1, total),
          tag: 'خ_خلط_الحدث_والفضاء',
        ),
        _Choice(
          label: _formatFractionAr(named, total - 1),
          tag: 'خ_عد_فضاء_غير_صحيح',
        ),
      ],
      difficulty: 7,
    );
  }

  _BuiltSampleSpace _axisCountingPrinciple(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      const digits = 10;
      const len = 4;
      final correct = _pow10(len);
      return _BuiltSampleSpace(
        templateId: 'cp_pin_repetition',
        promptAr:
            'رمز سري مكوّن من ٤ خانات رقمية، والتكرار مسموح. كم عدد الرموز الممكنة؟',
        explanationAr:
            'في كل خانة ${_formatIntAr(digits)} اختيارات، إذن العدد ${_formatIntAr(digits)} × ${_formatIntAr(digits)} × ${_formatIntAr(digits)} × ${_formatIntAr(digits)} = ${_formatIntAr(correct)}.',
        params: {
          'mode': mode,
          'digits': digits,
          'len': len,
          'correct': correct,
        },
        correctLabel: _formatIntAr(correct),
        wrongs: [
          _Choice(label: _formatIntAr(digits * len), tag: 'خ_نسي_مبدأ_الضرب'),
          _Choice(
            label: _formatIntAr(_nPrCount(digits, len)),
            tag: 'خ_خلط_تباديل_وتوافيق',
          ),
          _Choice(label: _formatIntAr(9999), tag: 'خ_عد_فضاء_غير_صحيح'),
        ],
        difficulty: 5,
      );
    }
    if (mode == 2) {
      final symbols = _rngIntRange(rng, 5, 8);
      const len = 3;
      final correct = _nPrCount(symbols, len);
      return _BuiltSampleSpace(
        templateId: 'cp_digits_no_repetition',
        promptAr:
            'كم عدد الأعداد المكوّنة من ٣ خانات عند الاختيار من ${_formatIntAr(symbols)} رموز مختلفة دون تكرار؟',
        explanationAr:
            'نطبق العد دون تكرار: ${_formatIntAr(symbols)} × ${_formatIntAr(symbols - 1)} × ${_formatIntAr(symbols - 2)} = ${_formatIntAr(correct)}.',
        params: {
          'mode': mode,
          'symbols': symbols,
          'len': len,
          'correct': correct,
        },
        correctLabel: _formatIntAr(correct),
        wrongs: [
          _Choice(
            label: _formatIntAr(_pow10(0) * symbols * symbols * symbols ~/ 1),
            tag: 'خ_عد_فضاء_غير_صحيح',
          ),
          _Choice(
            label: _formatIntAr(symbols + (symbols - 1) + (symbols - 2)),
            tag: 'خ_نسي_مبدأ_الضرب',
          ),
          _Choice(
            label: _formatIntAr(_nCrCount(symbols, len)),
            tag: 'خ_خلط_تباديل_وتوافيق',
          ),
        ],
        difficulty: 6,
      );
    }
    final inDoors = _rngIntRange(rng, 3, 6);
    final outDoors = _rngIntRange(rng, 2, 5);
    final correct = inDoors * outDoors;
    return _BuiltSampleSpace(
      templateId: 'cp_doors_constraints',
      promptAr:
          'للمدرسة ${_formatIntAr(inDoors)} مداخل و ${_formatIntAr(outDoors)} مخارج. إذا كان الطالب يختار مدخلًا واحدًا ومخرجًا واحدًا، فكم عدد الطرق؟',
      explanationAr:
          'نضرب عدد اختيارات الدخول في عدد اختيارات الخروج: ${_formatIntAr(correct)}.',
      params: {
        'mode': mode,
        'inDoors': inDoors,
        'outDoors': outDoors,
        'correct': correct,
      },
      correctLabel: _formatIntAr(correct),
      wrongs: [
        _Choice(
          label: _formatIntAr(inDoors + outDoors),
          tag: 'خ_نسي_مبدأ_الضرب',
        ),
        _Choice(
          label: _formatIntAr(inDoors > outDoors ? inDoors : outDoors),
          tag: 'خ_عد_فضاء_غير_صحيح',
        ),
        _Choice(
          label: _formatIntAr((inDoors - outDoors).abs()),
          tag: 'خ_خلط_الحدث_والفضاء',
        ),
      ],
      difficulty: 4,
    );
  }

  _BuiltSampleSpace _axisStatistics(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 4);
    if (mode == 1) {
      final values = [
        _rngIntRange(rng, 4, 10),
        _rngIntRange(rng, 8, 15),
        _rngIntRange(rng, 10, 18),
        _rngIntRange(rng, 12, 22),
      ];
      final sum = values.reduce((a, b) => a + b);
      final mean = sum / values.length;
      return _BuiltSampleSpace(
        templateId: 'st_mean',
        promptAr:
            'البيانات هي: ${values.map(_formatIntAr).join('، ')}. ما الوسط الحسابي؟',
        explanationAr:
            'نجمع القيم ثم نقسم على عددها: ${_formatIntAr(sum)} ÷ ${_formatIntAr(values.length)} = ${_formatDecimalAr(mean)}.',
        params: {
          'mode': mode,
          'a': values[0],
          'b': values[1],
          'c': values[2],
          'd': values[3],
          'mean': _jsonNum(mean),
        },
        correctLabel: _formatDecimalAr(mean),
        wrongs: [
          _Choice(label: _formatIntAr(sum), tag: 'خ_خلط_الحدث_والفضاء'),
          _Choice(
            label: _formatDecimalAr(sum / (values.length - 1)),
            tag: 'خ_عد_فضاء_غير_صحيح',
          ),
          _Choice(
            label: _formatDecimalAr((values[0] + values[3]) / 2),
            tag: 'خ_الوسيط_بدون_ترتيب',
          ),
        ],
        difficulty: 5,
      );
    }
    if (mode == 2) {
      final values = [
        _rngIntRange(rng, 1, 8),
        _rngIntRange(rng, 9, 15),
        _rngIntRange(rng, 16, 22),
        _rngIntRange(rng, 23, 30),
      ];
      final median = (values[1] + values[2]) / 2;
      return _BuiltSampleSpace(
        templateId: 'st_median_even',
        promptAr:
            'بعد ترتيب البيانات التالية تصاعديًا: ${values.map(_formatIntAr).join('، ')}. ما الوسيط؟',
        explanationAr:
            'عدد القيم زوجي، إذن الوسيط هو متوسط القيمتين الوسطيتين: ${_formatIntAr(values[1] + values[2])} ÷ ${_formatIntAr(2)} = ${_formatDecimalAr(median)}.',
        params: {
          'mode': mode,
          'v1': values[0],
          'v2': values[1],
          'v3': values[2],
          'v4': values[3],
          'median': _jsonNum(median),
        },
        correctLabel: _formatDecimalAr(median),
        wrongs: [
          _Choice(
            label: _formatIntAr(values[1]),
            tag: 'خ_الوسيط_زوجي_نسي_التوسط',
          ),
          _Choice(
            label: _formatIntAr(values[2]),
            tag: 'خ_الوسيط_زوجي_نسي_التوسط',
          ),
          _Choice(
            label: _formatDecimalAr((values[0] + values[3]) / 2),
            tag: 'خ_الوسيط_بدون_ترتيب',
          ),
        ],
        difficulty: 6,
      );
    }
    if (mode == 3) {
      final common = _rngIntRange(rng, 3, 9);
      final values = [common, common, common, common + 2, common + 4];
      return _BuiltSampleSpace(
        templateId: 'st_mode',
        promptAr:
            'البيانات: ${values.map(_formatIntAr).join('، ')}. ما المنوال؟',
        explanationAr:
            'المنوال هو القيمة الأكثر تكرارًا، وهي ${_formatIntAr(common)}.',
        params: {'mode': mode, 'common': common},
        correctLabel: _formatIntAr(common),
        wrongs: [
          _Choice(
            label: _formatIntAr(common + 2),
            tag: 'خ_المنوال_اختار_غير_الاكثر',
          ),
          _Choice(
            label: _formatIntAr(common + 4),
            tag: 'خ_المنوال_اختار_غير_الاكثر',
          ),
          _Choice(
            label: _formatDecimalAr((common + (common + 4)) / 2),
            tag: 'خ_الوسيط_بدون_ترتيب',
          ),
        ],
        difficulty: 4,
      );
    }
    final min = _rngIntRange(rng, 2, 10);
    final max = min + _rngIntRange(rng, 6, 16);
    final range = max - min;
    return _BuiltSampleSpace(
      templateId: 'st_range',
      promptAr:
          'إذا كانت أصغر قيمة ${_formatIntAr(min)} وأكبر قيمة ${_formatIntAr(max)}، فما المدى؟',
      explanationAr:
          'المدى = الأكبر − الأصغر = ${_formatIntAr(max)} − ${_formatIntAr(min)} = ${_formatIntAr(range)}.',
      params: {'mode': mode, 'min': min, 'max': max, 'range': range},
      correctLabel: _formatIntAr(range),
      wrongs: [
        _Choice(label: _formatIntAr(max + min), tag: 'خ_المدى_جمع_بدل_طرح'),
        _Choice(label: _formatIntAr(max), tag: 'خ_خلط_الحدث_والفضاء'),
        _Choice(label: _formatIntAr(min), tag: 'خ_عد_فضاء_غير_صحيح'),
      ],
      difficulty: 4,
    );
  }

  _BuiltSampleSpace _axisPermComb(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 2);
    final n = _rngIntRange(rng, 6, 10);
    final r = _rngIntRange(rng, 2, 4);
    if (mode == 1) {
      final correct = _nCrCount(n, r);
      return _BuiltSampleSpace(
        templateId: 'pc_combination_random_pick',
        promptAr:
            'من بين ${_formatIntAr(n)} طلاب نريد اختيار ${_formatIntAr(r)} طلاب عشوائيًا دون ترتيب. كم عدد الطرق؟',
        explanationAr:
            'لأن الترتيب غير مهم نستخدم التوافيق، فيكون العدد ${_formatIntAr(correct)}.',
        params: {'mode': mode, 'n': n, 'r': r, 'correct': correct},
        correctLabel: _formatIntAr(correct),
        wrongs: [
          _Choice(
            label: _formatIntAr(_nPrCount(n, r)),
            tag: 'خ_خلط_تباديل_وتوافيق',
          ),
          _Choice(label: _formatIntAr(n * r), tag: 'خ_نسي_مبدأ_الضرب'),
          _Choice(label: _formatIntAr(n + r), tag: 'خ_عد_فضاء_غير_صحيح'),
        ],
        difficulty: 7,
      );
    }
    final correct = _nPrCount(n, r);
    return _BuiltSampleSpace(
      templateId: 'pc_permutation_ordered_positions',
      promptAr:
          'من بين ${_formatIntAr(n)} متسابقين نريد ترتيب ${_formatIntAr(r)} مراكز أولى، ثانية، ثالثة حسب العدد المطلوب. كم عدد الترتيبات؟',
      explanationAr:
          'لأن الترتيب مهم نستخدم التباديل، فيكون العدد ${_formatIntAr(correct)}.',
      params: {'mode': mode, 'n': n, 'r': r, 'correct': correct},
      correctLabel: _formatIntAr(correct),
      wrongs: [
        _Choice(
          label: _formatIntAr(_nCrCount(n, r)),
          tag: 'خ_اعتبر_الترتيب_غير_مهم_وهو_مهم',
        ),
        _Choice(label: _formatIntAr(n * r), tag: 'خ_نسي_مبدأ_الضرب'),
        _Choice(label: _formatIntAr(n + r), tag: 'خ_عد_فضاء_غير_صحيح'),
      ],
      difficulty: 7,
    );
  }

  _BuiltSampleSpace _axisHybrid(_SeededRng rng) {
    final mode = _rngIntRange(rng, 1, 2);
    if (mode == 1) {
      final red = _rngIntRange(rng, 3, 6);
      final blue = _rngIntRange(rng, 2, 5);
      final total = red + blue;
      final correct = _simplifyFraction(red, total * 2);
      return _BuiltSampleSpace(
        templateId: 'hyb_bag_and_coin',
        promptAr:
            'كيس فيه ${_formatIntAr(red)} كرات حمراء و ${_formatIntAr(blue)} كرات زرقاء. سُحبت كرة واحدة ثم رُمِيت قطعة نقد عادلة. ما احتمال الحصول على كرة حمراء وصورة؟',
        explanationAr:
            'احتمال الحمراء ${_formatFractionAr(red, total)} واحتمال الصورة ${_formatFractionAr(1, 2)}، إذن الاحتمال المركب ${_formatFractionAr(correct.n, correct.d)}.',
        params: {
          'mode': mode,
          'red': red,
          'blue': blue,
          'total': total,
          'correct_n': correct.n,
          'correct_d': correct.d,
        },
        correctLabel: _formatFractionAr(correct.n, correct.d),
        wrongs: [
          _Choice(
            label: _formatFractionAr(red + 1, total),
            tag: 'خ_خلط_الحدث_والفضاء',
          ),
          _Choice(
            label: _formatFractionAr(red, total),
            tag: 'خ_نسي_مبدأ_الضرب',
          ),
          _Choice(
            label: _formatFractionAr(blue, total * 2),
            tag: 'خ_عد_فضاء_غير_صحيح',
          ),
        ],
        difficulty: 8,
      );
    }
    final n = _rngIntRange(rng, 6, 9);
    const r = 2;
    final ways = _nCrCount(n, r);
    final pair = _simplifyFraction(1, ways);
    return _BuiltSampleSpace(
      templateId: 'hyb_comb_then_probability',
      promptAr:
          'نختار طالبين عشوائيًا من ${_formatIntAr(n)} طلاب. ما احتمال اختيار زوج محدد بعينه؟',
      explanationAr:
          'عدد الأزواج الممكنة ${_formatIntAr(ways)} زوجًا، والزوج المطلوب حالة واحدة، إذن الاحتمال ${_formatFractionAr(pair.n, pair.d)}.',
      params: {
        'mode': mode,
        'n': n,
        'r': r,
        'ways': ways,
        'correct_n': pair.n,
        'correct_d': pair.d,
      },
      correctLabel: _formatFractionAr(pair.n, pair.d),
      wrongs: [
        _Choice(label: _formatFractionAr(2, n), tag: 'خ_خلط_تباديل_وتوافيق'),
        _Choice(label: _formatFractionAr(1, n), tag: 'خ_عد_فضاء_غير_صحيح'),
        _Choice(
          label: _formatFractionAr(ways - 1, ways),
          tag: 'خ_خلط_الحدث_والفضاء',
        ),
      ],
      difficulty: 8,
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
    final raw = kProbabilityStatsCountReplayJsonByKey[key];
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

class _BuiltSampleSpace {
  const _BuiltSampleSpace({
    required this.templateId,
    required this.promptAr,
    required this.explanationAr,
    required this.params,
    required this.correctLabel,
    required this.wrongs,
    required this.difficulty,
  });

  final String templateId;
  final String promptAr;
  final String explanationAr;
  final Map<String, Object?> params;
  final String correctLabel;
  final List<_Choice> wrongs;
  final int difficulty;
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

  double nextDouble() {
    return nextUint32() / 4294967296;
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

class _Rng {
  _Rng(int seed) : _state = seed == 0 ? 1 : seed;

  int _state;

  int nextInt() {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state;
  }

  int intInRange(int min, int max) {
    return min + (nextInt() % (max - min + 1));
  }
}
