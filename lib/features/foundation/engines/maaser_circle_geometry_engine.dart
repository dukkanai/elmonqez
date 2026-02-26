import 'dart:convert';
import 'dart:math' as math;

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_circle_geometry_replay.dart';

class MaaserCircleGeometryEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserCircleGeometry';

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
          'خ_تعويض_ط_غير_مناسب',
          'خ_استخدم_محيط_بدل_مساحة',
          'خ_طرح_التظليل_عكس',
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
    final rng = _mulberry32(
      _hashInt(<Object>[
        _engineId,
        ctx.axisId,
        ctx.seed,
        ctx.stepIndex,
        templateId,
      ]),
    );

    switch (templateId) {
      case 'a1_keep_pi_area':
        return _tA1KeepPi(ctx, rng, templateId);
      case 'a1_decimal_314':
        return _tA1Decimal(ctx, rng, templateId);
      case 'a1_fraction_22_7':
        return _tA1Fraction(ctx, rng, templateId);
      case 'a1_decision_symbolic':
        return _tA1PiDecision(ctx, templateId);
      case 'a2_area_from_r':
        return _tA2AreaFromRadius(ctx, rng, templateId);
      case 'a2_perimeter_from_d':
        return _tA2PerimeterFromDiameter(ctx, rng, templateId);
      case 'a2_radius_from_area_shortcut':
        return _tA2RadiusFromAreaShortcut(ctx, templateId);
      case 'a2_diameter_from_perimeter':
        return _tA2DiameterFromPerimeter(ctx, templateId);
      case 'a3_sector_quarter':
        return _tA3Quarter(ctx, rng, templateId);
      case 'a3_sector_sixth':
        return _tA3Sixth(ctx, rng, templateId);
      case 'a3_sector_eighth':
        return _tA3Eighth(ctx, rng, templateId);
      case 'a3_straight_line_135':
        return _tA3Straight135(ctx, templateId);
      case 'a4_semicircle_triangle_right':
        return _tA4SemicircleRight(ctx, templateId);
      case 'a4_inscribed_square_diag':
        return _tA4SquareInCircle(ctx, rng, templateId);
      case 'a4_rect_diag_diameter':
        return _tA4RectDiagDiameter(ctx, rng, templateId);
      case 'a4_hexagon_side_radius':
        return _tA4HexagonSide(ctx, rng, templateId);
      case 'a5_tangent_perpendicular':
        return _tA5TangentPerp(ctx, templateId);
      case 'a5_tangent_helper_complement':
        return _tA5Complement(ctx, templateId);
      case 'a5_straight_135':
        return _tA5Straight135(ctx, templateId);
      case 'a5_radius_from_diameter':
        return _tA5RadiusFromDiameter(ctx, rng, templateId);
      case 'a6_square_minus_circle':
        return _tA6SquareMinusCircle(ctx, rng, templateId);
      case 'a6_quarter_minus_triangle':
        return _tA6QuarterMinusTriangle(ctx, rng, templateId);
      case 'a6_semi_minus_triangle':
        return _tA6SemiMinusTriangle(ctx, rng, templateId);
      case 'a6_inverse_three_quarter':
        return _tA6InverseFromThreeQuarter(ctx, rng, templateId);
      case 'a7_three_circles_perimeter':
        return _tA7ThreePerimeter(ctx, rng, templateId);
      case 'a7_three_circles_area':
        return _tA7ThreeArea(ctx, rng, templateId);
      case 'a7_four_circles_rules':
        return _tA7FourPattern(ctx, rng, templateId);
      case 'a7_rose_formula':
        return _tA7Rose(ctx, rng, templateId);
      case 'a8_area_314_radius_10':
        return _tA8Area314(ctx, templateId);
      case 'a8_area_3_14_radius_1':
        return _tA8Area314Small(ctx, templateId);
      case 'a8_perimeter_62_8_radius_10':
        return _tA8Perimeter628(ctx, templateId);
      case 'a8_shortcut_no_mix':
        return _tA8NoMixing(ctx, templateId);
      default:
        throw StateError('Unknown template $templateId');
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

  Map<String, Object?> _withDiagram(
    Map<String, Object?> params,
    String diagramId,
    Map<String, Object?> geom,
    String alt,
  ) {
    return <String, Object?>{
      ...params,
      'diagram_spec': <String, Object?>{
        'kind': 'svg',
        'diagram_id': diagramId,
        'geom': geom,
        'labels_ar': const <String, Object?>{
          'center': 'م',
          'angle': 'زاوية',
          'diameter': 'قطر',
        },
      },
      'diagram_spec_alt_ar': alt,
    };
  }

  FoundationGeneratedItem _tA1KeepPi(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 2, 12);
    final area = r * r;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r, 'area': area},
        'circle_basic_radius',
        <String, Object?>{'r': 70},
        'دائرة بنصف قطر',
      ),
      prompt: 'دائرة نصف قطرها ${_fmtInt(r)}. ما المساحة في صورة ط؟',
      explanation: 'المساحة = ط نق².',
      choices: <_Choice>[
        _Choice(_fmtSquarePi(area), 'OK'),
        _Choice(_fmtTermPi(2 * r), 'خ_استخدم_محيط_بدل_مساحة'),
        _Choice(_fmtSquarePi(r), 'خ_نسيان_تربيع_نق'),
        _Choice(_fmtDecimalAr(area * 3.14, 2), 'خ_تعويض_ط_غير_مناسب'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA1Decimal(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 3, 11);
    final p = 2 * 3.14 * r;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r, 'p': p},
        'circle_basic_radius',
        <String, Object?>{'r': 70},
        'دائرة مع نصف قطر',
      ),
      prompt:
          'نصف القطر ${_fmtInt(r)} والمطلوب قيمة عددية للمحيط. أي نتيجة أدق باستعمال ٣٫١٤؟',
      explanation: 'عند طلب عدد عشري نستعمل ٣٫١٤ ثم نطبق ٢ط نق.',
      choices: <_Choice>[
        _Choice(_fmtDecimalAr(p, 2), 'OK'),
        _Choice(_fmtDecimalAr(2 * (22 / 7) * r, 2), 'خ_تعويض_ط_غير_مناسب'),
        _Choice(_fmtDecimalAr(3.14 * r, 2), 'خ_نسيان_عامل_٢_في_المحيط'),
        _Choice(_fmtDecimalAr(3.14 * r * r, 2), 'خ_استخدم_مساحة_بدل_محيط'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA1Fraction(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final d = _intRange(rr, 1, 4) * 7;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'d': d},
        'circle_diameter_radius',
        <String, Object?>{'r': 70},
        'دائرة مع قطر',
      ),
      prompt:
          'قطر دائرة ${_fmtInt(d)} وسنقسم على ٧ في الحساب. أي اختيار لط هو الأنسب؟',
      explanation: 'عند وجود قسمة على ٧ يكون ٢٢⁄٧ أنسب غالبا.',
      choices: <_Choice>[
        const _Choice('٢٢⁄٧', 'OK'),
        const _Choice('٣٫١٤', 'خ_تعويض_ط_غير_مناسب'),
        const _Choice('ط رمزا دائما', 'خ_تعويض_ط_غير_مناسب'),
        _Choice(_fmtTermPi(d), 'خ_استخدم_مساحة_بدل_محيط'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA1PiDecision(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'decision': 1},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'دائرة أساسية',
      ),
      prompt: 'في سؤال ينص على الجواب الرمزي فقط، ماذا تفعل مع ط؟',
      explanation: 'في الجواب الرمزي نبقي ط دون تعويض.',
      choices: const <_Choice>[
        _Choice('أبقي ط كما هي', 'OK'),
        _Choice('أعو ضها ٣٫١٤ دائما', 'خ_تعويض_ط_غير_مناسب'),
        _Choice('أعو ضها ٢٢⁄٧ دائما', 'خ_تعويض_ط_غير_مناسب'),
        _Choice('أحذف ط من القانون', 'خ_تعويض_ط_غير_مناسب'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _tA2AreaFromRadius(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 2, 12);
    final area = 3.14 * r * r;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r, 'area': area},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'دائرة بنصف قطر',
      ),
      prompt: 'نصف القطر ${_fmtInt(r)}. احسب المساحة عدديا باستعمال ٣٫١٤.',
      explanation: 'المساحة = ط نق².',
      choices: <_Choice>[
        _Choice(_fmtDecimalAr(area, 2), 'OK'),
        _Choice(_fmtDecimalAr(2 * 3.14 * r, 2), 'خ_استخدم_محيط_بدل_مساحة'),
        _Choice(_fmtDecimalAr(3.14 * r, 2), 'خ_نسيان_تربيع_نق'),
        _Choice(
          _fmtDecimalAr(3.14 * (2 * r) * (2 * r), 2),
          'خ_القطر_بدل_نصف_القطر',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA2PerimeterFromDiameter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final d = _intRange(rr, 6, 24);
    final p = 3.14 * d;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'d': d, 'p': p},
        'circle_diameter_radius',
        const <String, Object?>{'r': 70},
        'دائرة مع قطر',
      ),
      prompt: 'قطر دائرة ${_fmtInt(d)}. ما محيطها عدديا؟',
      explanation: 'المحيط = ط × القطر.',
      choices: <_Choice>[
        _Choice(_fmtDecimalAr(p, 2), 'OK'),
        _Choice(_fmtDecimalAr(2 * 3.14 * d, 2), 'خ_القطر_بدل_نصف_القطر'),
        _Choice(
          _fmtDecimalAr(3.14 * (d / 2) * (d / 2), 2),
          'خ_استخدم_مساحة_بدل_محيط',
        ),
        _Choice(_fmtDecimalAr(3.14 * (d / 2), 2), 'خ_نصف_القطر_بدل_القطر'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA2RadiusFromAreaShortcut(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'area': 314},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'دائرة بنصف قطر مجهول',
      ),
      prompt: 'إذا مساحة الدائرة ٣١٤ عند ط=٣٫١٤، فما نصف القطر؟',
      explanation: 'لأن نق² = ٣١٤ ÷ ٣٫١٤ = ١٠٠ إذن نق = ١٠.',
      choices: const <_Choice>[
        _Choice('١٠', 'OK'),
        _Choice('١٠٠', 'خ_نسيان_تربيع_نق'),
        _Choice('٥', 'خ_نصف_القطر_بدل_القطر'),
        _Choice('٣١٫٤', 'خ_استخدم_محيط_بدل_مساحة'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _tA2DiameterFromPerimeter(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'d': 14, 'p': 43.96},
        'circle_diameter_radius',
        const <String, Object?>{'r': 70},
        'دائرة وقطرها',
      ),
      prompt: 'محيط دائرة يساوي ٤٣٫٩٦ باستخدام ٣٫١٤. ما القطر؟',
      explanation: 'القطر = المحيط ÷ ط.',
      choices: const <_Choice>[
        _Choice('١٤', 'OK'),
        _Choice('٧', 'خ_نصف_القطر_بدل_القطر'),
        _Choice('٢٨', 'خ_القطر_بدل_نصف_القطر'),
        _Choice('١٢٫٥٦', 'خ_استخدم_مساحة_بدل_محيط'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _tA3Quarter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final area = _intRange(rr, 40, 160);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'area': area},
        'circle_sector',
        const <String, Object?>{'r': 70, 'a1': -90, 'a2': 0},
        'قطاع بزاوية تسعين',
      ),
      prompt: 'مساحة دائرة ${_fmtInt(area)}. ما مساحة قطاع زاويته ٩٠؟',
      explanation: '٩٠ من ٣٦٠ تساوي ربع الدائرة.',
      choices: <_Choice>[
        _Choice(_fmtFractionAr(area, 4), 'OK'),
        _Choice(_fmtFractionAr(area, 2), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(area, 6), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(area, 8), 'خ_ربع_ونصف_وسدس_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA3Sixth(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final p = _intRange(rr, 60, 180);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'p': p},
        'circle_sector',
        const <String, Object?>{'r': 70, 'a1': -90, 'a2': -30},
        'قطاع بزاوية ستين',
      ),
      prompt: 'محيط دائرة ${_fmtInt(p)}. طول قوس قطاع زاويته ٦٠ يساوي؟',
      explanation: '٦٠ تمثل سدس الدورة.',
      choices: <_Choice>[
        _Choice(_fmtFractionAr(p, 6), 'OK'),
        _Choice(_fmtFractionAr(p, 4), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(p, 8), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(p, 2), 'خ_ربع_ونصف_وسدس_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA3Eighth(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final area = _intRange(rr, 64, 200);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'area': area},
        'circle_sector',
        const <String, Object?>{'r': 70, 'a1': -90, 'a2': -45},
        'قطاع بزاوية خمسة وأربعين',
      ),
      prompt: 'مساحة الدائرة ${_fmtInt(area)}. مساحة قطاع ٤٥؟',
      explanation: '٤٥ من ٣٦٠ تساوي ثمن.',
      choices: <_Choice>[
        _Choice(_fmtFractionAr(area, 8), 'OK'),
        _Choice(_fmtFractionAr(area, 4), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(area, 6), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtFractionAr(area, 2), 'خ_ربع_ونصف_وسدس_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA3Straight135(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'a': 135},
        'circle_sector',
        const <String, Object?>{'r': 70, 'a1': -45, 'a2': 90},
        'زاوية مع خط مستقيم',
      ),
      prompt: 'على خط مستقيم زاوية ١٣٥. ما الزاوية المتممة على نفس الخط؟',
      explanation: 'مجموع زاويتين على خط مستقيم يساوي ١٨٠.',
      choices: const <_Choice>[
        _Choice('٤٥', 'OK'),
        _Choice('١٣٥', 'خ_٤٥٤٥٩٠_خطأ'),
        _Choice('٩٠', 'خ_٣٠٦٠٩٠_خطأ'),
        _Choice('٣٠', 'خ_٣٠٦٠٩٠_خطأ'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA4SemicircleRight(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'type': 1},
        'circle_semicircle_triangle',
        const <String, Object?>{'r': 75},
        'مثلث داخل نصف دائرة',
      ),
      prompt:
          'مثلث مرسوم على قطر دائرة كنصف دائرة. ما نوع الزاوية المقابلة للقطر؟',
      explanation: 'نظرية طاليس: الزاوية المقابلة للقطر قائمة.',
      choices: const <_Choice>[
        _Choice('قائمة', 'OK'),
        _Choice('حاد ة', 'خ_مثلث_نصف_دائرة_ليس_قائم'),
        _Choice('منفرجة', 'خ_مثلث_نصف_دائرة_ليس_قائم'),
        _Choice('مستقيمة', 'خ_مثلث_نصف_دائرة_ليس_قائم'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA4SquareInCircle(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final s = _intRange(rr, 4, 10);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'s': s},
        'circle_inscribed_square',
        const <String, Object?>{'r': 70},
        'مربع داخل دائرة',
      ),
      prompt: 'مربع داخل دائرة ضلعه ${_fmtInt(s)}. ما قطره؟',
      explanation: 'قطر المربع = الضلع × √٢.',
      choices: <_Choice>[
        _Choice('${_fmtInt(s)}√٢', 'OK'),
        _Choice(_fmtInt(2 * s), 'خ_مربع_قطره_جذر٢_خطأ'),
        _Choice('${_fmtInt(s)}²', 'خ_مربع_قطره_جذر٢_خطأ'),
        _Choice('${_fmtInt(s)}⁄√٢', 'خ_مربع_قطره_جذر٢_خطأ'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _tA4RectDiagDiameter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final diag = _intRange(rr, 8, 18);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'diag': diag},
        'circle_diameter_radius',
        const <String, Object?>{'r': 70},
        'مستطيل داخل دائرة',
      ),
      prompt:
          'مستطيل محاط بدائرة. إذا قطر المستطيل ${_fmtInt(diag)} فما قطر الدائرة؟',
      explanation: 'قطر المستطيل يساوي قطر الدائرة المحيطة.',
      choices: <_Choice>[
        _Choice(_fmtInt(diag), 'OK'),
        _Choice(_fmtInt((diag / 2).floor()), 'خ_نصف_القطر_بدل_القطر'),
        _Choice(_fmtInt(diag * 2), 'خ_القطر_بدل_نصف_القطر'),
        _Choice(_fmtInt(diag + 2), 'خ_فيثاغورس_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA4HexagonSide(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 3, 12);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r},
        'circle_hexagon',
        const <String, Object?>{'r': 70},
        'سداسي منتظم داخل دائرة',
      ),
      prompt: 'سداسي منتظم داخل دائرة نصف قطرها ${_fmtInt(r)}. كم طول الضلع؟',
      explanation: 'في السداسي المنتظم داخل دائرة: الضلع = نصف القطر.',
      choices: <_Choice>[
        _Choice(_fmtInt(r), 'OK'),
        _Choice(_fmtInt(2 * r), 'خ_سداسي_الضلع_ليس_نق'),
        _Choice(_fmtInt(math.max(1, r - 1)), 'خ_سداسي_الضلع_ليس_نق'),
        _Choice('${_fmtInt(r)}√٢', 'خ_مربع_قطره_جذر٢_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA5TangentPerp(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'v': 90},
        'circle_tangent_radius',
        const <String, Object?>{'r': 70},
        'مماس ونصف قطر',
      ),
      prompt: 'ما قياس الزاوية بين المماس ونصف القطر عند نقطة التماس؟',
      explanation: 'القاعدة الأساسية: المماس عمودي على نصف القطر.',
      choices: const <_Choice>[
        _Choice('٩٠', 'OK'),
        _Choice('٤٥', 'خ_٤٥٤٥٩٠_خطأ'),
        _Choice('٦٠', 'خ_٣٠٦٠٩٠_خطأ'),
        _Choice('١٣٥', 'خ_٤٥٤٥٩٠_خطأ'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA5Complement(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'a': 30},
        'circle_tangent_radius',
        const <String, Object?>{'r': 70},
        'زاوية مع مماس',
      ),
      prompt:
          'إذا الزاوية بين نصف القطر وخط مساعد تساوي ٣٠ داخل زاوية قائمة عند التماس، فما الزاوية الأخرى؟',
      explanation: 'داخل الزاوية القائمة: الزاويتان تتكاملان إلى ٩٠.',
      choices: const <_Choice>[
        _Choice('٦٠', 'OK'),
        _Choice('٣٠', 'خ_٣٠٦٠٩٠_خطأ'),
        _Choice('٤٥', 'خ_٤٥٤٥٩٠_خطأ'),
        _Choice('٩٠', 'خ_٤٥٤٥٩٠_خطأ'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _tA5Straight135(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'a': 135},
        'circle_tangent_radius',
        const <String, Object?>{'r': 70},
        'زاوية على خط مستقيم',
      ),
      prompt: 'زاوية على مستقيم مقدارها ١٣٥. كم الزاوية المجاورة؟',
      explanation: 'المجاورتان على مستقيم مجموعهما ١٨٠.',
      choices: const <_Choice>[
        _Choice('٤٥', 'OK'),
        _Choice('١٣٥', 'خ_٤٥٤٥٩٠_خطأ'),
        _Choice('٩٠', 'خ_٣٠٦٠٩٠_خطأ'),
        _Choice('٣٠', 'خ_٣٠٦٠٩٠_خطأ'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA5RadiusFromDiameter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final d = _intRange(rr, 8, 20);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'d': d},
        'circle_diameter_radius',
        const <String, Object?>{'r': 70},
        'دائرة وقطرها',
      ),
      prompt: 'قطر دائرة ${_fmtInt(d)}. كم نصف القطر؟',
      explanation: 'نصف القطر = القطر ÷ ٢.',
      choices: <_Choice>[
        _Choice(_fmtInt((d / 2).floor()), 'OK'),
        _Choice(_fmtInt(d), 'خ_القطر_بدل_نصف_القطر'),
        _Choice(_fmtInt(d * 2), 'خ_القطر_بدل_نصف_القطر'),
        _Choice(_fmtInt(math.max(1, (d / 2).floor() - 1)), 'خ_فيثاغورس_خطأ'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _tA6SquareMinusCircle(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 2, 8);
    final sq = (2 * r) * (2 * r);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r, 'sq': sq},
        'circle_composite_square_minus_circle',
        const <String, Object?>{'r': 60},
        'مربع وداخله دائرة',
      ),
      prompt:
          'دائرة نصف قطرها ${_fmtInt(r)} داخل مربع ضلعُه القطر. ما المساحة المظللة (المربع − الدائرة)؟',
      explanation: 'المظلل = مساحة المربع − مساحة الدائرة = ٤نق² − ط نق².',
      choices: <_Choice>[
        _Choice('${_fmtInt(sq)}−${_fmtSquarePi(r * r)}', 'OK'),
        _Choice('${_fmtSquarePi(r * r)}−${_fmtInt(sq)}', 'خ_طرح_التظليل_عكس'),
        _Choice(_fmtSquarePi(r * r), 'خ_استخدم_مساحة_بدل_محيط'),
        _Choice('${_fmtInt(sq)}+${_fmtSquarePi(r * r)}', 'خ_طرح_التظليل_عكس'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _tA6QuarterMinusTriangle(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 2, 10);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r},
        'circle_composite_quarter_minus_triangle',
        const <String, Object?>{'r': 40},
        'ربع دائرة ومثلث',
      ),
      prompt:
          'في شكل مركب: ربع دائرة ناقص مثلث قائم ضلعا قائمته ${_fmtInt(r)} و${_fmtInt(r)}. أي تعبير صحيح للمساحة؟',
      explanation: 'المساحة = ربع مساحة الدائرة − نصف مساحة المثلث القائم.',
      choices: <_Choice>[
        _Choice('${_fmtSquarePi(r * r)}⁄٤−${_fmtInt(r * r)}⁄٢', 'OK'),
        _Choice(
          '${_fmtInt(r * r)}⁄٢−${_fmtSquarePi(r * r)}⁄٤',
          'خ_طرح_التظليل_عكس',
        ),
        _Choice(
          '${_fmtSquarePi(r * r)}⁄٢−${_fmtInt(r * r)}⁄٢',
          'خ_ربع_ونصف_وسدس_خطأ',
        ),
        _Choice(
          '${_fmtSquarePi(r * r)}⁄٤+${_fmtInt(r * r)}⁄٢',
          'خ_طرح_التظليل_عكس',
        ),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _tA6SemiMinusTriangle(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 3, 9);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r},
        'circle_composite_semicircle_minus_triangle',
        const <String, Object?>{'r': 60},
        'نصف دائرة ومثلث',
      ),
      prompt:
          'نصف دائرة نصف قطرها ${_fmtInt(r)} وط رحنا منها مثلثا قاعدته القطر وارتفاعه ${_fmtInt(r)}. ما المتبقي؟',
      explanation: 'نصف الدائرة = ط نق²⁄٢ والمثلث = نق²، ثم نطرح.',
      choices: <_Choice>[
        _Choice('${_fmtSquarePi(r * r)}⁄٢−${_fmtInt(r * r)}', 'OK'),
        _Choice(
          '${_fmtInt(r * r)}−${_fmtSquarePi(r * r)}⁄٢',
          'خ_طرح_التظليل_عكس',
        ),
        _Choice(
          '${_fmtSquarePi(r * r)}−${_fmtInt(r * r)}',
          'خ_ربع_ونصف_وسدس_خطأ',
        ),
        _Choice(
          '${_fmtSquarePi(r * r)}⁄٢+${_fmtInt(r * r)}',
          'خ_طرح_التظليل_عكس',
        ),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _tA6InverseFromThreeQuarter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final total = _intRange(rr, 40, 160);
    final shaded = (3 * total) / 4;
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'total': total, 'shaded': shaded},
        'circle_composite_square_minus_circle',
        const <String, Object?>{'r': 50},
        'تظليل نسبة ثلاثة أرباع',
      ),
      prompt:
          'إذا كانت مساحة المظلل ${_fmtInt(shaded.toInt())} وتمثل ٣⁄٤ من الكل، فما مساحة الكل؟',
      explanation: 'الكل = المظلل × ٤ ÷ ٣.',
      choices: <_Choice>[
        _Choice(_fmtInt(total), 'OK'),
        _Choice(_fmtInt(((3 * shaded) / 4).toInt()), 'خ_طرح_التظليل_عكس'),
        _Choice(_fmtInt((shaded / 3).toInt()), 'خ_ربع_ونصف_وسدس_خطأ'),
        _Choice(_fmtInt((shaded * 3).toInt()), 'خ_ربع_ونصف_وسدس_خطأ'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _tA7ThreePerimeter(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final n = _intRange(rr, 2, 12);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'n': n},
        'circle_three_tangent',
        const <String, Object?>{'r': 80},
        'ثلاث دوائر متماسة',
      ),
      prompt:
          'في نمط ٣ دوائر متساوية متماسة ونصف القطر = ${_fmtInt(n)}، ما محيط المنطقة المظللة؟',
      explanation: 'قاعدة ٣ دوائر للمحيط المظلل: ط × نق.',
      choices: <_Choice>[
        _Choice(_fmtTermPi(n), 'OK'),
        _Choice(_fmtTermPi(2 * n), 'خ_قاعدة_٣_دوائر_خطأ'),
        _Choice(_fmtTermPi(3 * n), 'خ_قاعدة_٣_دوائر_خطأ'),
        _Choice(_fmtTermPi(4 * n), 'خ_قاعدة_٤_دوائر_خطأ'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _tA7ThreeArea(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final n = _intRange(rr, 2, 10);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'n': n},
        'circle_three_tangent',
        const <String, Object?>{'r': 80},
        'ثلاث دوائر ومثلث مركزي',
      ),
      prompt:
          'في ٣ دوائر متماسة بنصف قطر ${_fmtInt(n)}، ما صيغة مساحة المنطقة المظللة؟',
      explanation: 'القاعدة: نق²(√٣ − ط÷٢).',
      choices: <_Choice>[
        _Choice('${_fmtInt(n * n)}(√٣−ط÷٢)', 'OK'),
        _Choice('${_fmtInt(n * n)}(ط÷٢−√٣)', 'خ_قاعدة_٣_دوائر_خطأ'),
        _Choice('${_fmtInt(n * n)}(٤−ط)', 'خ_قاعدة_٤_دوائر_خطأ'),
        _Choice('${_fmtInt(n * n)}(٢ط−٤)', 'خ_قاعدة_٤_دوائر_خطأ'),
      ],
      difficulty: 9,
    );
  }

  FoundationGeneratedItem _tA7FourPattern(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final n = _intRange(rr, 2, 10);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'n': n},
        'circle_four_tangent',
        const <String, Object?>{'r': 80},
        'أربع دوائر متماسة',
      ),
      prompt: 'في نمط ٤ دوائر متساوية بنصف قطر ${_fmtInt(n)}، أي زوج صيغ صحيح؟',
      explanation: 'المحيط المظلل = ٢ط نق، والمساحة = نق²(٤−ط).',
      choices: <_Choice>[
        _Choice(
          'المحيط ${_fmtTermPi(2 * n)} والمساحة ${_fmtInt(n * n)}(٤−ط)',
          'OK',
        ),
        _Choice(
          'المحيط ${_fmtTermPi(n)} والمساحة ${_fmtInt(n * n)}(√٣−ط÷٢)',
          'خ_قاعدة_٤_دوائر_خطأ',
        ),
        _Choice(
          'المحيط ${_fmtTermPi(4 * n)} والمساحة ${_fmtInt(n * n)}(٤−ط)',
          'خ_قاعدة_٤_دوائر_خطأ',
        ),
        _Choice(
          'المحيط ${_fmtTermPi(2 * n)} والمساحة ${_fmtInt(n * n)}(ط−٤)',
          'خ_قاعدة_٤_دوائر_خطأ',
        ),
      ],
      difficulty: 9,
    );
  }

  FoundationGeneratedItem _tA7Rose(
    FoundationGenerationContext ctx,
    _Mulberry32 rr,
    String tid,
  ) {
    final r = _intRange(rr, 2, 9);
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        <String, Object?>{'r': r},
        'circle_rose',
        const <String, Object?>{'r': 70},
        'شكل الوردة',
      ),
      prompt: 'في شكل الوردة ونصف قطر الدائرة ${_fmtInt(r)}، ما صيغة المساحة؟',
      explanation: 'الوردة = ٢×مساحة دائرة − مساحة مربع القطر فيه يساوي ٢نق.',
      choices: <_Choice>[
        _Choice('٢×${_fmtSquarePi(r * r)}−${_fmtInt(4 * r * r)}', 'OK'),
        _Choice(
          '${_fmtInt(4 * r * r)}−٢×${_fmtSquarePi(r * r)}',
          'خ_الوردة_معكوسة',
        ),
        _Choice(
          '٢×${_fmtSquarePi(r * r)}+${_fmtInt(4 * r * r)}',
          'خ_الوردة_معكوسة',
        ),
        _Choice(
          '${_fmtSquarePi(r * r)}−${_fmtInt(4 * r * r)}',
          'خ_الوردة_معكوسة',
        ),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _tA8Area314(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'a': 314},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'دائرة واختصار المساحة',
      ),
      prompt: 'اختصار مشهور: إذا المساحة ٣١٤ عند ط=٣٫١٤، فما نصف القطر؟',
      explanation: 'نق² = ١٠٠ إذن نق = ١٠.',
      choices: const <_Choice>[
        _Choice('١٠', 'OK'),
        _Choice('١', 'خ_نصف_القطر_بدل_القطر'),
        _Choice('١٠٠', 'خ_نسيان_تربيع_نق'),
        _Choice('٣١٫٤', 'خ_تعويض_ط_غير_مناسب'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA8Area314Small(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'a': 3.14},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'دائرة واختصار صغير',
      ),
      prompt: 'إذا المساحة ٣٫١٤ عند ط=٣٫١٤، فما نصف القطر؟',
      explanation: 'نق² = ١ لذا نق = ١.',
      choices: const <_Choice>[
        _Choice('١', 'OK'),
        _Choice('٢', 'خ_القطر_بدل_نصف_القطر'),
        _Choice('٣٫١٤', 'خ_استخدم_محيط_بدل_مساحة'),
        _Choice('٠٫٥', 'خ_نصف_القطر_بدل_القطر'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem _tA8Perimeter628(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'p': 62.8},
        'circle_diameter_radius',
        const <String, Object?>{'r': 70},
        'اختصار محيط',
      ),
      prompt: 'إذا المحيط ٦٢٫٨ عند ط=٣٫١٤، فما نصف القطر؟',
      explanation: 'نق = المحيط ÷ (٢×٣٫١٤) = ١٠.',
      choices: const <_Choice>[
        _Choice('١٠', 'OK'),
        _Choice('٢٠', 'خ_نسيان_عامل_٢_في_المحيط'),
        _Choice('٥', 'خ_نصف_القطر_بدل_القطر'),
        _Choice('١', 'خ_تعويض_ط_غير_مناسب'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _tA8NoMixing(
    FoundationGenerationContext ctx,
    String tid,
  ) {
    return _buildItem(
      ctx: ctx,
      templateId: tid,
      params: _withDiagram(
        const <String, Object?>{'k': 1},
        'circle_basic_radius',
        const <String, Object?>{'r': 70},
        'تحذير من خلط الاختصارات',
      ),
      prompt: 'أي عبارة صحيحة بخصوص الاختصارات المشهورة في الدائرة؟',
      explanation: 'الاختصار لا يستعمل إلا عند تطابق نفس الصيغة والمعطيات.',
      choices: const <_Choice>[
        _Choice('لا نعمم الاختصار خارج حالته', 'OK'),
        _Choice('أي اختصار يصلح لكل مسائل الدائرة', 'خ_تعويض_ط_غير_مناسب'),
        _Choice(
          'يمكن استبدال المساحة بالمحيط في الاختصار',
          'خ_استخدم_محيط_بدل_مساحة',
        ),
        _Choice('تجاهل عامل ٢ لا يغير النتيجة', 'خ_نسيان_عامل_٢_في_المحيط'),
      ],
      difficulty: 4,
    );
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserCircleGeometryReplayJsonByKey[key];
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
    'axis_circle_pi_choice': <String>[
      'a1_keep_pi_area',
      'a1_decimal_314',
      'a1_fraction_22_7',
      'a1_decision_symbolic',
    ],
    'axis_circle_area_perimeter_conversion': <String>[
      'a2_area_from_r',
      'a2_perimeter_from_d',
      'a2_radius_from_area_shortcut',
      'a2_diameter_from_perimeter',
    ],
    'axis_circle_sector_angles': <String>[
      'a3_sector_quarter',
      'a3_sector_sixth',
      'a3_sector_eighth',
      'a3_straight_line_135',
    ],
    'axis_circle_inside_shapes': <String>[
      'a4_semicircle_triangle_right',
      'a4_inscribed_square_diag',
      'a4_rect_diag_diameter',
      'a4_hexagon_side_radius',
    ],
    'axis_circle_tangent_angles': <String>[
      'a5_tangent_perpendicular',
      'a5_tangent_helper_complement',
      'a5_straight_135',
      'a5_radius_from_diameter',
    ],
    'axis_circle_composite_shading': <String>[
      'a6_square_minus_circle',
      'a6_quarter_minus_triangle',
      'a6_semi_minus_triangle',
      'a6_inverse_three_quarter',
    ],
    'axis_circle_tangent_patterns': <String>[
      'a7_three_circles_perimeter',
      'a7_three_circles_area',
      'a7_four_circles_rules',
      'a7_rose_formula',
    ],
    'axis_circle_shortcuts': <String>[
      'a8_area_314_radius_10',
      'a8_area_3_14_radius_1',
      'a8_perimeter_62_8_radius_10',
      'a8_shortcut_no_mix',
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

  String _fmtTermPi(int n) => n == 1 ? 'ط' : '${_fmtInt(n)}ط';

  String _fmtSquarePi(int n) => '${_fmtInt(n)}ط';

  String _fmtFractionAr(int n, int d) =>
      '${_toArabicDigits(n)}⁄${_toArabicDigits(d)}';

  String _fmtDecimalAr(num value, [int dp = 2]) {
    final scale = math.pow(10, dp);
    final rounded = ((value * scale).round()) / scale;
    final sign = rounded < 0 ? '−' : '';
    final fixed = rounded.abs().toStringAsFixed(dp);
    final parts = fixed.split('.');
    final whole = parts[0];
    final fracRaw = parts.length > 1 ? parts[1] : '';
    final frac = fracRaw.replaceFirst(RegExp(r'0+$'), '');
    if (frac.isEmpty) return '$sign${_toArabicDigits(whole)}';
    return '$sign${_toArabicDigits(whole)}٫${_toArabicDigits(frac)}';
  }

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
