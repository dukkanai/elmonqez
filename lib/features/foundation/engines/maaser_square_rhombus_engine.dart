import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_square_rhombus_replay.dart';

class MaaserSquareRhombusEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserSquareRhombus';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    return switch (context.axisId) {
      'axis_sq_area_side' => _sqAreaSide(context),
      'axis_sq_perimeter_inverse' => _sqPerimeterInverse(context, rng),
      'axis_sq_area_diagonal' => _sqAreaDiagonal(context, rng),
      'axis_sq_diagonal_props_angles' => _sqDiagonalPropsAngles(context, rng),
      'axis_sq_vs_rhombus' => _sqVsRhombus(context, rng),
      'axis_equal_diagonal_risk' => _equalDiagonalRisk(context, rng),
      'axis_composite_squares_perimeter_area' => _compositeSquares(
        context,
        rng,
      ),
      'axis_shading_and_triangle_rules' => _shadingAndTriangleRules(
        context,
        rng,
      ),
      'axis_units_tiling' => _unitsTiling(context, rng),
      'axis_rhombus_core' => _rhombusCore(context, rng),
      'axis_parallelogram_core' => _parallelogramCore(context, rng),
      'axis_trapezoid_core' => _trapezoidCore(context, rng),
      'axis_kite_core' => _kiteCore(context, rng),
      'axis_shaded_areas_core' => _shadedAreasCore(context, rng),
      _ => _sqAreaSide(context),
    };
  }

  FoundationGeneratedItem _sqAreaSide(FoundationGenerationContext context) {
    const templateKeys = <String>[
      'sq_area_from_side',
      'sq_area_chain',
      'sq_area_compare',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final side = _rngIntRange(rng, 4, 14);
    final area = side * side;
    return _buildSeededItem(
      context: context,
      // In Foundation this axis always emits the same template_id while rotating RNG key.
      templateId: 'sq_area_from_side',
      params: <String, Object?>{
        'side': side,
        'area': _jsonNumber(area),
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_basic',
          'w': 320,
          'h': 220,
          'scale': 1,
          'points': <Map<String, Object?>>[
            <String, Object?>{'name_ar': 'أ', 'x': 80, 'y': 40},
            <String, Object?>{'name_ar': 'ب', 'x': 200, 'y': 40},
            <String, Object?>{'name_ar': 'ج', 'x': 200, 'y': 160},
            <String, Object?>{'name_ar': 'د', 'x': 80, 'y': 160},
          ],
          'squares': <Map<String, Object?>>[
            <String, Object?>{'x': 80, 'y': 40, 'size': 120},
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{
              'text_ar': 'س=${_fmtIntAr(side)}',
              'x': 140,
              'y': 26,
            },
          ],
        },
        'diagram_spec_alt_ar': 'مربع ضلعه معلوم',
      },
      promptAr: 'مربع طول ضلعه ${_fmtIntAr(side)}. ما مساحته؟',
      explanationAr: 'المساحة = الضلع × الضلع.',
      choices: <_Choice>[
        _Choice(label: _fmtIntAr(area), tag: 'OK'),
        _Choice(label: _fmtIntAr(4 * side), tag: 'خ_اعتبر_المساحة_٤س'),
        _Choice(label: _fmtIntAr(side), tag: 'خ_نسي_تربيع_الضلع'),
        _Choice(label: _fmtIntAr(2 * side), tag: 'خ_خلط_مساحة_ومحيط'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _buildSeededItem({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required String explanationAr,
    required List<_Choice> choices,
    required int difficulty,
  }) {
    final unique = _uniqueChoiceLabels(choices);
    final shuffleRng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
        'shuffle',
      ]),
    );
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

  List<_Choice> _uniqueChoiceLabels(List<_Choice> raw) {
    final seen = <String>{};
    final out = <_Choice>[];
    for (final c in raw) {
      var label = c.label;
      var tries = 1;
      while (seen.contains(label)) {
        label = '${c.label} ${_toArabicDigits(tries)}';
        tries += 1;
      }
      seen.add(label);
      out.add(_Choice(label: label, tag: c.tag));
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

  String _fmtIntAr(int n) {
    final sign = n < 0 ? '−' : '';
    final grouped = n.abs().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(grouped)}';
  }

  String _toArabicDigits(Object value) {
    final s = '$value';
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        out.write(String.fromCharCode(0x0660 + (code - 48)));
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  num _jsonNumber(num value) {
    final d = value.toDouble();
    if (d == d.truncateToDouble()) {
      return d.toInt();
    }
    return d;
  }

  String _promptWithSafeDiversity(
    FoundationGenerationContext context,
    String base,
    List<String> variants,
  ) {
    // Keep strict golden-vector parity for production parity seeds.
    if (context.seed >= 100000 || variants.isEmpty) return base;
    final idx =
        _rngHashInt(<Object>[context.axisId, context.seed, context.stepIndex]) %
        (variants.length + 1);
    return idx == 0 ? base : variants[idx - 1];
  }

  FoundationGeneratedItem _sqPerimeterInverse(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    const templateKeys = <String>[
      'sq_perimeter_inverse',
      'sq_perimeter_area_chain',
      'sq_perimeter_speed',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final side = _rngIntRange(rng, 5, 12);
    final p = 4 * side;
    return _buildSeededItem(
      context: context,
      templateId: 'sq_perimeter_inverse',
      params: <String, Object?>{
        'side': side,
        'perimeter': p,
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_basic',
          'w': 320,
          'h': 220,
          'scale': 1,
          'points': <Map<String, Object?>>[
            <String, Object?>{'name_ar': 'أ', 'x': 80, 'y': 40},
            <String, Object?>{'name_ar': 'ب', 'x': 200, 'y': 40},
            <String, Object?>{'name_ar': 'ج', 'x': 200, 'y': 160},
            <String, Object?>{'name_ar': 'د', 'x': 80, 'y': 160},
          ],
          'squares': <Map<String, Object?>>[
            <String, Object?>{'x': 80, 'y': 40, 'size': 120},
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{
              'text_ar': 'س=${_fmtIntAr(side)}',
              'x': 140,
              'y': 26,
            },
          ],
        },
        'diagram_spec_alt_ar': 'مربع مع محيط',
      },
      promptAr: 'محيط مربع يساوي ${_fmtIntAr(p)}. ما طول الضلع؟',
      explanationAr: 'الضلع = المحيط ÷ أربعة.',
      choices: <_Choice>[
        _Choice(label: _fmtIntAr(side), tag: 'OK'),
        _Choice(label: _fmtIntAr(p), tag: 'خ_اعتبر_المحيط_س²'),
        _Choice(label: _fmtIntAr((p / 2).toInt()), tag: 'خ_خلط_مساحة_ومحيط'),
        _Choice(
          label: _fmtIntAr((p / 4 + 1).toInt()),
          tag: 'خ_المعطيات_غير_كافية',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _sqAreaDiagonal(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    const templateKeys = <String>[
      'sq_area_from_diagonal',
      'sq_area_diagonal_variant',
      'sq_area_diagonal_chain',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final d = _rngIntRange(rng, 6, 18);
    final area = (d * d) / 2;
    return _buildSeededItem(
      context: context,
      templateId: 'sq_area_from_diagonal',
      params: <String, Object?>{
        'd': d,
        'area': _jsonNumber(area),
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_diagonal',
          'w': 320,
          'h': 220,
          'scale': 1,
          'points': <Map<String, Object?>>[
            <String, Object?>{'name_ar': 'أ', 'x': 90, 'y': 40},
            <String, Object?>{'name_ar': 'ب', 'x': 210, 'y': 40},
            <String, Object?>{'name_ar': 'ج', 'x': 210, 'y': 160},
            <String, Object?>{'name_ar': 'د', 'x': 90, 'y': 160},
            <String, Object?>{'name_ar': 'م', 'x': 150, 'y': 100},
          ],
          'squares': <Map<String, Object?>>[
            <String, Object?>{'x': 90, 'y': 40, 'size': 120},
          ],
          'lines': <Map<String, Object?>>[
            <String, Object?>{
              'x1': 90,
              'y1': 40,
              'x2': 210,
              'y2': 160,
              'kind': 'diagonal',
            },
            <String, Object?>{
              'x1': 210,
              'y1': 40,
              'x2': 90,
              'y2': 160,
              'kind': 'diagonal',
            },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{
              'text_ar': 'ق=${_fmtIntAr(d)}',
              'x': 250,
              'y': 100,
            },
          ],
        },
        'diagram_spec_alt_ar': 'مربع مع قطر',
      },
      promptAr: 'قطر مربع يساوي ${_fmtIntAr(d)}. ما مساحته؟',
      explanationAr: 'مساحة المربع = نصف (القطر تربيع).',
      choices: <_Choice>[
        _Choice(label: _fmtIntAr(area.toInt()), tag: 'OK'),
        _Choice(label: _fmtIntAr(d * d), tag: 'خ_نسي_نصف_قطر_تربيع'),
        _Choice(label: _fmtIntAr((d / 2).toInt()), tag: 'خ_استخدم_قطر_بدل_ضلع'),
        _Choice(label: _fmtIntAr(d * 4), tag: 'خ_خلط_مساحة_ومحيط'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _sqDiagonalPropsAngles(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    return _buildSeededItem(
      context: context,
      templateId: 'sq_diagonal_angle',
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_diagonal',
          'w': 320,
          'h': 220,
          'scale': 1,
          'points': <Map<String, Object?>>[
            <String, Object?>{'name_ar': 'أ', 'x': 90, 'y': 40},
            <String, Object?>{'name_ar': 'ب', 'x': 210, 'y': 40},
            <String, Object?>{'name_ar': 'ج', 'x': 210, 'y': 160},
            <String, Object?>{'name_ar': 'د', 'x': 90, 'y': 160},
            <String, Object?>{'name_ar': 'م', 'x': 150, 'y': 100},
          ],
          'squares': <Map<String, Object?>>[
            <String, Object?>{'x': 90, 'y': 40, 'size': 120},
          ],
          'lines': <Map<String, Object?>>[
            <String, Object?>{
              'x1': 90,
              'y1': 40,
              'x2': 210,
              'y2': 160,
              'kind': 'diagonal',
            },
            <String, Object?>{
              'x1': 210,
              'y1': 40,
              'x2': 90,
              'y2': 160,
              'kind': 'diagonal',
            },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{
              'text_ar': 'ق=${_fmtIntAr(10)}',
              'x': 250,
              'y': 100,
            },
          ],
        },
        'diagram_spec_alt_ar': 'مربع وقطراه',
      },
      promptAr: _promptWithSafeDiversity(
        context,
        'في المربع، إذا انقسمت زاوية الركن بواسطة القطر فكم قياس كل جزء؟',
        const <String>[
          'في مربع مع قطر، كم قياس كل جزء من زاوية الركن بعد التنصيف؟',
          'عند تنصيف زاوية ركن المربع بالقطر، ما قياس كل جزء؟',
        ],
      ),
      explanationAr: 'القطر ينصف زاوية الركن القائمة.',
      choices: const <_Choice>[
        _Choice(label: '٤٥', tag: 'OK'),
        _Choice(label: '٩٠', tag: 'خ_نسي_٤٥_من_تنصيف_٩٠'),
        _Choice(label: '٣٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(label: '٦٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _sqVsRhombus(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    return _buildSeededItem(
      context: context,
      templateId: 'sq_vs_rhombus_rule',
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_rhombus_compare',
          'w': 320,
          'h': 220,
          'scale': 1,
          'points': <Map<String, Object?>>[
            <String, Object?>{'name_ar': 'أ', 'x': 70, 'y': 70},
            <String, Object?>{'name_ar': 'ب', 'x': 140, 'y': 40},
            <String, Object?>{'name_ar': 'ج', 'x': 230, 'y': 80},
            <String, Object?>{'name_ar': 'د', 'x': 160, 'y': 110},
          ],
          'lines': <Map<String, Object?>>[
            <String, Object?>{
              'x1': 70,
              'y1': 70,
              'x2': 140,
              'y2': 40,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 140,
              'y1': 40,
              'x2': 230,
              'y2': 80,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 230,
              'y1': 80,
              'x2': 160,
              'y2': 110,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 160,
              'y1': 110,
              'x2': 70,
              'y2': 70,
              'kind': 'edge',
            },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{'text_ar': 'أضلاع متساوية', 'x': 160, 'y': 26},
          ],
        },
        'diagram_spec_alt_ar': 'معين بأضلاع متساوية',
      },
      promptAr:
          _promptWithSafeDiversity(context, 'أي عبارة صحيحة؟', const <String>[
            'اختر العبارة الصحيحة حول علاقة المربع والمعين.',
            'ما الحكم الصحيح في مقارنة خصائص المربع والمعين؟',
          ]),
      explanationAr: 'تساوي الأضلاع وحده لا يكفي لإثبات مربع.',
      choices: const <_Choice>[
        _Choice(label: 'كل مربع معين وليس كل معين مربعا', tag: 'OK'),
        _Choice(
          label: 'كل معين مربع دائما',
          tag: 'خ_حكم_مربع_من_تساوي_الأضلاع_فقط',
        ),
        _Choice(
          label: 'تعامد القطرين وحده يكفي لإثبات مربع',
          tag: 'خ_حكم_مربع_من_تعامد_الأقطار_فقط',
        ),
        _Choice(label: 'لا توجد علاقة بينهما', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _equalDiagonalRisk(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final useCircle =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'risk']) % 2 == 0;
    final prompt = useCircle
        ? 'لنفس القطر، أيهما أكبر مساحة؟ الدائرة أم المربع؟'
        : 'لنفس القطر، أيهما أكبر مساحة؟ المربع أم المستطيل غير المربع؟';
    final ok = useCircle ? 'الدائرة أكبر مساحة' : 'المربع أكبر مساحة';
    final wrong1 = useCircle ? 'المربع أكبر مساحة' : 'المستطيل أكبر مساحة';
    final wrongTag1 = useCircle
        ? 'خ_عكس_قاعدة_دائرة_مربع_نفس_قطر'
        : 'خ_عكس_قاعدة_مربع_مستطيل_نفس_قطر';
    final diagramSpec = useCircle
        ? <String, Object?>{
            'diagram_id': 'circle_vs_sq_diag',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': <Map<String, Object?>>[
              <String, Object?>{'x': 70, 'y': 50, 'size': 120},
            ],
            'lines': <Map<String, Object?>>[
              <String, Object?>{
                'x1': 70,
                'y1': 50,
                'x2': 190,
                'y2': 170,
                'kind': 'diagonal',
              },
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{'text_ar': 'قطر مشترك', 'x': 220, 'y': 46},
              <String, Object?>{'text_ar': 'دائرة', 'x': 250, 'y': 110},
              <String, Object?>{'text_ar': 'مربع', 'x': 130, 'y': 186},
            ],
          }
        : <String, Object?>{
            'diagram_id': 'rect_vs_sq_diag',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': <Map<String, Object?>>[
              <String, Object?>{'x': 65, 'y': 50, 'size': 110},
            ],
            'lines': <Map<String, Object?>>[
              <String, Object?>{
                'x1': 65,
                'y1': 50,
                'x2': 175,
                'y2': 160,
                'kind': 'diagonal',
              },
              <String, Object?>{
                'x1': 210,
                'y1': 70,
                'x2': 290,
                'y2': 70,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 290,
                'y1': 70,
                'x2': 290,
                'y2': 150,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 290,
                'y1': 150,
                'x2': 210,
                'y2': 150,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 210,
                'y1': 150,
                'x2': 210,
                'y2': 70,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 210,
                'y1': 70,
                'x2': 290,
                'y2': 150,
                'kind': 'diagonal',
              },
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{'text_ar': 'مربع', 'x': 120, 'y': 186},
              <String, Object?>{'text_ar': 'مستطيل', 'x': 250, 'y': 186},
              <String, Object?>{'text_ar': 'قطر متساو', 'x': 182, 'y': 34},
            ],
          };
    return _buildSeededItem(
      context: context,
      templateId: 'equal_diagonal_risk',
      params: <String, Object?>{
        'useCircle': useCircle ? 1 : 0,
        'diagram_spec': diagramSpec,
        'diagram_spec_alt_ar': useCircle
            ? 'مقارنة دائرة ومربع لنفس القطر'
            : 'مقارنة مربع ومستطيل لنفس القطر',
      },
      promptAr: prompt,
      explanationAr: useCircle
          ? 'حسب درس المقارنة: الدائرة أكبر من المربع عند نفس القطر.'
          : 'حسب درس المقارنة: المربع أكبر من المستطيل غير المربع عند نفس القطر.',
      choices: <_Choice>[
        _Choice(label: ok, tag: 'OK'),
        _Choice(label: wrong1, tag: wrongTag1),
        const _Choice(label: 'متساويتان', tag: 'خ_المعطيات_غير_كافية'),
        const _Choice(label: 'لا يمكن الحكم', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _compositeSquares(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final row =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'row']) % 2 == 0;
    if (row) {
      const count = 5;
      const perimeter = 2 * (count + 1);
      return _buildSeededItem(
        context: context,
        templateId: 'composite_row_perimeter',
        params: <String, Object?>{
          'count': count,
          'perimeter': perimeter,
          'diagram_spec': <String, Object?>{
            'diagram_id': 'sq_grid',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': List.generate(
              count,
              (i) => <String, Object?>{'x': 50 + i * 30, 'y': 95, 'size': 30},
            ),
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{'text_ar': 'صف مربعات', 'x': 130, 'y': 70},
            ],
          },
          'diagram_spec_alt_ar': 'صف من مربعات وحدة',
        },
        promptAr: 'صف مكو ن من ٥ مربعات وحدة متلاصقة. ما المحيط الخارجي؟',
        explanationAr: 'المحيط الخارجي لصف طوله ن يساوي ٢(ن+١).',
        choices: const <_Choice>[
          _Choice(label: '١٢', tag: 'OK'),
          _Choice(label: '٢٠', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '١٠', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '١٥', tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'composite_3x3_area',
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_grid',
          'w': 320,
          'h': 220,
          'scale': 1,
          'squares': <Map<String, Object?>>[
            for (var r = 0; r < 3; r++)
              for (var c = 0; c < 3; c++)
                <String, Object?>{
                  'x': 80 + c * 26,
                  'y': 50 + r * 26,
                  'size': 26,
                  'shaded': r == 1 && c == 1,
                },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{'text_ar': '٣×٣', 'x': 140, 'y': 30},
          ],
        },
        'diagram_spec_alt_ar': 'شبكة ثلاثة في ثلاثة من مربعات',
      },
      promptAr: 'شكل ٣×٣ من مربعات وحدة. كم عدد المربعات الصغيرة؟',
      explanationAr: 'العدد = ٩ مربعات وحدة.',
      choices: const <_Choice>[
        _Choice(label: '٩', tag: 'OK'),
        _Choice(label: '٦', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        _Choice(label: '١٢', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        _Choice(label: '٣', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _shadingAndTriangleRules(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    return _buildSeededItem(
      context: context,
      templateId: 'triangle_half_condition',
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_shaded',
          'w': 320,
          'h': 220,
          'scale': 1,
          'squares': <Map<String, Object?>>[
            <String, Object?>{'x': 80, 'y': 50, 'size': 120, 'shaded': true},
          ],
          'lines': <Map<String, Object?>>[
            <String, Object?>{
              'x1': 80,
              'y1': 170,
              'x2': 200,
              'y2': 50,
              'kind': 'diagonal',
            },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{'text_ar': 'قاعدة مشتركة', 'x': 140, 'y': 186},
            <String, Object?>{'text_ar': 'ارتفاع مشترك', 'x': 235, 'y': 110},
          ],
        },
        'diagram_spec_alt_ar': 'مربع مع مثلث داخلي',
      },
      promptAr: _promptWithSafeDiversity(
        context,
        'متى تكون مساحة مثلث داخل المربع نصف مساحة المربع؟',
        const <String>[
          'في أي حالة تكون مساحة مثلث داخل مربع مساوية لنصف مساحة المربع؟',
          'ما الشرط الذي يجعل مثلثا داخل المربع يساوي نصف مساحته؟',
        ],
      ),
      explanationAr: 'يجب تحقق نفس القاعدة ونفس الارتفاع.',
      choices: const <_Choice>[
        _Choice(label: 'عند نفس القاعدة ونفس الارتفاع', tag: 'OK'),
        _Choice(
          label: 'دائما لأي مثلث داخلي',
          tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق',
        ),
        _Choice(
          label: 'يكفي تساوي الأضلاع',
          tag: 'خ_حكم_مربع_من_تساوي_الأضلاع_فقط',
        ),
        _Choice(
          label: 'يكفي تعامد ضلعين',
          tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _unitsTiling(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    const roomAreaCm = 200 * 300;
    const tileAreaCm = 25 * 25;
    const count = roomAreaCm / tileAreaCm;
    return _buildSeededItem(
      context: context,
      templateId: 'units_tiling_room',
      params: <String, Object?>{
        'roomAreaCm': roomAreaCm,
        'tileAreaCm': tileAreaCm,
        'count': _jsonNumber(count),
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_tiling',
          'w': 320,
          'h': 220,
          'scale': 1,
          'lines': <Map<String, Object?>>[
            <String, Object?>{
              'x1': 50,
              'y1': 50,
              'x2': 290,
              'y2': 50,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 290,
              'y1': 50,
              'x2': 290,
              'y2': 170,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 290,
              'y1': 170,
              'x2': 50,
              'y2': 170,
              'kind': 'edge',
            },
            <String, Object?>{
              'x1': 50,
              'y1': 170,
              'x2': 50,
              'y2': 50,
              'kind': 'edge',
            },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{'text_ar': '٢م×٣م', 'x': 170, 'y': 35},
            <String, Object?>{'text_ar': '٢٥سم', 'x': 170, 'y': 186},
          ],
        },
        'diagram_spec_alt_ar': 'غرفة مع بلاط مربع',
      },
      promptAr: _promptWithSafeDiversity(
        context,
        'غرفة ٢م × ٣م وبلاط مربع ضلع كل بلاطة ٢٥سم. كم بلاطة نحتاج؟',
        const <String>[
          'كم بلاطة مربعة ضلعها ٢٥سم نحتاج لتغطية غرفة ٢م × ٣م؟',
          'لغرفة أبعادها ٢م × ٣م وبلاط ٢٥سم، احسب عدد البلاطات المطلوبة.',
        ],
      ),
      explanationAr: 'نحوّل إلى سم ثم نقسم مساحة الغرفة على مساحة البلاطة.',
      choices: const <_Choice>[
        _Choice(label: '٩٦', tag: 'OK'),
        _Choice(label: '٢٤', tag: 'خ_عدم_توحيد_الوحدات'),
        _Choice(label: '٤٨', tag: 'خ_عدم_توحيد_الوحدات'),
        _Choice(label: '١٢٠', tag: 'خ_خلط_مساحة_ومحيط'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _rhombusCore(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final mode =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'rh']) % 3;
    const templateKeys = <String>[
      'rhombus_area_diagonals',
      'rhombus_perimeter',
      'rhombus_angles_adjacent',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    Map<String, Object?> rhombusSpec(int d1, int d2) {
      return <String, Object?>{
        'diagram_id': 'rhombus_diagonals',
        'w': 320,
        'h': 220,
        'scale': 1,
        'points': <Map<String, Object?>>[
          <String, Object?>{'name_ar': 'أ', 'x': 80, 'y': 110},
          <String, Object?>{'name_ar': 'ب', 'x': 160, 'y': 50},
          <String, Object?>{'name_ar': 'ج', 'x': 240, 'y': 110},
          <String, Object?>{'name_ar': 'د', 'x': 160, 'y': 170},
          <String, Object?>{'name_ar': 'م', 'x': 160, 'y': 110},
        ],
        'lines': <Map<String, Object?>>[
          <String, Object?>{
            'x1': 80,
            'y1': 110,
            'x2': 160,
            'y2': 50,
            'kind': 'edge',
          },
          <String, Object?>{
            'x1': 160,
            'y1': 50,
            'x2': 240,
            'y2': 110,
            'kind': 'edge',
          },
          <String, Object?>{
            'x1': 240,
            'y1': 110,
            'x2': 160,
            'y2': 170,
            'kind': 'edge',
          },
          <String, Object?>{
            'x1': 160,
            'y1': 170,
            'x2': 80,
            'y2': 110,
            'kind': 'edge',
          },
          <String, Object?>{
            'x1': 80,
            'y1': 110,
            'x2': 240,
            'y2': 110,
            'kind': 'diagonal',
          },
          <String, Object?>{
            'x1': 160,
            'y1': 50,
            'x2': 160,
            'y2': 170,
            'kind': 'diagonal',
          },
        ],
        'angle_marks': <Map<String, Object?>>[
          <String, Object?>{'x': 160, 'y': 110, 'kind': 'right'},
        ],
        'text_labels': <Map<String, Object?>>[
          <String, Object?>{
            'text_ar': 'ق١=${_fmtIntAr(d1)}',
            'x': 100,
            'y': 30,
          },
          <String, Object?>{
            'text_ar': 'ق٢=${_fmtIntAr(d2)}',
            'x': 230,
            'y': 30,
          },
        ],
      };
    }

    if (mode == 0) {
      final d1 = _rngIntRange(rng, 6, 14);
      final d2 = _rngIntRange(rng, 4, 12);
      final area = (d1 * d2) / 2;
      return _buildSeededItem(
        context: context,
        templateId: 'rhombus_area_diagonals',
        params: <String, Object?>{
          'd1': d1,
          'd2': d2,
          'area': _jsonNumber(area),
          'diagram_spec': rhombusSpec(d1, d2),
          'diagram_spec_alt_ar': 'معين مع قطرين',
        },
        promptAr:
            'في معين قطره الأول ${_fmtIntAr(d1)} والثاني ${_fmtIntAr(d2)}. ما المساحة؟',
        explanationAr: 'المساحة = نصف حاصل ضرب القطرين.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(area.toInt()), tag: 'OK'),
          _Choice(label: _fmtIntAr(d1 * d2), tag: 'خ_نسي_نصف_قطر_تربيع'),
          _Choice(label: _fmtIntAr(d1 + d2), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(
            label: _fmtIntAr(((d1 * d2) / 4).toInt()),
            tag: 'خ_استخدم_قطر_بدل_ضلع',
          ),
        ],
        difficulty: 7,
      );
    }
    if (mode == 1) {
      final s = _rngIntRange(rng, 5, 13);
      return _buildSeededItem(
        context: context,
        templateId: 'rhombus_perimeter',
        params: <String, Object?>{
          's': s,
          'p': 4 * s,
          'diagram_spec': rhombusSpec(8, 6),
          'diagram_spec_alt_ar': 'معين أضلاعه متساوية',
        },
        promptAr: 'طول ضلع معين يساوي ${_fmtIntAr(s)}. ما محيطه؟',
        explanationAr: 'محيط المعين = أربعة × الضلع.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(4 * s), tag: 'OK'),
          _Choice(label: _fmtIntAr(s * s), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(2 * s), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(s), tag: 'خ_استخدم_قطر_بدل_ضلع'),
        ],
        difficulty: 6,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'rhombus_angles_adjacent',
      params: <String, Object?>{
        'diagram_spec': rhombusSpec(10, 8),
        'diagram_spec_alt_ar': 'معين مع زاويتين متجاورتين',
      },
      promptAr: 'زاويتان متجاورتان في معين: الأولى ٧٠، فما الثانية؟',
      explanationAr: 'الزاويتان المتجاورتان في المعين متكاملتان.',
      choices: const <_Choice>[
        _Choice(label: '١١٠', tag: 'OK'),
        _Choice(label: '٧٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(label: '٩٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(label: '١٨٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _parallelogramCore(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final mode =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'par']) % 3;
    const templateKeys = <String>[
      'parallelogram_area_height',
      'parallelogram_perimeter',
      'parallelogram_angles',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final spec = <String, Object?>{
      'diagram_id': 'parallelogram_height',
      'w': 320,
      'h': 220,
      'scale': 1,
      'points': <Map<String, Object?>>[
        <String, Object?>{'name_ar': 'أ', 'x': 70, 'y': 150},
        <String, Object?>{'name_ar': 'ب', 'x': 230, 'y': 150},
        <String, Object?>{'name_ar': 'ج', 'x': 260, 'y': 80},
        <String, Object?>{'name_ar': 'د', 'x': 100, 'y': 80},
      ],
      'lines': <Map<String, Object?>>[
        <String, Object?>{
          'x1': 70,
          'y1': 150,
          'x2': 230,
          'y2': 150,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 230,
          'y1': 150,
          'x2': 260,
          'y2': 80,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 260,
          'y1': 80,
          'x2': 100,
          'y2': 80,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 100,
          'y1': 80,
          'x2': 70,
          'y2': 150,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 140,
          'y1': 80,
          'x2': 140,
          'y2': 150,
          'kind': 'helper',
        },
      ],
      'angle_marks': <Map<String, Object?>>[
        <String, Object?>{'x': 140, 'y': 150, 'kind': 'right'},
      ],
      'text_labels': <Map<String, Object?>>[
        <String, Object?>{'text_ar': 'ارتفاع', 'x': 156, 'y': 115},
      ],
    };
    if (mode == 0) {
      final b = _rngIntRange(rng, 7, 14);
      final h = _rngIntRange(rng, 3, 8);
      return _buildSeededItem(
        context: context,
        templateId: 'parallelogram_area_height',
        params: <String, Object?>{
          'b': b,
          'h': h,
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'متوازي أضلاع مع ارتفاع عمودي',
        },
        promptAr:
            'في متوازي أضلاع قاعدته ${_fmtIntAr(b)} وارتفاعه ${_fmtIntAr(h)}. ما المساحة؟',
        explanationAr: 'المساحة = القاعدة × الارتفاع العمودي.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(b * h), tag: 'OK'),
          _Choice(label: _fmtIntAr(2 * (b + h)), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(b + h), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(
            label: _fmtIntAr(((b * h) / 2).toInt()),
            tag: 'خ_نسي_نصف_قطر_تربيع',
          ),
        ],
        difficulty: 7,
      );
    }
    if (mode == 1) {
      final a = _rngIntRange(rng, 5, 11);
      final b = _rngIntRange(rng, 8, 14);
      return _buildSeededItem(
        context: context,
        templateId: 'parallelogram_perimeter',
        params: <String, Object?>{
          'a': a,
          'b': b,
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'متوازي أضلاع مع ضلعين معلومين',
        },
        promptAr:
            'في متوازي أضلاع طولا ضلعين متجاورين ${_fmtIntAr(a)} و${_fmtIntAr(b)}. ما المحيط؟',
        explanationAr: 'المحيط = اثنان × مجموع الضلعين.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(2 * (a + b)), tag: 'OK'),
          _Choice(label: _fmtIntAr(a + b), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(a * b), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(2 * a + b), tag: 'خ_استخدم_قطر_بدل_ضلع'),
        ],
        difficulty: 6,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'parallelogram_angles',
      params: <String, Object?>{
        'diagram_spec': spec,
        'diagram_spec_alt_ar': 'متوازي أضلاع بعلاقة زوايا',
      },
      promptAr: 'في متوازي أضلاع زاوية تساوي ٦٨. كم قياس الزاوية المجاورة؟',
      explanationAr: 'الزاويتان المتجاورتان في متوازي الأضلاع متكاملتان.',
      choices: const <_Choice>[
        _Choice(label: '١١٢', tag: 'OK'),
        _Choice(label: '٦٨', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(label: '٩٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(label: '١٨٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _trapezoidCore(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final mode =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'trap']) % 3;
    const templateKeys = <String>[
      'trapezoid_area_formula',
      'trapezoid_compare_equal_h',
      'trapezoid_perimeter_frame',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final b1 = _rngIntRange(rng, 6, 12);
    final b2 = _rngIntRange(rng, 10, 18);
    final h = _rngIntRange(rng, 3, 8);
    final spec = <String, Object?>{
      'diagram_id': 'trapezoid_basic',
      'w': 320,
      'h': 220,
      'scale': 1,
      'points': <Map<String, Object?>>[
        <String, Object?>{'name_ar': 'أ', 'x': 70, 'y': 160},
        <String, Object?>{'name_ar': 'ب', 'x': 250, 'y': 160},
        <String, Object?>{'name_ar': 'ج', 'x': 215, 'y': 80},
        <String, Object?>{'name_ar': 'د', 'x': 105, 'y': 80},
      ],
      'lines': <Map<String, Object?>>[
        <String, Object?>{
          'x1': 70,
          'y1': 160,
          'x2': 250,
          'y2': 160,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 250,
          'y1': 160,
          'x2': 215,
          'y2': 80,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 215,
          'y1': 80,
          'x2': 105,
          'y2': 80,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 105,
          'y1': 80,
          'x2': 70,
          'y2': 160,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 140,
          'y1': 80,
          'x2': 140,
          'y2': 160,
          'kind': 'helper',
        },
      ],
      'angle_marks': <Map<String, Object?>>[
        <String, Object?>{'x': 140, 'y': 160, 'kind': 'right'},
      ],
      'text_labels': <Map<String, Object?>>[
        <String, Object?>{'text_ar': 'ارتفاع', 'x': 158, 'y': 120},
      ],
    };
    if (mode == 0) {
      final area = ((b1 + b2) * h) / 2;
      return _buildSeededItem(
        context: context,
        templateId: 'trapezoid_area_formula',
        params: <String, Object?>{
          'b1': b1,
          'b2': b2,
          'h': h,
          'area': _jsonNumber(area),
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'شبه منحرف بقاعدتين وارتفاع',
        },
        promptAr:
            'في شبه منحرف قاعدتاه ${_fmtIntAr(b1)} و${_fmtIntAr(b2)} وارتفاعه ${_fmtIntAr(h)}. ما المساحة؟',
        explanationAr: 'المساحة = نصف مجموع القاعدتين × الارتفاع.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(area.toInt()), tag: 'OK'),
          _Choice(label: _fmtIntAr((b1 + b2) * h), tag: 'خ_نسي_نصف_قطر_تربيع'),
          _Choice(label: _fmtIntAr((b2 - b1) * h), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(b1 + b2 + h), tag: 'خ_خلط_مساحة_ومحيط'),
        ],
        difficulty: 8,
      );
    }
    if (mode == 1) {
      final a1 = ((b1 + b2) * h) / 2;
      final a2 = ((b1 + b2 + 2) * h) / 2;
      return _buildSeededItem(
        context: context,
        templateId: 'trapezoid_compare_equal_h',
        params: <String, Object?>{
          'b1': b1,
          'b2': b2,
          'h': h,
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'مقارنة مساحتين لنفس الارتفاع',
        },
        promptAr:
            'شبه منحرفان لهما نفس الارتفاع ${_fmtIntAr(h)}. الأول قاعدتاه ${_fmtIntAr(b1)} و${_fmtIntAr(b2)} والثاني قاعدتاه ${_fmtIntAr(b1 + 2)} و${_fmtIntAr(b2)}. أيهما أكبر مساحة؟',
        explanationAr: 'مع ثبات الارتفاع تتبع المساحة مجموع القاعدتين.',
        choices: <_Choice>[
          const _Choice(label: 'الثاني أكبر', tag: 'OK'),
          const _Choice(label: 'الأول أكبر', tag: 'خ_خلط_مساحة_ومحيط'),
          const _Choice(label: 'متساويان', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(
            label: 'فرق المساحة ${_fmtIntAr((a2 - a1).abs().toInt())}',
            tag: 'خ_المعطيات_غير_كافية',
          ),
        ],
        difficulty: 7,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'trapezoid_perimeter_frame',
      params: <String, Object?>{
        'diagram_spec': spec,
        'diagram_spec_alt_ar': 'شبه منحرف بإطار خارجي',
      },
      promptAr: 'عند سؤال محيط شبه منحرف مرسوم، ما الذي نعده؟',
      explanationAr: 'المحيط هو طول الإطار الخارجي فقط.',
      choices: const <_Choice>[
        _Choice(label: 'نجمع الأضلاع الخارجية فقط', tag: 'OK'),
        _Choice(
          label: 'نضيف خطوط الارتفاع الداخلية',
          tag: 'خ_عد_حواف_داخلية_ضمن_المحيط',
        ),
        _Choice(label: 'نستخدم قانون المساحة', tag: 'خ_خلط_مساحة_ومحيط'),
        _Choice(label: 'نحسب القاعدتين فقط', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _kiteCore(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final mode =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'kite']) % 3;
    const templateKeys = <String>[
      'kite_angles_sum',
      'kite_segments_bg',
      'kite_property_gate',
    ];
    final templateKey =
        templateKeys[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templateKeys.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateKey,
      ]),
    );
    final spec = <String, Object?>{
      'diagram_id': 'kite_basic',
      'w': 320,
      'h': 220,
      'scale': 1,
      'points': <Map<String, Object?>>[
        <String, Object?>{'name_ar': 'أ', 'x': 160, 'y': 40},
        <String, Object?>{'name_ar': 'ب', 'x': 230, 'y': 110},
        <String, Object?>{'name_ar': 'ج', 'x': 160, 'y': 175},
        <String, Object?>{'name_ar': 'د', 'x': 90, 'y': 110},
      ],
      'lines': <Map<String, Object?>>[
        <String, Object?>{
          'x1': 160,
          'y1': 40,
          'x2': 230,
          'y2': 110,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 230,
          'y1': 110,
          'x2': 160,
          'y2': 175,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 160,
          'y1': 175,
          'x2': 90,
          'y2': 110,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 90,
          'y1': 110,
          'x2': 160,
          'y2': 40,
          'kind': 'edge',
        },
        <String, Object?>{
          'x1': 160,
          'y1': 40,
          'x2': 160,
          'y2': 175,
          'kind': 'diagonal',
        },
        <String, Object?>{
          'x1': 90,
          'y1': 110,
          'x2': 230,
          'y2': 110,
          'kind': 'diagonal',
        },
      ],
      'angle_marks': <Map<String, Object?>>[
        <String, Object?>{'x': 160, 'y': 110, 'kind': 'right'},
      ],
      'text_labels': <Map<String, Object?>>[
        <String, Object?>{'text_ar': 'طائرة ورقية', 'x': 160, 'y': 20},
      ],
    };
    if (mode == 0) {
      return _buildSeededItem(
        context: context,
        templateId: 'kite_angles_sum',
        params: <String, Object?>{
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'طائرة ورقية مع زوايا',
        },
        promptAr:
            'في طائرة ورقية زاويتان معلومتان ٩٠ و٧٠، والزاويتان الأخريان متساويتان. ما قياس كل واحدة منهما؟',
        explanationAr: 'مجموع زوايا الرباعي ٣٦٠ ثم نقسم الباقي على اثنين.',
        choices: const <_Choice>[
          _Choice(label: '١٠٠', tag: 'OK'),
          _Choice(label: '٢٠٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
          _Choice(label: '٥٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
          _Choice(label: '٩٠', tag: 'خ_خلط_زاوية_بين_القطرين'),
        ],
        difficulty: 7,
      );
    }
    if (mode == 1) {
      final bg = _rngIntRange(rng, 5, 12);
      final eg = bg + 4;
      return _buildSeededItem(
        context: context,
        templateId: 'kite_segments_bg',
        params: <String, Object?>{
          'bg': bg,
          'eg': eg,
          'diagram_spec': spec,
          'diagram_spec_alt_ar': 'طائرة ورقية مع مقاطع على القطر',
        },
        promptAr:
            'على قطر الطائرة الورقية معطى ب ج = س+${_fmtIntAr(1)} و ج هـ = ${_fmtIntAr(eg)} وس = ${_fmtIntAr(bg - 1)}. كم ب ج؟',
        explanationAr: 'نعوض قيمة س ثم نحسب ب ج مباشرة.',
        choices: <_Choice>[
          _Choice(label: _fmtIntAr(bg), tag: 'OK'),
          _Choice(label: _fmtIntAr(eg), tag: 'خ_استخدم_قطر_بدل_ضلع'),
          _Choice(label: _fmtIntAr(bg + eg), tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: _fmtIntAr(bg - 1), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'kite_property_gate',
      params: <String, Object?>{
        'diagram_spec': spec,
        'diagram_spec_alt_ar': 'خصائص الطائرة الورقية',
      },
      promptAr: 'أي خاصية صحيحة في الطائرة الورقية حسب الرسم؟',
      explanationAr:
          'قطرا الطائرة الورقية متعامدان عادة وأحدهما ينصف الآخر في النماذج الدراسية الأساسية.',
      choices: const <_Choice>[
        _Choice(label: 'القطران متعامدان', tag: 'OK'),
        _Choice(label: 'كل الزوايا قائمة', tag: 'خ_خلط_زاوية_بين_القطرين'),
        _Choice(
          label: 'كل الأضلاع متساوية',
          tag: 'خ_حكم_مربع_من_تساوي_الأضلاع_فقط',
        ),
        _Choice(label: 'هي مربع دائما', tag: 'خ_حكم_مربع_من_تعامد_الأقطار_فقط'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _shadedAreasCore(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final mode =
        _rngHashInt(<Object>[context.seed, context.stepIndex, 'shaded']) % 5;
    if (mode == 0) {
      return _buildSeededItem(
        context: context,
        templateId: 'shaded_midpoint_square_ratio',
        params: <String, Object?>{
          'diagram_spec': <String, Object?>{
            'diagram_id': 'shaded_midpoint_square',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': <Map<String, Object?>>[
              <String, Object?>{'x': 80, 'y': 40, 'size': 140},
              <String, Object?>{'x': 115, 'y': 75, 'size': 70, 'shaded': true},
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{
                'text_ar': 'منتصفات الأضلاع',
                'x': 150,
                'y': 30,
              },
            ],
          },
          'diagram_spec_alt_ar': 'مربع داخلي من منتصفات',
        },
        promptAr:
            'في مربع وصلنا منتصفات الأضلاع فنتج مربع مظلل في الوسط. ما نسبة المظلل إلى الكل؟',
        explanationAr:
            'المربع الناتج من المنتصفات مساحته نصف مساحة المربع الأصلي.',
        choices: const <_Choice>[
          _Choice(label: '١⁄٢', tag: 'OK'),
          _Choice(label: '١⁄٤', tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق'),
          _Choice(label: '٢⁄١', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '٣⁄٤', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        ],
        difficulty: 8,
      );
    }
    if (mode == 1) {
      return _buildSeededItem(
        context: context,
        templateId: 'shaded_midpoint_triangle_quarter',
        params: <String, Object?>{
          'diagram_spec': <String, Object?>{
            'diagram_id': 'shaded_midpoint_triangle',
            'w': 320,
            'h': 220,
            'scale': 1,
            'lines': <Map<String, Object?>>[
              <String, Object?>{
                'x1': 80,
                'y1': 170,
                'x2': 240,
                'y2': 170,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 80,
                'y1': 170,
                'x2': 160,
                'y2': 60,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 240,
                'y1': 170,
                'x2': 160,
                'y2': 60,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 120,
                'y1': 115,
                'x2': 200,
                'y2': 115,
                'kind': 'helper',
              },
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{'text_ar': 'مثلث منتصفات', 'x': 160, 'y': 34},
            ],
          },
          'diagram_spec_alt_ar': 'مثلث منتصفات داخل مثلث',
        },
        promptAr:
            'في مثلث منتصفات، ما نسبة المثلث الصغير الأوسط إلى المثلث الكبير؟',
        explanationAr: 'مثلث المنتصفات مساحته ربع مساحة المثلث الأصلي.',
        choices: const <_Choice>[
          _Choice(label: '١⁄٤', tag: 'OK'),
          _Choice(label: '١⁄٢', tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق'),
          _Choice(label: '١⁄٣', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '٢⁄٣', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        ],
        difficulty: 8,
      );
    }
    if (mode == 2) {
      return _buildSeededItem(
        context: context,
        templateId: 'shaded_partition_ratio',
        params: <String, Object?>{
          'diagram_spec': <String, Object?>{
            'diagram_id': 'shaded_partition_grid',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': <Map<String, Object?>>[
              <String, Object?>{'x': 90, 'y': 60, 'size': 40, 'shaded': true},
              <String, Object?>{'x': 130, 'y': 60, 'size': 40, 'shaded': true},
              <String, Object?>{'x': 170, 'y': 60, 'size': 40},
              <String, Object?>{'x': 90, 'y': 100, 'size': 40},
              <String, Object?>{'x': 130, 'y': 100, 'size': 40},
              <String, Object?>{'x': 170, 'y': 100, 'size': 40},
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{
                'text_ar': 'شبكة أجزاء متساوية',
                'x': 150,
                'y': 40,
              },
            ],
          },
          'diagram_spec_alt_ar': 'تقسيم مظلل إلى أجزاء متساوية',
        },
        promptAr: 'مظلل ٢ من أصل ٦ أجزاء متساوية. ما النسبة في أبسط صورة؟',
        explanationAr: 'نسبة المظلل = ٢⁄٦ وتبسط إلى ١⁄٣.',
        choices: const <_Choice>[
          _Choice(label: '١⁄٣', tag: 'OK'),
          _Choice(label: '٢⁄٦', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '٣⁄١', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '٢⁄٣', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        ],
        difficulty: 6,
      );
    }
    if (mode == 3) {
      return _buildSeededItem(
        context: context,
        templateId: 'shaded_subtract_area',
        params: <String, Object?>{
          'diagram_spec': <String, Object?>{
            'diagram_id': 'shaded_subtract_rect_triangle',
            'w': 320,
            'h': 220,
            'scale': 1,
            'squares': <Map<String, Object?>>[
              <String, Object?>{'x': 80, 'y': 50, 'size': 140},
            ],
            'lines': <Map<String, Object?>>[
              <String, Object?>{
                'x1': 180,
                'y1': 190,
                'x2': 220,
                'y2': 190,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 220,
                'y1': 190,
                'x2': 220,
                'y2': 140,
                'kind': 'edge',
              },
              <String, Object?>{
                'x1': 220,
                'y1': 140,
                'x2': 180,
                'y2': 190,
                'kind': 'edge',
              },
            ],
            'text_labels': <Map<String, Object?>>[
              <String, Object?>{'text_ar': 'طرح مثلث قائم', 'x': 220, 'y': 126},
            ],
          },
          'diagram_spec_alt_ar': 'مستطيل مطروح منه مثلث',
        },
        promptAr: 'مساحة مستطيل ٦٠ ومساحة مثلث داخله ١٥. ما المساحة المتبقية؟',
        explanationAr: 'المتبقي = ٦٠ − ١٥.',
        choices: const <_Choice>[
          _Choice(label: '٤٥', tag: 'OK'),
          _Choice(label: '٧٥', tag: 'خ_خلط_مساحة_ومحيط'),
          _Choice(label: '١٥', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
          _Choice(label: '٣٠', tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق'),
        ],
        difficulty: 7,
      );
    }
    return _buildSeededItem(
      context: context,
      templateId: 'shaded_percent_half',
      params: <String, Object?>{
        'half': 1,
        'diagram_spec': <String, Object?>{
          'diagram_id': 'sq_grid',
          'w': 320,
          'h': 220,
          'scale': 1,
          'squares': <Map<String, Object?>>[
            for (var r = 0; r < 3; r++)
              for (var c = 0; c < 3; c++)
                <String, Object?>{
                  'x': 80 + c * 28,
                  'y': 50 + r * 28,
                  'size': 28,
                  'shaded': r == 1 && c == 1,
                },
          ],
          'text_labels': <Map<String, Object?>>[
            <String, Object?>{'text_ar': '٣×٣', 'x': 140, 'y': 30},
          ],
        },
        'diagram_spec_alt_ar': 'مظلل يساوي النصف',
      },
      promptAr: 'إذا كانت المساحة المظللة تساوي نصف الشكل، فما نسبتها المئوية؟',
      explanationAr: 'النصف يساوي خمسين في المئة.',
      choices: const <_Choice>[
        _Choice(label: '٥٠٪', tag: 'OK'),
        _Choice(label: '٢٥٪', tag: 'خ_نصف_مساحة_مثلث_بشرط_غير_محقق'),
        _Choice(label: '١٠٠٪', tag: 'خ_عد_حواف_داخلية_ضمن_المحيط'),
        _Choice(label: '٥٪', tag: 'خ_عدم_توحيد_الوحدات'),
      ],
      difficulty: 5,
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
    final raw = kMaaserSquareRhombusReplayJsonByKey[key];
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
  _SeededRng(int seed) : _state = seed & 0xffffffff;

  int _state;

  double nextDouble() {
    _state = (_state + 0x6D2B79F5) & 0xffffffff;
    var t = _state;
    t = (t ^ (t >>> 15)) * (t | 1);
    t &= 0xffffffff;
    t ^= t + ((t ^ (t >>> 7)) * (t | 61));
    t &= 0xffffffff;
    return ((t ^ (t >>> 14)) & 0xffffffff) / 4294967296.0;
  }
}
