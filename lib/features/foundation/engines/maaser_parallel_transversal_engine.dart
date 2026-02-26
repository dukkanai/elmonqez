import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_parallel_transversal_replay.dart';

class MaaserParallelTransversalEngineAdapter
    implements FoundationEngineAdapter {
  static const String _engineId = 'maaserParallelTransversal';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }

    try {
      return _generateByAxis(context);
    } catch (_) {
      return FoundationGeneratedItem(
        itemId:
            'itm:$_engineId:${context.axisId}:${context.seed}:${context.stepIndex}:safe',
        engineId: context.engineId,
        axisId: context.axisId,
        templateId: 'safe_failure',
        params: <String, Object?>{
          'seed': context.seed,
          'step': context.stepIndex,
        },
        promptAr: 'تعذر توليد سؤال الآن ويمكن متابعة الجلسة.',
        choicesAr: const <String>[
          'متابعة',
          'إعادة المحاولة',
          'مراجعة القاعدة',
          'سؤال تال',
        ],
        correctIndex: 0,
        explanationAr: 'تعثر مؤقت في التوليد دون كسر الجلسة.',
        distractorTags: const <String>[
          'OK',
          'خ_الاعتماد_على_الرسم',
          'خ_قراءة_رأس_الزاوية',
          'خ_استنتاج_توازي_بدون_برهان',
        ],
        difficulty: 1,
      );
    }
  }

  FoundationGeneratedItem _generateByAxis(FoundationGenerationContext ctx) {
    final templates = _matrix[ctx.axisId];
    if (templates == null || templates.isEmpty) {
      throw StateError('Unsupported axis ${ctx.axisId}');
    }
    final idx =
        _hashInt(<Object>[
          _engineId,
          ctx.axisId,
          ctx.seed,
          ctx.stepIndex,
          'tpl',
        ]) %
        templates.length;
    final templateId = templates[idx];
    final rr = _mulberry32(
      _hashInt(<Object>[
        _engineId,
        ctx.axisId,
        ctx.seed,
        ctx.stepIndex,
        templateId,
      ]),
    );

    switch (ctx.axisId) {
      case 'axis_alt_exterior_equal':
        return _axisA1(ctx, rr, templateId);
      case 'axis_alt_interior_equal':
        return _axisA2(ctx, rr, templateId);
      case 'axis_corresponding_equal':
        return _axisA3(ctx, rr, templateId);
      case 'axis_same_side_interior_180':
        return _axisA4(ctx, rr, templateId);
      case 'axis_support_straight_vertical':
        return _axisA5(ctx, rr, templateId);
      case 'axis_prove_parallel_reverse':
        return _axisA6(ctx, rr, templateId);
      case 'axis_parallel_with_triangle':
        return _axisA7(ctx, rr, templateId);
      case 'axis_parallel_with_quadrilateral':
        return _axisA8(ctx, rr, templateId);
      case 'axis_m_rule':
        return _axisA9(ctx, rr, templateId);
      case 'axis_around_point_360':
        return _axisA10(ctx, rr, templateId);
      case 'axis_comparison_strict':
        return _axisA11(ctx, rr, templateId);
      default:
        throw StateError('Unknown axis ${ctx.axisId}');
    }
  }

  FoundationGeneratedItem _buildItem({
    required FoundationGenerationContext ctx,
    required String templateId,
    required Map<String, Object?> params,
    required String prompt,
    required String explanation,
    required List<_Choice> choices,
    required int difficulty,
  }) {
    final unique = _uniqueChoices(choices);
    final shuffled = _shuffleSeeded(
      unique,
      _mulberry32(
        _hashInt(<Object>[
          _engineId,
          ctx.axisId,
          ctx.seed,
          ctx.stepIndex,
          templateId,
          'shuffle',
        ]),
      ),
    );
    final correct = shuffled.indexWhere((e) => e.tag == 'OK');
    return FoundationGeneratedItem(
      itemId: 'itm:$_engineId:${ctx.axisId}:${ctx.seed}:${ctx.stepIndex}',
      engineId: ctx.engineId,
      axisId: ctx.axisId,
      templateId: templateId,
      params: _normalizeJsonNums(params) as Map<String, Object?>,
      promptAr: prompt,
      choicesAr: shuffled.map((e) => e.label).toList(growable: false),
      correctIndex: correct < 0 ? 0 : correct,
      explanationAr: explanation,
      distractorTags: shuffled.map((e) => e.tag).toList(growable: false),
      difficulty: difficulty.clamp(1, 10),
    );
  }

  FoundationGeneratedItem _axisA1(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final g = _intRange(rr, 35, 125);
    return _buildItem(
      ctx: ctx,
      templateId: 'a1_alt_exterior_value',
      params: <String, Object?>{'g': g, 'x': g},
      prompt:
          'في الشكل خطان متوازيان وقاطع. إذا الزاوية المعطاة ${_formatAngleDeg(g)} فما قيمة س للزاوية المتبادلة خارجيا؟',
      explanation: 'الزاويتان المتبادلتان خارجيا متساويتان على المتوازيين.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(g), 'OK'),
        _Choice(_formatAngleDeg(180 - g), 'خ_اعتقاد_المتحالفة_متطابقة'),
        _Choice(_formatAngleDeg((g - 10).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
        _Choice(
          _formatAngleDeg((g + 10).clamp(1, 179)),
          'خ_خلط_متبادلة_داخلية_وخارجية',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _axisA2(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final g = _intRange(rr, 40, 130);
    return _buildItem(
      ctx: ctx,
      templateId: 'a2_alt_interior_value',
      params: <String, Object?>{'g': g, 'x': g},
      prompt:
          'زاوية داخلية على القاطع قيمتها ${_formatAngleDeg(g)}. ما قيمة الزاوية المتبادلة داخليا س؟',
      explanation: 'الزاويتان المتبادلتان داخليا متساويتان.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(g), 'OK'),
        _Choice(_formatAngleDeg(180 - g), 'خ_اعتقاد_المتحالفة_متطابقة'),
        _Choice(
          _formatAngleDeg((g - 15).clamp(1, 179)),
          'خ_خلط_متبادلة_داخلية_وخارجية',
        ),
        _Choice(_formatAngleDeg((g + 15).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _axisA3(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final g = _intRange(rr, 30, 140);
    return _buildItem(
      ctx: ctx,
      templateId: 'a3_corresponding_value',
      params: <String, Object?>{'g': g, 'y': g},
      prompt: 'إذا زاوية متناظرة مع س تساوي ${_formatAngleDeg(g)} فما قيمة ص؟',
      explanation: 'الزوايا المتناظرة على مستقيمين متوازيين متساوية.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(g), 'OK'),
        _Choice(_formatAngleDeg(180 - g), 'خ_اعتقاد_المتحالفة_متطابقة'),
        _Choice(
          _formatAngleDeg((g - 20).clamp(1, 179)),
          'خ_خلط_متناظرة_ومتبادلة',
        ),
        _Choice(_formatAngleDeg((g + 20).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _axisA4(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final g = _intRange(rr, 45, 145);
    final x = 180 - g;
    return _buildItem(
      ctx: ctx,
      templateId: 'a4_same_side_180',
      params: <String, Object?>{'g': g, 'x': x},
      prompt:
          'زاويتان داخليتان على نفس جهة القاطع. إذا الأولى ${_formatAngleDeg(g)} فما س؟',
      explanation: 'الزاويتان المتحالفتان داخليا مجموعهما ١٨٠.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(x), 'OK'),
        _Choice(_formatAngleDeg(g), 'خ_اعتقاد_المتحالفة_متطابقة'),
        _Choice(_formatAngleDeg(180), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
        _Choice(_formatAngleDeg((x - 10).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _axisA5(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final mode = _hashInt(<Object>[ctx.seed, ctx.stepIndex, 'a5']) % 2;
    final g = _intRange(rr, 25, 155);
    if (mode == 0) {
      return _buildItem(
        ctx: ctx,
        templateId: 'a5_straight_180',
        params: <String, Object?>{'g': g, 'x': 180 - g},
        prompt:
            'زاويتان على خط مستقيم إحداهما ${_formatAngleDeg(g)}. كم الأخرى؟',
        explanation: 'على خط مستقيم المجموع ١٨٠.',
        choices: <_Choice>[
          _Choice(_formatAngleDeg(180 - g), 'OK'),
          _Choice(_formatAngleDeg(g), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
          _Choice(_formatAngleDeg(180), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
          _Choice(
            _formatAngleDeg((170 - g).clamp(1, 179)),
            'خ_قراءة_رأس_الزاوية',
          ),
        ],
        difficulty: 5,
      );
    }
    return _buildItem(
      ctx: ctx,
      templateId: 'a5_vertical_equal',
      params: <String, Object?>{'g': g},
      prompt:
          'زاوية مقدارها ${_formatAngleDeg(g)} تقابلها بالرأس زاوية أخرى. كم قياسها؟',
      explanation: 'المتقابلتان بالرأس متساويتان.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(g), 'OK'),
        _Choice(_formatAngleDeg(180 - g), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
        _Choice(_formatAngleDeg((g - 20).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
        _Choice(_formatAngleDeg((g + 20).clamp(1, 179)), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _axisA6(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final g = _intRange(rr, 40, 130);
    return _buildItem(
      ctx: ctx,
      templateId: 'a6_prove_parallel',
      params: <String, Object?>{'g': g},
      prompt:
          'لدينا زاويتان متناظرتان كلتاهما ${_formatAngleDeg(g)}. ماذا نستنتج؟',
      explanation: 'تساوي زاويتين متناظرتين برهان كاف لإثبات التوازي.',
      choices: const <_Choice>[
        _Choice('المستقيمان متوازيان', 'OK'),
        _Choice('لا يكفي للحكم', 'خ_استنتاج_توازي_بدون_برهان'),
        _Choice('المستقيمان متعامدان', 'خ_الاعتماد_على_الرسم'),
        _Choice('المعطيات تعني زاوية مستقيمة فقط', 'خ_خلط_متناظرة_ومتبادلة'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _axisA7(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final mode = _hashInt(<Object>[ctx.seed, ctx.stepIndex, 'a7']) % 2;
    if (mode == 0) {
      final a = _intRange(rr, 35, 70);
      final b = _intRange(rr, 35, 70);
      final x = 180 - (a + b);
      return _buildItem(
        ctx: ctx,
        templateId: 'a7_triangle_sum_after_transfer',
        params: <String, Object?>{'a': a, 'b': b, 'x': x},
        prompt:
            'بعد نقل زاوية بالتوازي داخل مثلث حصلنا على زاويتين ${_formatAngleDeg(a)} و${_formatAngleDeg(b)}. ما الزاوية الثالثة؟',
        explanation: 'بعد النقل بالتوازي نطبق مجموع زوايا المثلث ١٨٠.',
        choices: <_Choice>[
          _Choice(_formatAngleDeg(x), 'OK'),
          _Choice(_formatAngleDeg(a + b), 'خ_نسيان_مجموع_مثلث_١٨٠'),
          _Choice(_formatAngleDeg(180 - a), 'خ_خطأ_قاعدة_زاوية_خارجية'),
          _Choice(_formatAngleDeg(180 - b), 'خ_خطأ_قاعدة_زاوية_خارجية'),
        ],
        difficulty: 8,
      );
    }

    final x = _intRange(rr, 3, 9);
    final rhs = 13 * x;
    return _buildItem(
      ctx: ctx,
      templateId: 'a7_linear_13x',
      params: <String, Object?>{'x': x, 'rhs': rhs},
      prompt:
          'في مسألة زوايا بعد النقل بالتوازي ظهرت المعادلة ١٣س = ${_fmtInt(rhs)}. ما قيمة س؟',
      explanation: 'نقسم طرفي المعادلة على ١٣.',
      choices: <_Choice>[
        _Choice(_fmtInt(x), 'OK'),
        _Choice(_fmtInt(rhs), 'خ_نسيان_تقسيم_على_المعامل'),
        _Choice(_fmtInt((rhs / 10).floor()), 'خ_نسيان_تقسيم_على_المعامل'),
        _Choice(_fmtInt(x + 1), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _axisA8(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final a = _intRange(rr, 70, 120);
    final b = _intRange(rr, 60, 110);
    final c = _intRange(rr, 50, 100);
    final x = 360 - (a + b + c);
    return _buildItem(
      ctx: ctx,
      templateId: 'a8_quadrilateral_360',
      params: <String, Object?>{'a': a, 'b': b, 'c': c, 'x': x},
      prompt:
          'في رباعي زواياه ${_formatAngleDeg(a)} و${_formatAngleDeg(b)} و${_formatAngleDeg(c)} وزاوية س. ما س؟',
      explanation: 'مجموع زوايا الرباعي ٣٦٠.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(x), 'OK'),
        _Choice(_formatAngleDeg(180 - a), 'خ_نسيان_مجموع_مثلث_١٨٠'),
        _Choice(_formatAngleDeg(a + b + c), 'خ_نسيان_حول_نقطة_٣٦٠'),
        _Choice(_formatAngleDeg(360 - a), 'خ_خطأ_قاعدة_زاوية_خارجية'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _axisA9(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final mode = _hashInt(<Object>[ctx.seed, ctx.stepIndex, 'a9']) % 2;
    if (mode == 0) {
      final i1 = _intRange(rr, 30, 80);
      final i2 = _intRange(rr, 30, 80);
      final ext = i1 + i2;
      return _buildItem(
        ctx: ctx,
        templateId: 'a9_m_external_sum',
        params: <String, Object?>{'i1': i1, 'i2': i2, 'ext': ext},
        prompt:
            'في قاعدة حرف إم زاويتان داخليتان ${_formatAngleDeg(i1)} و${_formatAngleDeg(i2)}. ما الخارجية؟',
        explanation: 'الخارجية = مجموع الداخليتين البعيدتين.',
        choices: <_Choice>[
          _Choice(_formatAngleDeg(ext), 'OK'),
          _Choice(_formatAngleDeg((i1 - i2).abs()), 'خ_خطأ_قاعدة_زاوية_خارجية'),
          _Choice(_formatAngleDeg(180 - ext), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
          _Choice(_formatAngleDeg(i1), 'خ_قراءة_رأس_الزاوية'),
        ],
        difficulty: 8,
      );
    }

    final i1 = _intRange(rr, 35, 85);
    final ext = _intRange(rr, i1 + 20, i1 + 95);
    final i2 = ext - i1;
    return _buildItem(
      ctx: ctx,
      templateId: 'a9_m_reverse_internal',
      params: <String, Object?>{'i1': i1, 'i2': i2, 'ext': ext},
      prompt:
          'في قاعدة حرف إم الخارجية ${_formatAngleDeg(ext)} وإحدى الداخليتين ${_formatAngleDeg(i1)}. ما الداخلية الأخرى؟',
      explanation: 'الداخلية الأخرى = الخارجية − الداخلية المعطاة.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(i2), 'OK'),
        _Choice(_formatAngleDeg(ext + i1), 'خ_خطأ_قاعدة_زاوية_خارجية'),
        _Choice(_formatAngleDeg(ext), 'خ_قراءة_رأس_الزاوية'),
        _Choice(_formatAngleDeg(180 - i1), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _axisA10(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final a = _intRange(rr, 50, 120);
    final b = _intRange(rr, 40, 110);
    final c = _intRange(rr, 30, 100);
    final x = 360 - (a + b + c);
    return _buildItem(
      ctx: ctx,
      templateId: 'a10_around_point',
      params: <String, Object?>{'a': a, 'b': b, 'c': c, 'x': x},
      prompt:
          'حول نقطة أربع زوايا: ${_formatAngleDeg(a)} و${_formatAngleDeg(b)} و${_formatAngleDeg(c)} و س. أوجد س.',
      explanation: 'مجموع الزوايا حول نقطة يساوي ٣٦٠.',
      choices: <_Choice>[
        _Choice(_formatAngleDeg(x), 'OK'),
        _Choice(_formatAngleDeg(180 - a), 'خ_نسيان_زاوية_مستقيمة_١٨٠'),
        _Choice(_formatAngleDeg(a + b + c), 'خ_نسيان_حول_نقطة_٣٦٠'),
        _Choice(_formatAngleDeg(360 - a), 'خ_قراءة_رأس_الزاوية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _axisA11(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final mode = _hashInt(<Object>[ctx.seed, ctx.stepIndex, 'a11']) % 4;

    var prompt = 'في المقارنة بين زاويتين، ما النتيجة الصحيحة؟';
    var explanation = 'بالمعطيات الصحيحة نحكم دون الاعتماد على شكل الرسم.';
    var ok = 2;

    if (mode == 0) {
      final g = _intRange(rr, 40, 130);
      prompt =
          'زاويتان متناظرتان على متوازيين، الأولى ${_formatAngleDeg(g)} والثانية س المناظرة لها. أي مقارنة صحيحة؟';
      explanation = 'المتناظرتان على متوازيين متساويتان.';
      ok = 2;
    } else if (mode == 1) {
      final g = _intRange(rr, 40, 130);
      prompt =
          'زاويتان متحالفتان على متوازيين، الأولى ${_formatAngleDeg(g)} والثانية ${_formatAngleDeg(180 - g)}. أي مقارنة صحيحة؟';
      explanation = 'المتحالفتان مكملتان وقد تختلفان حسب القيمة.';
      ok = g > 90 ? 0 : (g < 90 ? 1 : 2);
    } else if (mode == 2) {
      prompt =
          'رسم لخطين دون أي معلومة زاوية أو إشارة توازي. قارن زاويتين محددتين بالرسم.';
      explanation = 'عند غياب المعطيات لا يجوز الحكم بمجرد الشكل.';
      ok = 3;
    } else {
      final a = _intRange(rr, 40, 100);
      final b = a + _intRange(rr, 5, 40);
      prompt =
          'زاويتان في نفس الرأس: الأولى ${_formatAngleDeg(a)} والثانية ${_formatAngleDeg(b)}. أي مقارنة صحيحة؟';
      explanation = 'نقارن عدديا مباشرة.';
      ok = 1;
    }

    final list = <_Choice>[
      const _Choice('القيمة الأولى أكبر', 'خ_الاعتماد_على_الرسم'),
      const _Choice('القيمة الثانية أكبر', 'خ_قراءة_رأس_الزاوية'),
      const _Choice('متساويتان', 'خ_خلط_متناظرة_ومتبادلة'),
      const _Choice('المعطيات غير كافية', 'خ_استنتاج_توازي_بدون_برهان'),
    ];
    list[ok] = _Choice(list[ok].label, 'OK');

    return _buildItem(
      ctx: ctx,
      templateId: 'a11_compare_strict',
      params: <String, Object?>{'mode': mode},
      prompt: prompt,
      explanation: explanation,
      choices: list,
      difficulty: 7,
    );
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserParallelTransversalReplayJsonByKey[key];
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

  static const Map<String, List<String>> _matrix = <String, List<String>>{
    'axis_alt_exterior_equal': <String>[
      'a1_alt_exterior_value',
      'a1_alt_exterior_variant',
      'a1_alt_exterior_gate',
      'a1_alt_exterior_mix',
    ],
    'axis_alt_interior_equal': <String>[
      'a2_alt_interior_value',
      'a2_alt_interior_variant',
      'a2_alt_interior_gate',
      'a2_alt_interior_mix',
    ],
    'axis_corresponding_equal': <String>[
      'a3_corresponding_value',
      'a3_corresponding_variant',
      'a3_corresponding_gate',
      'a3_corresponding_mix',
    ],
    'axis_same_side_interior_180': <String>[
      'a4_same_side_180',
      'a4_same_side_variant',
      'a4_same_side_gate',
      'a4_same_side_mix',
    ],
    'axis_support_straight_vertical': <String>[
      'a5_straight_180',
      'a5_vertical_equal',
      'a5_support_gate',
      'a5_support_mix',
    ],
    'axis_prove_parallel_reverse': <String>[
      'a6_prove_parallel',
      'a6_prove_variant',
      'a6_prove_gate',
      'a6_prove_mix',
    ],
    'axis_parallel_with_triangle': <String>[
      'a7_triangle_sum_after_transfer',
      'a7_linear_13x',
      'a7_triangle_gate',
      'a7_triangle_mix',
    ],
    'axis_parallel_with_quadrilateral': <String>[
      'a8_quadrilateral_360',
      'a8_quadrilateral_variant',
      'a8_quadrilateral_gate',
      'a8_quadrilateral_mix',
    ],
    'axis_m_rule': <String>[
      'a9_m_external_sum',
      'a9_m_reverse_internal',
      'a9_m_gate',
      'a9_m_mix',
    ],
    'axis_around_point_360': <String>[
      'a10_around_point',
      'a10_around_point_variant',
      'a10_around_point_gate',
      'a10_around_point_mix',
    ],
    'axis_comparison_strict': <String>[
      'a11_compare_strict',
      'a11_compare_variant',
      'a11_compare_gate',
      'a11_compare_mix',
    ],
  };

  int _hashInt(List<Object> parts) {
    var h = 2166136261;
    for (final p in parts) {
      final s = '$p';
      for (var i = 0; i < s.length; i++) {
        h ^= s.codeUnitAt(i);
        h = (h * 16777619) & 0xffffffff;
      }
    }
    return (h & 0xffffffff).abs();
  }

  _Mulberry32 _mulberry32(int seed) => _Mulberry32(seed);

  int _intRange(_Mulberry32 rr, int min, int max) {
    return (rr.next() * (max - min + 1)).floor() + min;
  }

  List<_Choice> _shuffleSeeded(List<_Choice> src, _Mulberry32 rr) {
    final copy = src.toList(growable: true);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _intRange(rr, 0, i);
      final t = copy[i];
      copy[i] = copy[j];
      copy[j] = t;
    }
    return copy;
  }

  List<_Choice> _uniqueChoices(List<_Choice> raw) {
    final seen = <String>{};
    final out = <_Choice>[];
    for (final c in raw) {
      var label = c.label;
      var i = 1;
      while (seen.contains(label)) {
        label = '${c.label} ${_toArabicDigits(i)}';
        i += 1;
      }
      seen.add(label);
      out.add(_Choice(label, c.tag));
    }
    return out;
  }

  String _fmtInt(int n) => _toArabicDigits(n);

  String _formatAngleDeg(int n) => '${_toArabicDigits(n)}°';

  String _toArabicDigits(Object value) {
    final s = '$value';
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      final idx = western.indexOf(ch);
      b.write(idx >= 0 ? arabic[idx] : ch);
    }
    return b.toString();
  }

  Object? _normalizeJsonNums(Object? value) {
    if (value is num) {
      final d = value.toDouble();
      if (d.isFinite && d == d.roundToDouble()) return d.toInt();
      return value;
    }
    if (value is List) {
      return value.map(_normalizeJsonNums).toList(growable: false);
    }
    if (value is Map) {
      final out = <String, Object?>{};
      for (final e in value.entries) {
        out['${e.key}'] = _normalizeJsonNums(e.value);
      }
      return out;
    }
    return value;
  }
}

class _Mulberry32 {
  _Mulberry32(int seed) : _t = seed & 0xffffffff;

  int _t;

  double next() {
    _t = (_t + 0x6d2b79f5) & 0xffffffff;
    var x = _imul(_t ^ (_t >> 15), 1 | _t);
    x = (x ^ (x + _imul(x ^ (x >> 7), 61 | x))) & 0xffffffff;
    final out = ((x ^ (x >> 14)) & 0xffffffff);
    return out / 4294967296.0;
  }

  int _imul(int a, int b) {
    final aLow = a & 0xffff;
    final aHigh = (a >> 16) & 0xffff;
    final bLow = b & 0xffff;
    final bHigh = (b >> 16) & 0xffff;
    final low = aLow * bLow;
    final mid = (aLow * bHigh + aHigh * bLow) & 0xffff;
    return (low + (mid << 16)) & 0xffffffff;
  }
}

class _Choice {
  const _Choice(this.label, this.tag);

  final String label;
  final String tag;
}
