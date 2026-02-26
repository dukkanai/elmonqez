import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_counting_time_applied_replay.dart';

class MaaserCountingTimeAppliedEngineAdapter
    implements FoundationEngineAdapter {
  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final rng = _Rng(1);
    return switch (context.axisId) {
      'axis:interval_count' => _generateIntervalCount(context, rng),
      'axis:parity_count' => _generateParityCount(context, rng),
      'axis:queue_rank' => _generateQueueRank(context, rng),
      'axis:pairings' => _generatePairings(context, rng),
      'axis:cuts_clips' => _generateCutsClips(context, rng),
      'axis:markers_spacing' => _generateMarkersSpacing(context, rng),
      'axis:shapes_count_text' => _generateShapesCountText(context, rng),
      'axis:work_rate' => _generateWorkRate(context, rng),
      'axis:clock_angles' => _generateClockAngles(context, rng),
      'axis:time_timeline' => _generateTimeTimeline(context, rng),
      'axis:finance_mix' => _generateFinanceMix(context, rng),
      _ => _generateIntervalCount(context, rng),
    };
  }

  FoundationGeneratedItem _generateIntervalCount(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final between = _rngIntRange(rng, 0, 1) == 0;
    final decimal =
        template.contains('t4') ||
        template.contains('t5') ||
        template.contains('t6');
    final a = decimal
        ? _rngIntRange(rng, 2, 20) + 0.5
        : _rngIntRange(rng, 2, 30).toDouble();
    final b = decimal
        ? _rngIntRange(rng, 40, 90) + 0.5
        : _rngIntRange(rng, 40, 120).toDouble();
    var lo = a < b ? a : b;
    var hi = a < b ? b : a;
    if (decimal) {
      final inside = _ceilFloorInside(lo, hi);
      lo = inside.$1.toDouble();
      hi = inside.$2.toDouble();
    }
    final correct = between
        ? (hi - lo - 1).clamp(0, 1 << 30)
        : (hi - lo + 1).clamp(0, 1 << 30);
    final mcq = _buildMcq(correct, [
      _Wrong(
        value: hi - lo - (between ? -1 : 1),
        tag: between ? 'INT_FORGET_MINUS1' : 'INT_FORGET_PLUS1',
      ),
      _Wrong(
        value: hi - lo + (between ? 1 : -1),
        tag: between ? 'INT_FORGET_MINUS1' : 'INT_FORGET_PLUS1',
      ),
      _Wrong(
        value: (((hi.floor()) - (lo.ceil())) + (between ? 1 : -1)).clamp(
          0,
          1 << 30,
        ),
        tag: 'INT_CEIL_FLOOR_SWAP',
      ),
    ], rng);
    final prompt = between
        ? 'كم عدد الأعداد الصحيحة بين ${_numText(a)} و${_numText(b)}؟'
        : 'كم عدد الأعداد الصحيحة من ${_numText(a)} إلى ${_numText(b)}؟';
    return _withBase(
      context: context,
      templateId: 'interval:$template',
      promptAr: prompt,
      mcq: mcq,
      explanationAr:
          'حدد نوع العد (بين/من..إلى)، ثم طبّق الفرق مع ±١. مع الكسور قرّب للداخل أولًا.',
      params: {
        'a': _jsonNumber(a),
        'b': _jsonNumber(b),
        'between': between ? 'between' : 'fromto',
      },
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _generateParityCount(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final isEven = _rngIntRange(rng, 0, 1) == 0;
    final between = _rngIntRange(rng, 0, 1) == 0;
    final start = _rngIntRange(rng, 5, 60);
    final end = _rngIntRange(rng, start + 10, start + 120);
    var first = between ? start + 1 : start;
    var last = between ? end - 1 : end;
    while (first % 2 != (isEven ? 0 : 1)) {
      first += 1;
    }
    while (last % 2 != (isEven ? 0 : 1)) {
      last -= 1;
    }
    final correct = last < first ? 0 : ((last - first) / 2).floor() + 1;
    final mcq = _buildMcq(correct, [
      _Wrong(
        value: (((last - first) / 2).floor()).clamp(0, 1 << 30),
        tag: 'PAR_FORGET_PLUS1',
      ),
      _Wrong(
        value: ((((end - start) / 2).floor()) + 1).clamp(0, 1 << 30),
        tag: 'PAR_ENDPOINT_WRONG',
      ),
      _Wrong(
        value: ((((last - first) / 2).floor()) + 2).clamp(0, 1 << 30),
        tag: 'PAR_DIV2_ARITH',
      ),
    ], rng);
    final kind = isEven ? 'الزوجية' : 'الفردية';
    final text = between
        ? 'كم عدد الأعداد $kind الصحيحة بين $start و$end؟'
        : 'كم عدد الأعداد $kind الصحيحة من $start إلى $end؟';
    return _withBase(
      context: context,
      templateId: 'parity:$template',
      promptAr: text,
      mcq: mcq,
      explanationAr:
          'حدد أول وآخر عدد مناسب لنفس النوع ثم طبق (الآخر-الأول)/2 + 1.',
      params: {
        'start': start,
        'end': end,
        'isEven': isEven ? 1 : 0,
        'between': between ? 1 : 0,
      },
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _generateQueueRank(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final front = _rngIntRange(rng, 5, 30);
      final back = _rngIntRange(rng, 6, 35);
      final total = front + back - 1;
      final mcq = _buildMcq(total, [
        _Wrong(value: front + back, tag: 'QUEUE_OFF_BY_ONE'),
        _Wrong(value: front + back - 2, tag: 'QUEUE_OFF_BY_ONE'),
        _Wrong(value: (front - back).abs(), tag: 'QUEUE_SWAP_FRONT_BACK'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'queue:$template',
        promptAr:
            'شخص ترتيبه $front من الأمام و$back من الخلف. كم عدد الأشخاص؟',
        mcq: mcq,
        explanationAr: 'استخدم علاقة الكل = (الأمام-1)+(الخلف-1)+1.',
        params: {'front': front, 'back': back, 'mode': mode},
        difficulty: 6,
      );
    }
    if (mode == 2) {
      final total = _rngIntRange(rng, 20, 80);
      final front = _rngIntRange(rng, 2, total - 1);
      final back = total - front + 1;
      final mcq = _buildMcq(back, [
        _Wrong(value: total - front, tag: 'QUEUE_TOTAL_TO_BACK_WRONG'),
        _Wrong(value: front, tag: 'QUEUE_SWAP_FRONT_BACK'),
        _Wrong(value: back + 1, tag: 'QUEUE_OFF_BY_ONE'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'queue:$template',
        promptAr:
            'في طابور عدده $total، شخص ترتيبه $front من الأمام. ما ترتيبه من الخلف؟',
        mcq: mcq,
        explanationAr: 'من الخلف = الكل - من الأمام + 1.',
        params: {'total': total, 'front': front, 'mode': mode},
        difficulty: 5,
      );
    }
    final pos = _rngIntRange(rng, 3, 25);
    final total = pos * 2 - 1;
    final mcq = _buildMcq(total, [
      _Wrong(value: pos * 2, tag: 'QUEUE_PARITY_INSIGHT_MISSED'),
      _Wrong(value: pos * 2 - 2, tag: 'QUEUE_PARITY_INSIGHT_MISSED'),
      _Wrong(value: pos, tag: 'QUEUE_COMPOSITE_RELATION'),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'queue:$template',
      promptAr:
          'إذا كان ترتيب شخص من الأمام يساوي ترتيبه من الخلف وهو $pos، فما العدد الكلي في الطابور؟',
      mcq: mcq,
      explanationAr: 'إذا تساوى الأمام والخلف فالعدد الكلي فردي: 2×الترتيب-1.',
      params: {'pos': pos, 'mode': mode},
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _generatePairings(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final n = _rngIntRange(rng, 6, 22);
    final directed = _rngIntRange(rng, 0, 1) == 1;
    final k = (template.contains('t5') || template.contains('t6'))
        ? _rngIntRange(rng, 2, 4)
        : 1;
    final base = directed ? n * (n - 1) : (n * (n - 1)) / 2;
    final correct = base * k;
    final mcq = _buildMcq(correct, [
      _Wrong(
        value: directed ? base / 2 : base * 2,
        tag: 'PAIR_DIRECTED_UNDIRECTED',
      ),
      _Wrong(value: base, tag: 'PAIR_MULTIPLIER_MISSED'),
      _Wrong(value: n * (n + 1) / 2, tag: 'PAIR_HALF_MISSED'),
    ], rng);
    final prompt = directed
        ? 'في مجموعة من $n أشخاص، كل شخص يرسل هدية لكل شخص آخر ${k > 1 ? '$k مرات' : 'مرة واحدة'}. كم عدد الإرساليات؟'
        : 'في دوري من $n فرق، كل فريق يلعب مع الآخرين ${k > 1 ? '$k مرات' : 'مرة واحدة'}. كم عدد المباريات؟';
    return _withBase(
      context: context,
      templateId: 'pair:$template',
      promptAr: prompt,
      mcq: mcq,
      explanationAr:
          'حدد هل العلاقة موجهة أم لا، ثم اضرب في عدد التكرار إن وجد.',
      params: {'n': n, 'directed': directed ? 1 : 0, 'k': k},
      difficulty: 7,
    );
  }

  String _chooseTemplate(
    FoundationGenerationContext context,
    List<String> baseTemplates,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId, 'tpl']),
    );
    return baseTemplates[_rngIntRange(rng, 0, baseTemplates.length - 1)];
  }

  (int, int) _ceilFloorInside(num a, num b) {
    final loRaw = a < b ? a : b;
    final hiRaw = a < b ? b : a;
    return (loRaw.ceil(), hiRaw.floor());
  }

  String _numText(num n) => _formatChoiceNumber(n);

  Object _jsonNumber(num value) {
    return value == value.roundToDouble() ? value.toInt() : value;
  }

  _Mcq _buildMcq(num correct, List<_Wrong> wrongs, _SeededRng rng) {
    final correctLabel = _sanitizeChoiceLabel(correct);
    if (correctLabel == null || correctLabel.isEmpty) {
      throw StateError('Generated MCQ has invalid correct choice label');
    }
    final dedup = <String, _Option>{};
    dedup[correctLabel] = _Option(value: correctLabel, tag: 'OK');

    for (final wrong in wrongs) {
      final sanitized = _sanitizeChoiceLabel(wrong.value);
      if (sanitized == null || sanitized.isEmpty || sanitized == correctLabel) {
        continue;
      }
      if (!dedup.containsKey(sanitized)) {
        dedup[sanitized] = _Option(
          value: sanitized,
          tag: wrong.tag == 'OK' ? 'GENERIC_TRAP' : wrong.tag,
        );
      }
    }

    final numericCorrect = num.tryParse(correctLabel);
    if (numericCorrect != null) {
      final fallbackValues = <num>[
        numericCorrect + 1,
        numericCorrect - 1,
        numericCorrect + 2,
        numericCorrect - 2,
        numericCorrect * 2,
        numericCorrect == 0 ? 1 : numericCorrect / 2,
      ];
      for (final value in fallbackValues) {
        final sanitized = _sanitizeChoiceLabel(value);
        if (sanitized == null ||
            sanitized.isEmpty ||
            sanitized == correctLabel ||
            dedup.containsKey(sanitized)) {
          continue;
        }
        dedup[sanitized] = _Option(
          value: sanitized,
          tag: 'FALLBACK_NUMERIC_NEARBY',
        );
        if (dedup.length >= 4) break;
      }
    }

    final withTags = dedup.values.toList(growable: true);
    while (withTags.length < 4) {
      withTags.add(
        _Option(
          value: '$correctLabel#${withTags.length + 1}',
          tag: 'FILLER_DUPLICATE',
        ),
      );
    }
    final shuffled = _shuffleOptions(withTags.take(4).toList(), rng);
    var correctIndex = shuffled.indexWhere((x) => x.value == correctLabel);
    if (correctIndex < 0) {
      shuffled[0] = _Option(value: correctLabel, tag: 'OK');
      correctIndex = 0;
    }
    final normalizedTags = <String>[];
    for (var i = 0; i < shuffled.length; i++) {
      final option = shuffled[i];
      normalizedTags.add(
        i == correctIndex
            ? 'OK'
            : (option.tag == 'OK' ? 'GENERIC_TRAP' : option.tag),
      );
    }
    return _Mcq(
      choices: shuffled.map((e) => e.value).toList(growable: false),
      correctIndex: correctIndex.clamp(0, 3),
      tags: normalizedTags.take(4).toList(growable: false),
    );
  }

  FoundationGeneratedItem _withBase({
    required FoundationGenerationContext context,
    required String templateId,
    required String promptAr,
    required _Mcq mcq,
    required String explanationAr,
    required Map<String, Object?> params,
    required int difficulty,
  }) {
    return FoundationGeneratedItem(
      itemId: 'itm:${context.axisId}:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: templateId,
      promptAr: promptAr,
      choicesAr: mcq.choices,
      correctIndex: mcq.correctIndex,
      explanationAr: explanationAr,
      difficulty: difficulty,
      distractorTags: mcq.tags,
      params: params,
    );
  }

  String _formatChoiceNumber(num value) {
    if (value.isNaN || !value.isFinite) return '';
    var rounded = (value * 1000000).round() / 1000000;
    if (rounded == -0.0) rounded = 0.0;
    if (rounded == rounded.roundToDouble()) return rounded.round().toString();
    return rounded.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String? _sanitizeChoiceLabel(Object value) {
    if (value is num) {
      final formatted = _formatChoiceNumber(value);
      return formatted.isNotEmpty ? formatted : null;
    }
    final trimmed = '$value'.trim();
    if (trimmed.isEmpty) return null;
    if (RegExp(
      r'^[+-]?(Infinity|NaN)$',
      caseSensitive: false,
    ).hasMatch(trimmed)) {
      return null;
    }
    if (RegExp(r'^[+-]?\d+(\.\d+)?$').hasMatch(trimmed)) {
      final parsed = num.tryParse(trimmed);
      if (parsed == null || parsed.isNaN || !parsed.isFinite) return null;
      return _formatChoiceNumber(parsed);
    }
    return trimmed;
  }

  List<_Option> _shuffleOptions(List<_Option> arr, _SeededRng rng) {
    final copy = List<_Option>.from(arr);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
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
    final span = max - min + 1;
    final scaled = (rng.nextUint32() * span) ~/ 4294967296;
    return min + scaled;
  }

  FoundationGeneratedItem _generateCutsClips(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final pieces = _rngIntRange(rng, 6, 30);
      final secPerCut = _rngIntRange(rng, 3, 12);
      final cuts = pieces - 1;
      final correct = cuts * secPerCut;
      final mcq = _buildMcq(correct, [
        _Wrong(value: pieces * secPerCut, tag: 'CUT_USE_PIECES_AS_CUTS'),
        _Wrong(value: (pieces - 2) * secPerCut, tag: 'CUT_OFF_BY_ONE'),
        _Wrong(value: cuts + secPerCut, tag: 'CUT_RATE_PROPORTION'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'cut:$template',
        promptAr:
            'قطعة حبل قُسمت إلى $pieces قطع، وزمن القصّة $secPerCut ثوانٍ. كم الزمن الكلي؟',
        mcq: mcq,
        explanationAr: 'القصات دائمًا أقل بواحد من عدد القطع.',
        params: {'pieces': pieces, 'secPerCut': secPerCut, 'mode': mode},
        difficulty: 5,
      );
    }
    if (mode == 2) {
      final n = _rngIntRange(rng, 4, 25);
      final correct = 2 + (n - 1);
      final mcq = _buildMcq(correct, [
        _Wrong(value: n - 1, tag: 'CLIP_BASE_WRONG'),
        _Wrong(value: n + 1, tag: 'CLIP_BASE_WRONG'),
        _Wrong(value: n + 2, tag: 'CUT_OFF_BY_ONE'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'cut:$template',
        promptAr: 'كم مشبكًا نحتاج لوصل $n ألواح مستقيمة على خط واحد؟',
        mcq: mcq,
        explanationAr: 'المشابك = 2 للأساس + (ن-1) بين الألواح.',
        params: {'n': n, 'mode': mode},
        difficulty: 5,
      );
    }
    final piecesA = _rngIntRange(rng, 8, 16);
    final piecesB = piecesA + _rngIntRange(rng, 4, 12);
    final timeA = _rngIntRange(rng, 18, 60);
    final cutsA = piecesA - 1;
    final rate = timeA / cutsA;
    final correct = ((piecesB - 1) * rate).round();
    final mcq = _buildMcq(correct, [
      _Wrong(value: (piecesB * rate).round(), tag: 'CUT_USE_PIECES_AS_CUTS'),
      _Wrong(value: ((piecesB - 2) * rate).round(), tag: 'CUT_RATE_PROPORTION'),
      _Wrong(value: piecesB - 1 + timeA, tag: 'CUT_RATE_PROPORTION'),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'cut:$template',
      promptAr:
          'إذا كان تقسيم الحبل إلى $piecesA قطع يستغرق $timeA ثانية، فكم يستغرق تقسيمه إلى $piecesB قطع؟',
      mcq: mcq,
      explanationAr:
          'احسب زمن القصّة الواحدة أولًا، ثم اضرب في عدد القصات الجديد.',
      params: {
        'piecesA': piecesA,
        'piecesB': piecesB,
        'timeA': timeA,
        'mode': mode,
      },
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _generateMarkersSpacing(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final posts = _rngIntRange(rng, 8, 30);
      final gap = _rngIntRange(rng, 5, 20);
      final correct = (posts - 1) * gap;
      final mcq = _buildMcq(correct, [
        _Wrong(value: posts * gap, tag: 'MARK_POSTS_VS_GAPS'),
        _Wrong(value: (posts - 2) * gap, tag: 'MARK_PLUS1_WRONG'),
        _Wrong(value: posts + gap, tag: 'MARK_PLUS1_WRONG'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'mark:$template',
        promptAr:
            'كم المسافة الكلية بين $posts أعمدة متتالية إذا كانت المسافة بين كل عمودين $gap م؟',
        mcq: mcq,
        explanationAr: 'عدد المسافات = عدد الأعمدة - 1.',
        params: {'posts': posts, 'gap': gap, 'mode': mode},
        difficulty: 6,
      );
    }
    if (mode == 2) {
      final length = _rngIntRange(rng, 120, 1000);
      final step = _rngIntRange(rng, 15, 60);
      final correct = (length / step).floor() + 1;
      final mcq = _buildMcq(correct, [
        _Wrong(value: (length / step).floor(), tag: 'MARK_PLUS1_WRONG'),
        _Wrong(value: (length / step).ceil(), tag: 'MARK_FLOOR_REQUIRED'),
        _Wrong(
          value: ((length - step) / step).floor() + 1,
          tag: 'MARK_OFFSET_FIRST_SIGN',
        ),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'mark:$template',
        promptAr:
            'كم عدد العلامات إذا بدأنا بعلامة عند البداية ثم علامة كل $step م حتى نهاية مسار طوله $length م؟',
        mcq: mcq,
        explanationAr: 'عند وجود علامة البداية نضيف +1 بعد القسمة الصحيحة.',
        params: {'length': length, 'step': step, 'mode': mode},
        difficulty: 7,
      );
    }
    final total = _rngIntRange(rng, 200, 1800);
    final first = _rngIntRange(rng, 10, 90);
    final every = _rngIntRange(rng, 20, 70);
    final correct = first > total ? 0 : ((total - first) / every).floor() + 1;
    final mcq = _buildMcq(correct, [
      _Wrong(
        value: ((total / every).floor() + 1).clamp(0, 1 << 30),
        tag: 'MARK_OFFSET_FIRST_SIGN',
      ),
      _Wrong(
        value: (((total - first) / every).ceil() + 1).clamp(0, 1 << 30),
        tag: 'MARK_FLOOR_REQUIRED',
      ),
      _Wrong(
        value: (((total - first) / every).floor()).clamp(0, 1 << 30),
        tag: 'MARK_PLUS1_WRONG',
      ),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'mark:$template',
      promptAr:
          'أول لوحة إرشادية بعد $first م، ثم كل $every م حتى طول $total م. كم لوحة ستوضع؟',
      mcq: mcq,
      explanationAr:
          'اطرح الإزاحة الأولى ثم استخدم floor وأضف +1 لاحتساب أول لوحة.',
      params: {'total': total, 'first': first, 'every': every, 'mode': mode},
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _generateShapesCountText(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final n = _rngIntRange(rng, 2, 9);
      final correct = (n * (n + 1) * (2 * n + 1)) / 6;
      final mcq = _buildMcq(correct, [
        _Wrong(value: n * n, tag: 'SQ_ONLY_SMALL'),
        _Wrong(value: (n * (n + 1)) / 2, tag: 'SQ_SUM_SQUARES_WRONG'),
        _Wrong(value: correct + n, tag: 'SQ_SUM_SQUARES_WRONG'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'shape:$template',
        promptAr: 'شبكة مربعات $n×$n. كم عدد كل المربعات الممكنة نصيًا؟',
        mcq: mcq,
        explanationAr: 'عدد مربعات الشبكة = ١² + ٢² + ... + ن².',
        params: {'n': n, 'mode': mode},
        difficulty: 7,
      );
    }
    if (mode == 2) {
      final m = _rngIntRange(rng, 2, 8);
      final n = _rngIntRange(rng, 2, 10);
      final correct = ((m * (m + 1)) / 2) * ((n * (n + 1)) / 2);
      final mcq = _buildMcq(correct, [
        _Wrong(value: m * n, tag: 'RECT_FORMULA_WRONG'),
        _Wrong(
          value: ((m * (m + 1)) / 2) + ((n * (n + 1)) / 2),
          tag: 'RECT_FORMULA_WRONG',
        ),
        _Wrong(value: correct + m + n, tag: 'RECT_FORMULA_WRONG'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'shape:$template',
        promptAr: 'مستطيل شبكي بعدد $m صفوف و$n أعمدة. كم عدد المستطيلات؟',
        mcq: mcq,
        explanationAr: 'طبّق صيغة المستطيلات بضرب جزأي م و ن.',
        params: {'m': m, 'n': n, 'mode': mode},
        difficulty: 8,
      );
    }
    final n = _rngIntRange(rng, 3, 30);
    final correct = (n * (n - 1)) / 2;
    final mcq = _buildMcq(correct, [
      _Wrong(value: (n * (n + 1)) / 2, tag: 'TRI_N_WRONG'),
      _Wrong(value: n * (n - 1), tag: 'SQ_SUM_SQUARES_WRONG'),
      _Wrong(value: correct - 1, tag: 'TRI_N_WRONG'),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'shape:$template',
      promptAr: 'من رأس واحد في شكل منتظم بعدد $n رؤوس، كم مثلثًا يمكن تكوينه؟',
      mcq: mcq,
      explanationAr: 'استخدم الصيغة: ن(ن-١)÷٢.',
      params: {'n': n, 'mode': mode},
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _generateWorkRate(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final mode = _rngIntRange(rng, 1, 3);
    if (mode == 1) {
      final a = _rngIntRange(rng, 2, 8);
      var b = _rngIntRange(rng, 3, 10);
      if (a == b) b += 1;
      final rate = (1 / a) + (1 / b);
      final correctH = 1 / rate;
      final correctMin = (correctH * 60).round();
      final drainDenominator = (1 / a) - (1 / b);
      final drainDistractor = drainDenominator == 0
          ? null
          : ((1 / drainDenominator) * 60).round();
      final mcq = _buildMcq(correctMin, [
        _Wrong(value: (a + b) * 60, tag: 'WR_ADD_INSTEAD_OF_RECIP'),
        _Wrong(value: (a * b * 60).round(), tag: 'WR_INVERT_FINAL'),
        if (drainDistractor != null)
          _Wrong(value: drainDistractor, tag: 'WR_SIGN_DRAIN'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'work:$template',
        promptAr:
            'عامل ينجز العمل في $a ساعات وآخر في $b ساعات. كم دقيقة يحتاجان معًا؟',
        mcq: mcq,
        explanationAr: 'اجمع معدلي الإنجاز ثم خذ مقلوب الناتج وحوّل للدقائق.',
        params: {'a': a, 'b': b, 'mode': mode},
        difficulty: 8,
      );
    }
    if (mode == 2) {
      final fill = _rngIntRange(rng, 3, 12);
      final drain = _rngIntRange(rng, fill + 2, fill + 10);
      final net = (1 / fill) - (1 / drain);
      final correct = ((1 / net) * 60).round();
      final mcq = _buildMcq(correct, [
        _Wrong(
          value: ((1 / ((1 / fill) + (1 / drain))) * 60).round(),
          tag: 'WR_SIGN_DRAIN',
        ),
        _Wrong(value: fill * 60, tag: 'WR_ADD_INSTEAD_OF_RECIP'),
        _Wrong(value: ((fill + drain) * 30).round(), tag: 'WR_INVERT_FINAL'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'work:$template',
        promptAr:
            'صنبور يملأ الخزان في $fill ساعات، وآخر يفرغ في $drain ساعات. كم دقيقة لامتلاء الخزان؟',
        mcq: mcq,
        explanationAr: 'مع التفريغ نطرح المعدلات لا نجمعها.',
        params: {'fill': fill, 'drain': drain, 'mode': mode},
        difficulty: 9,
      );
    }
    final a = _rngIntRange(rng, 4, 9);
    final b = _rngIntRange(rng, 4, 11);
    final c = _rngIntRange(rng, 5, 13);
    final rate = (1 / a) + (1 / b) + (1 / c);
    final correct = ((1 / rate) * 60).round();
    final mcq = _buildMcq(correct, [
      _Wrong(value: ((a + b + c) * 20).round(), tag: 'WR_ADD_INSTEAD_OF_RECIP'),
      _Wrong(value: ((a * b * c) / 2).round(), tag: 'WR_INVERT_FINAL'),
      _Wrong(
        value: ((1 / ((1 / a) + (1 / b) - (1 / c))) * 60).round(),
        tag: 'WR_SIGN_DRAIN',
      ),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'work:$template',
      promptAr:
          'ثلاثة عمال ينجزون نفس المهمة منفردين خلال $a و$b و$c ساعات. كم دقيقة معًا؟',
      mcq: mcq,
      explanationAr: 'حول كل عامل إلى معدل ثم اجمع المعدلات.',
      params: {'a': a, 'b': b, 'c': c, 'mode': mode},
      difficulty: 9,
    );
  }

  FoundationGeneratedItem _generateClockAngles(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final h = _rngIntRange(rng, 1, 12);
    final m = _rngIntRange(rng, 0, 59);
    final raw = (h * 30 - (m * 11 / 2)).abs();
    final smaller = raw > 180 ? 360 - raw : raw;
    final correct = _fixed(smaller, 1);
    final mcq = _buildMcq(correct, [
      _Wrong(
        value: _fixed((h * 30 - m * 6).abs(), 1),
        tag: 'CLOCK_11_OVER_2_MISUSED',
      ),
      _Wrong(value: _fixed(raw, 1), tag: 'CLOCK_SMALLER_ANGLE_RULE'),
      _Wrong(value: _fixed(m * 6, 1), tag: 'CLOCK_MINUTE_6_DEG_WRONG'),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'clock:$template',
      promptAr:
          'ما الزاوية الصغرى بين عقربي الساعة عند $h:${m.toString().padLeft(2, '0')}؟',
      mcq: mcq,
      explanationAr:
          'طبّق القيمة المطلقة: |٣٠×الساعة − (١١×الدقائق ÷ ٢)| ثم خذ الزاوية الصغرى.',
      params: {'h': h, 'm': m},
      difficulty: 9,
    );
  }

  FoundationGeneratedItem _generateTimeTimeline(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
    ]);
    final startH = _rngIntRange(rng, 1, 11);
    final startM = _rngIntRange(rng, 0, 59);
    final addMin = _rngIntRange(rng, 90, 900);
    final breaks = _rngIntRange(rng, 1, 4);
    final breakMin = _rngIntRange(rng, 5, 20);
    final net = addMin - breaks * breakMin;
    final correct = '${net ~/ 60}س ${net % 60}د';
    final mcq = _buildChoiceFromLabel(correct, [
      _Wrong(
        value: '${addMin ~/ 60}س ${addMin % 60}د',
        tag: 'TIME_BREAKS_SUBTRACT',
      ),
      _Wrong(
        value: '${(addMin - breakMin) ~/ 60}س ${(addMin - breakMin) % 60}د',
        tag: 'TIME_BREAKS_SUBTRACT',
      ),
      _Wrong(
        value: '${(net + 60) ~/ 60}س ${(net + 60) % 60}د',
        tag: 'TIME_12H_CYCLE_MISSED',
      ),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'timeline:$template',
      promptAr:
          'جلسة بدأت $startH:${startM.toString().padLeft(2, '0')} واستمرت $addMin دقيقة مع $breaks استراحات مدة كل واحدة $breakMin دقائق. ما الزمن الصافي؟',
      mcq: mcq,
      explanationAr: 'اجمع الكلي ثم اطرح مجموع الاستراحات بالدقائق.',
      params: {
        'startH': startH,
        'startM': startM,
        'addMin': addMin,
        'breaks': breaks,
        'breakMin': breakMin,
      },
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _generateFinanceMix(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _SeededRng(
      _rngHashInt([context.seed, context.stepIndex, context.axisId]),
    );
    final template = _chooseTemplate(context, [
      't1',
      't2',
      't3',
      't4',
      't5',
      't6',
      't7',
      't8',
    ]);
    final mode = _rngIntRange(rng, 1, 8);
    if (mode == 1) {
      final fixedDiff = _rngIntRange(rng, 6000, 18000);
      final unitDiff = _rngIntRange(rng, 10, 60);
      final correct = (fixedDiff / unitDiff).ceil();
      final mcq = _buildMcq(correct, [
        _Wrong(value: fixedDiff + unitDiff, tag: 'BE_DIFF_WRONG'),
        _Wrong(
          value: (unitDiff / (fixedDiff == 0 ? 1 : fixedDiff)).round(),
          tag: 'BE_DIFF_WRONG',
        ),
        _Wrong(value: correct + 10, tag: 'BE_DENOM_ZERO'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr:
            'فرق التكلفة الثابتة بين مشروعين $fixedDiff ريال، وفرق الربح للوحدة $unitDiff ريال. ما نقطة التعادل التقريبية (عدد الوحدات)؟',
        mcq: mcq,
        explanationAr: 'نقطة التعادل = فرق الثابت / فرق الوحدة.',
        params: {'fixedDiff': fixedDiff, 'unitDiff': unitDiff, 'mode': mode},
        difficulty: 7,
      );
    }
    if (mode == 2) {
      final amount = _rngIntRange(rng, 40000, 400000);
      final correct = amount / 40;
      final mcq = _buildMcq(correct, [
        _Wrong(value: amount * 0.025, tag: 'ZAKAT_DIV40_WRONG'),
        _Wrong(value: amount / 4, tag: 'ZAKAT_DIV40_WRONG'),
        _Wrong(value: amount / 100, tag: 'ZAKAT_INVERSE_WRONG'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr: 'كم مقدار الزكاة الواجبة على مبلغ $amount ريال؟',
        mcq: mcq,
        explanationAr: 'زكاة 2.5% = المبلغ / 40.',
        params: {'amount': amount, 'mode': mode},
        difficulty: 5,
      );
    }
    if (mode == 3) {
      final zakat = _rngIntRange(rng, 1000, 8000);
      final correct = zakat * 40;
      final mcq = _buildMcq(correct, [
        _Wrong(value: zakat / 40, tag: 'ZAKAT_INVERSE_WRONG'),
        _Wrong(value: zakat * 4, tag: 'ZAKAT_DIV40_WRONG'),
        _Wrong(value: zakat * 25, tag: 'ZAKAT_INVERSE_WRONG'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr: 'إذا كانت الزكاة $zakat ريال، فما أصل المبلغ؟',
        mcq: mcq,
        explanationAr: 'العكس: أصل المبلغ = الزكاة × 40.',
        params: {'zakat': zakat, 'mode': mode},
        difficulty: 5,
      );
    }
    if (mode == 4) {
      final n = _rngIntRange(rng, 60, 200);
      final digit = _rngIntRange(rng, 0, 1) == 0 ? '2' : '3';
      final correct = _countContainDigit(n, [digit]);
      final mcq = _buildMcq(correct, [
        _Wrong(value: (n / 10).floor(), tag: 'MIXED_TEMPLATE_MISREAD'),
        _Wrong(value: correct + 2, tag: 'MIXED_TEMPLATE_MISREAD'),
        _Wrong(value: correct - 2, tag: 'MIXED_TEMPLATE_MISREAD'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr: 'من ١ إلى $n، كم عدد الأعداد التي تحتوي الرقم $digit؟',
        mcq: mcq,
        explanationAr: 'عدّها برمجيًا أو بالتجزئة حسب العشرات.',
        params: {'n': n, 'digit': digit, 'mode': mode},
        difficulty: 8,
      );
    }
    if (mode == 5) {
      final a = _rngIntRange(rng, 10, 35) + 0.5;
      final b = _rngIntRange(rng, 40, 90) + 0.5;
      var first = a < b ? a.ceil() : b.ceil();
      var last = a < b ? b.floor() : a.floor();
      while (first % 2 != 0) {
        first += 1;
      }
      while (last % 2 != 0) {
        last -= 1;
      }
      final correct = last >= first ? ((last - first) / 2).floor() + 1 : 0;
      final lo = a < b ? a.ceil() : b.ceil();
      final hi = a < b ? b.floor() : a.floor();
      final mcq = _buildMcq(correct, [
        _Wrong(
          value: ((hi - lo) / 2).floor().clamp(0, 1 << 30),
          tag: 'PAR_FORGET_PLUS1',
        ),
        _Wrong(
          value: (((hi - lo) / 2).floor() + 2).clamp(0, 1 << 30),
          tag: 'PAR_ENDPOINT_WRONG',
        ),
        _Wrong(
          value: (((hi - lo) / 2).floor() + 1).clamp(0, 1 << 30),
          tag: 'PAR_PARITY_MISMATCH',
        ),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr:
            'كم عدد الأعداد الزوجية الصحيحة بين ${_numText(a)} و${_numText(b)}؟',
        mcq: mcq,
        explanationAr: 'حوّل الحدود للداخل ثم احسب بالصيغة.',
        params: {'a': a, 'b': b, 'mode': mode},
        difficulty: 8,
      );
    }
    if (mode == 6) {
      final n = _rngIntRange(rng, 20, 120);
      final correct = _sumEvenOddDiff(n);
      final mcq = _buildMcq(correct, [
        _Wrong(value: -correct, tag: 'MIXED_TEMPLATE_MISREAD'),
        _Wrong(value: correct + 1, tag: 'MIXED_TEMPLATE_MISREAD'),
        _Wrong(value: correct - 1, tag: 'MIXED_TEMPLATE_MISREAD'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr:
            'احسب (مجموع الأعداد الفردية من ١ إلى $n) − (مجموع الأعداد الزوجية من ٢ إلى $n).',
        mcq: mcq,
        explanationAr: 'الفردي = ك² والزوجي = ك(ك+١).',
        params: {'n': n, 'mode': mode},
        difficulty: 8,
      );
    }
    if (mode == 7) {
      final front = _rngIntRange(rng, 6, 20);
      final back = _rngIntRange(rng, 7, 21);
      final total = front + back - 1;
      final mcq = _buildMcq(total, [
        _Wrong(value: total + 1, tag: 'QUEUE_OFF_BY_ONE'),
        _Wrong(value: total - 1, tag: 'QUEUE_OFF_BY_ONE'),
        _Wrong(value: (front - back).abs(), tag: 'QUEUE_COMPOSITE_RELATION'),
      ], rng);
      return _withBase(
        context: context,
        templateId: 'finance:$template',
        promptAr:
            'في طابور، ترتيب سارة $front من الأمام و$back من الخلف. كم العدد الكلي؟',
        mcq: mcq,
        explanationAr: 'الكل = (الأمام-1)+(الخلف-1)+1.',
        params: {'front': front, 'back': back, 'mode': mode},
        difficulty: 7,
      );
    }
    final h = _rngIntRange(rng, 1, 12);
    final m = _rngIntRange(rng, 0, 59);
    final angle = (h * 30 - (m * 11 / 2)).abs();
    final smaller = angle > 180 ? 360 - angle : angle;
    final correct = _fixed(smaller, 1);
    final mcq = _buildMcq(correct, [
      _Wrong(value: _fixed(angle, 1), tag: 'CLOCK_SMALLER_ANGLE_RULE'),
      _Wrong(value: _fixed(m * 6, 1), tag: 'CLOCK_MINUTE_6_DEG_WRONG'),
      _Wrong(
        value: _fixed((h * 30 - m * 6).abs(), 1),
        tag: 'CLOCK_11_OVER_2_MISUSED',
      ),
    ], rng);
    return _withBase(
      context: context,
      templateId: 'finance:$template',
      promptAr:
          'كم الزاوية الصغرى بين عقربي الساعة عند $h:${m.toString().padLeft(2, '0')}؟',
      mcq: mcq,
      explanationAr: 'التمرين المختلط هنا يعيدك لقانون زوايا الساعة.',
      params: {'h': h, 'm': m, 'mode': mode},
      difficulty: 9,
    );
  }

  _Mcq _buildChoiceFromLabel(
    String correct,
    List<_Wrong> wrongs,
    _SeededRng rng,
  ) {
    final correctLabel = _sanitizeChoiceLabel(correct);
    if (correctLabel == null || correctLabel.isEmpty) {
      throw StateError('Generated MCQ has invalid correct choice label');
    }
    final unique = <String, _Option>{};
    unique[correctLabel] = _Option(value: correctLabel, tag: 'OK');
    for (final wrong in wrongs) {
      final sanitized = _sanitizeChoiceLabel(wrong.value);
      if (sanitized == null ||
          sanitized.isEmpty ||
          sanitized == correctLabel ||
          unique.containsKey(sanitized)) {
        continue;
      }
      unique[sanitized] = _Option(
        value: sanitized,
        tag: wrong.tag == 'OK' ? 'GENERIC_TRAP' : wrong.tag,
      );
    }
    final options = unique.values.toList(growable: true);
    while (options.length < 4) {
      options.add(
        _Option(
          value: '$correctLabel (${options.length})',
          tag: 'FILLER_DUPLICATE',
        ),
      );
    }
    final shuffled = _shuffleOptions(options, rng).take(4).toList();
    var correctIndex = shuffled.indexWhere((x) => x.value == correctLabel);
    if (correctIndex < 0) {
      shuffled[0] = _Option(value: correctLabel, tag: 'OK');
      correctIndex = 0;
    }
    final normalizedTags = <String>[];
    for (var i = 0; i < shuffled.length; i++) {
      final option = shuffled[i];
      normalizedTags.add(
        i == correctIndex
            ? 'OK'
            : (option.tag == 'OK' ? 'GENERIC_TRAP' : option.tag),
      );
    }
    return _Mcq(
      choices: shuffled.map((e) => e.value).toList(growable: false),
      correctIndex: correctIndex.clamp(0, 3),
      tags: normalizedTags.take(4).toList(growable: false),
    );
  }

  int _countContainDigit(int limit, List<String> digits) {
    var count = 0;
    for (var i = 1; i <= limit; i++) {
      final text = '$i';
      if (digits.any(text.contains)) {
        count += 1;
      }
    }
    return count;
  }

  int _sumEvenOddDiff(int n) {
    final evenCount = n ~/ 2;
    final oddCount = (n / 2).ceil();
    final evenSum = evenCount * (evenCount + 1);
    final oddSum = oddCount * oddCount;
    return oddSum - evenSum;
  }

  num _fixed(num value, int digits) {
    return num.parse(value.toStringAsFixed(digits));
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kCountingTimeAppliedReplayJsonByKey[key];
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

class _Wrong {
  const _Wrong({required this.value, required this.tag});

  final Object value;
  final String tag;
}

class _Option {
  const _Option({required this.value, required this.tag});

  final String value;
  final String tag;
}

class _Mcq {
  const _Mcq({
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
    final span = max - min + 1;
    return min + (nextInt() % span);
  }
}
