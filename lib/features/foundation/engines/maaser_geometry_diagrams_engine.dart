import 'dart:convert';
import 'dart:math' as math;

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_geometry_diagrams_replay.dart';

class MaaserGeometryDiagramsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserGeometryDiagrams';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'tri_angles_classify' => _triAnglesClassify(context),
      'tri_sides_classify' => _triSidesClassify(context),
      'coords_midpoint' => _coordsMidpoint(context),
      'coords_distance' => _coordsDistance(context),
      'arc_length_vs_measure' => _arcLengthVsMeasure(context),
      'arc_length_compute' => _arcLengthCompute(context),
      'central_vs_inscribed' => _centralVsInscribed(context),
      'comp_supp_algebra' => _compSuppAlgebra(context),
      'angle_bisector' => _angleBisector(context),
      'midsegment' => _midsegment(context),
      'parallel_proportionality' => _parallelProportionality(context),
      'exterior_angles' => _exteriorAngles(context),
      'cyclic_quadrilateral' => _cyclicQuadrilateral(context),
      'polygons_regular_rules' => _polygonsRegularRules(context),
      _ => _triAnglesClassify(context),
    };
  }

  FoundationGeneratedItem _triAnglesClassify(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'زوايا_مباشر',
      'زوايا_تحقق_المجموع',
      'زوايا_فخ_تسعين',
    ]);
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        template,
        context.seed,
        context.stepIndex,
        'rng',
      ]),
    );
    final data = template == 'زوايا_فخ_تسعين'
        ? const <Map<String, Object>>[
            {'a': 90, 'b': 30, 'kind': 'قائم'},
            {'a': 90, 'b': 70, 'kind': 'غير ممكن'},
            {'a': 110, 'b': 30, 'kind': 'منفرج'},
          ]
        : const <Map<String, Object>>[
            {'a': 50, 'b': 60, 'kind': 'حاد'},
            {'a': 40, 'b': 50, 'kind': 'حاد'},
            {'a': 35, 'b': 90, 'kind': 'قائم'},
          ];
    final pick = data[_rngIntRange(rng, 0, data.length - 1)];
    final a = pick['a'] as int;
    final b = pick['b'] as int;
    final kind = pick['kind'] as String;
    final third = 180 - a - b;
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 70, 'y': 180, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 260, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 160, 'y': 50, 'label_ar': 'ج'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'أ'},
        ],
        'angle_marks': <Map<String, Object?>>[
          {'at': 'أ', 'from': 'ج', 'to': 'ب', 'count': 1},
          {'at': 'ب', 'from': 'أ', 'to': 'ج', 'count': 1},
        ],
      },
      'diagram_alt_ar': 'مثلث أ ب ج مع معطيات زوايا عند الرؤوس',
    };

    final explanation = kind == 'غير ممكن'
        ? 'مجموع الزوايا يجب أن يساوي مئة وثمانين، لذا المعطيات لا تكون مثلثا صحيحا.'
        : 'الزاوية الثالثة ${_fmtDegree(third)}، وأكبر زاوية تحدد النوع.';
    final choices = <_Choice>[
      _Choice(label: 'حاد', tag: kind == 'حاد' ? 'OK' : 'خ_خلط_حاد_ومنفرج'),
      _Choice(
        label: 'قائم',
        tag: kind == 'قائم' ? 'OK' : 'خ_اعتبر_وجود_زاوية_تسعين_يكفي_دون_تحقق',
      ),
      _Choice(label: 'منفرج', tag: kind == 'منفرج' ? 'OK' : 'خ_خلط_حاد_ومنفرج'),
      _Choice(
        label: 'غير ممكن',
        tag: kind == 'غير ممكن' ? 'OK' : 'خ_المعطيات_غير_كافية',
      ),
    ];

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'زاوية_أ': a,
        'زاوية_ب': b,
        'زاوية_ج': third,
        ...diagram,
      },
      promptAr:
          'في المثلث أ ب ج قياس زاوية أ ${_fmtDegree(a)} وقياس زاوية ب ${_fmtDegree(b)}. ما تصنيف المثلث بالزوايا؟',
      explanationAr: explanation,
      choices: choices,
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _triSidesClassify(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'اضلاع_مقارنة',
      'اضلاع_ترتيب',
      'اضلاع_نقص_معلومة',
    ]);
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        template,
        context.seed,
        context.stepIndex,
        'rng',
      ]),
    );
    final data = const <Map<String, Object>>[
      {'a': 3, 'b': 4, 'c': 5, 'kind': 'قائم'},
      {'a': 5, 'b': 6, 'c': 7, 'kind': 'حاد'},
      {'a': 5, 'b': 7, 'c': 9, 'kind': 'منفرج'},
    ];
    final pick = data[_rngIntRange(rng, 0, data.length - 1)];
    final a = pick['a'] as int;
    final b = pick['b'] as int;
    final c = pick['c'] as int;
    final kind = pick['kind'] as String;
    final left = (a * a) + (b * b);
    final right = c * c;
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 70, 'y': 180, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 260, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 160, 'y': 50, 'label_ar': 'ج'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'أ'},
        ],
        'angle_marks': <Map<String, Object?>>[
          {'at': 'أ', 'from': 'ج', 'to': 'ب', 'count': 1},
          {'at': 'ب', 'from': 'أ', 'to': 'ج', 'count': 1},
        ],
      },
      'diagram_alt_ar': 'مثلث أ ب ج مع أطوال أضلاع معطاة',
    };
    final choices = <_Choice>[
      _Choice(label: 'حاد', tag: kind == 'حاد' ? 'OK' : 'خ_خلط_حاد_ومنفرج'),
      _Choice(
        label: 'قائم',
        tag: kind == 'قائم' ? 'OK' : 'خ_اختيار_غير_الضلع_الاكبر_قبل_التربيع',
      ),
      _Choice(label: 'منفرج', tag: kind == 'منفرج' ? 'OK' : 'خ_خلط_حاد_ومنفرج'),
      _Choice(label: 'غير ممكن', tag: 'خ_المعطيات_غير_كافية'),
    ];

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'ضلع_أب': a,
        'ضلع_أج': b,
        'ضلع_بج': c,
        'يسار': left,
        'يمين': right,
        ...diagram,
      },
      promptAr:
          'أطوال أضلاع مثلث هي ${_toArabicDigits(a)} و${_toArabicDigits(b)} و${_toArabicDigits(c)}. بعد المقارنة بالتربيع ما نوعه بالزوايا؟',
      explanationAr:
          'بعد ترتيب الأضلاع: ${_toArabicDigits(a)}² + ${_toArabicDigits(b)}² = ${_toArabicDigits(left)} ومربع الأكبر ${_toArabicDigits(right)}، فينتج نوع $kind.',
      choices: choices,
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _coordsMidpoint(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'منتصف_كامل',
      'منتصف_قيمة_واحدة',
      'منتصف_مع_سالب',
    ]);
    final genRng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        template,
        context.seed,
        context.stepIndex,
        'rng',
      ]),
    );
    final a = <String, int>{
      'x': _rngIntRange(genRng, -6, 4),
      'y': _rngIntRange(genRng, -4, 6),
    };
    final b = <String, int>{
      'x': _rngIntRange(genRng, -2, 8),
      'y': _rngIntRange(genRng, -6, 4),
    };
    final mx = (a['x']! + b['x']!) / 2;
    final my = (a['y']! + b['y']!) / 2;
    final diagram = _coordinateDiagram(
      'مستوى إحداثي فيه نقطتان أ وب',
      a['x']!,
      a['y']!,
      b['x']!,
      b['y']!,
    );

    if (template == 'منتصف_قيمة_واحدة') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'أ_س': a['x'],
          'أ_ص': a['y'],
          'ب_س': b['x'],
          'ب_ص': b['y'],
          'م_س': _asSeededNumber(mx),
          ...diagram,
        },
        promptAr:
            'إحداثيا أ ${_fmtPoint(a['x']!.toDouble(), a['y']!.toDouble())} وب ${_fmtPoint(b['x']!.toDouble(), b['y']!.toDouble())}. إذا كانت م منتصف أ ب فما قيمة سين النقطة م؟',
        explanationAr:
            'سين المنتصف = (${_fmtDec(a['x']!.toDouble(), 0)} + ${_fmtDec(b['x']!.toDouble(), 0)}) ÷ ٢ = ${_fmtDec(mx, 2)}.',
        choices: <_Choice>[
          _Choice(label: _fmtDec(mx, 2), tag: 'OK'),
          _Choice(label: _fmtDec(my, 2), tag: 'خ_تبديل_س_وص_في_المنتصف'),
          _Choice(
            label: _fmtDec((a['x']! + b['x']!).toDouble(), 2),
            tag: 'خ_تبديل_جمع_وطرح_في_المسافة',
          ),
          _Choice(
            label: _fmtDec((a['x']! - b['x']!) / 2, 2),
            tag: 'خ_المعطيات_غير_كافية',
          ),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'أ_س': a['x'],
        'أ_ص': a['y'],
        'ب_س': b['x'],
        'ب_ص': b['y'],
        'م_س': _asSeededNumber(mx),
        'م_ص': _asSeededNumber(my),
        ...diagram,
      },
      promptAr:
          'إحداثيا أ ${_fmtPoint(a['x']!.toDouble(), a['y']!.toDouble())} وب ${_fmtPoint(b['x']!.toDouble(), b['y']!.toDouble())}. ما إحداثيا المنتصف م؟',
      explanationAr:
          'م = (${_fmtDec(mx, 2)}، ${_fmtDec(my, 2)}) لأن كل محور يحسب بالمتوسط.',
      choices: <_Choice>[
        _Choice(label: _fmtPoint(mx, my), tag: 'OK'),
        _Choice(label: _fmtPoint(my, mx), tag: 'خ_تبديل_س_وص_في_المنتصف'),
        _Choice(
          label: _fmtPoint(
            (a['x']! + b['x']!).toDouble(),
            (a['y']! + b['y']!).toDouble(),
          ),
          tag: 'خ_تبديل_جمع_وطرح_في_المسافة',
        ),
        _Choice(
          label: _fmtPoint((a['x']! - b['x']!) / 2, (a['y']! - b['y']!) / 2),
          tag: 'خ_المعطيات_غير_كافية',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _coordsDistance(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'مسافة_مثلث_قائم',
      'مسافة_محورين',
      'مسافة_مطلوب_الفرق',
    ]);
    final triples = const <Map<String, int>>[
      <String, int>{'dx': 3, 'dy': 4},
      <String, int>{'dx': 5, 'dy': 12},
      <String, int>{'dx': 8, 'dy': 6},
    ];
    final pick =
        triples[_rngHashInt(<Object>[
              context.seed,
              context.stepIndex,
              template,
            ]) %
            triples.length];
    final a = const <String, int>{'x': -2, 'y': 1};
    final b = <String, int>{
      'x': a['x']! + pick['dx']!,
      'y': a['y']! + pick['dy']!,
    };
    final d = math.sqrt(
      (pick['dx']! * pick['dx']!) + (pick['dy']! * pick['dy']!),
    );
    final diagram = _coordinateDiagram(
      'مستوى إحداثي مع قطعة تصل أ وب',
      a['x']!,
      a['y']!,
      b['x']!,
      b['y']!,
    );

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'أ_س': a['x'],
        'أ_ص': a['y'],
        'ب_س': b['x'],
        'ب_ص': b['y'],
        'فرق_س': pick['dx'],
        'فرق_ص': pick['dy'],
        'مسافة': _asSeededNumber(d),
        ...diagram,
      },
      promptAr:
          'احسب المسافة بين أ ${_fmtPoint(a['x']!.toDouble(), a['y']!.toDouble())} وب ${_fmtPoint(b['x']!.toDouble(), b['y']!.toDouble())}.',
      explanationAr:
          'المسافة = جذر((${_fmtInt(pick['dx']!)})² + (${_fmtInt(pick['dy']!)})²) = ${_fmtDec(d, 2)}.',
      choices: <_Choice>[
        _Choice(label: _fmtDec(d, 2), tag: 'OK'),
        _Choice(
          label: _fmtDec((pick['dx']!.abs() + pick['dy']!.abs()).toDouble(), 2),
          tag: 'خ_نسي_التربيع_في_المسافة',
        ),
        _Choice(
          label: _fmtDec((pick['dx']!.abs() - pick['dy']!.abs()).toDouble(), 2),
          tag: 'خ_تبديل_جمع_وطرح_في_المسافة',
        ),
        _Choice(
          label: _fmtDec(
            (pick['dx']! * pick['dx']! - pick['dy']! * pick['dy']!)
                .abs()
                .toDouble(),
            2,
          ),
          tag: 'خ_تبديل_جمع_وطرح_في_المسافة',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _arcLengthVsMeasure(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'قوس_تمييز_القياس',
      'قوس_تمييز_الطول',
      'قوس_وحدة_القياس',
    ]);
    final arcDeg = <int>[
      45,
      60,
      90,
    ][_rngHashInt(<Object>[context.seed, context.stepIndex, template]) % 3];
    final radius =
        <int>[4, 6, 8][_rngHashInt(<Object>[
              context.seed,
              'r',
              context.stepIndex,
              template,
            ]) %
            3];
    final diagram = _circleDiagram('دائرة مركزها م مع قوس أ ب');

    if (template == 'قوس_تمييز_الطول') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'قياس': arcDeg,
          'نصف_القطر': radius,
          ...diagram,
        },
        promptAr:
            'قياس القوس أ ب هو ${_fmtDegree(arcDeg)} ونصف القطر ${_fmtInt(radius)}. أي اختيار يمثل طول القوس؟',
        explanationAr:
            'طول القوس يعتمد على نصف القطر وعلى نسبة الزاوية من الدورة الكاملة.',
        choices: <_Choice>[
          _Choice(
            label: _fmtPiMultiple((arcDeg / 360) * 2 * radius),
            tag: 'OK',
          ),
          _Choice(
            label: _fmtDegree(arcDeg),
            tag: 'خ_خلط_طول_القوس_وقياس_القوس',
          ),
          _Choice(
            label: _fmtPiMultiple(2 * radius.toDouble()),
            tag: 'خ_استخدم_المحيط_بدل_نصف_القطر_او_العكس',
          ),
          _Choice(
            label: '${_fmtInt(radius)} وحدة',
            tag: 'خ_خلط_طول_القوس_وقياس_القوس',
          ),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'قياس': arcDeg,
        'نصف_القطر': radius,
        ...diagram,
      },
      promptAr: 'في الدائرة المعطاة، أي اختيار يمثل قياس القوس أ ب وليس طوله؟',
      explanationAr:
          'قياس القوس يكتب بالدرجة، بينما الطول يكتب بوحدة طول أو مع ط.',
      choices: <_Choice>[
        _Choice(label: _fmtDegree(arcDeg), tag: 'OK'),
        _Choice(
          label: _fmtPiMultiple((arcDeg / 360) * 2 * radius),
          tag: 'خ_خلط_طول_القوس_وقياس_القوس',
        ),
        _Choice(
          label: _fmtPiMultiple(2 * radius.toDouble()),
          tag: 'خ_استخدم_المحيط_بدل_نصف_القطر_او_العكس',
        ),
        _Choice(
          label: '${_fmtInt(radius)} وحدة',
          tag: 'خ_خلط_طول_القوس_وقياس_القوس',
        ),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _arcLengthCompute(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'طول_قوس_كسر_دورة',
      'طول_قوس_نصف_دورة',
      'طول_قوس_تطبيق',
    ]);
    final cases = const <Map<String, int>>[
      <String, int>{'r': 6, 'deg': 90},
      <String, int>{'r': 9, 'deg': 60},
      <String, int>{'r': 10, 'deg': 45},
    ];
    final pick =
        cases[_rngHashInt(<Object>[context.seed, context.stepIndex, template]) %
            cases.length];
    final lenPi = (pick['deg']! / 360) * 2 * pick['r']!;
    final diagram = _circleDiagram('دائرة مع قوس محدد لحساب طوله');
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{
        'نصف_القطر': pick['r'],
        'قياس': pick['deg'],
        'طول_على_ط': _asSeededNumber(lenPi),
        ...diagram,
      },
      promptAr:
          'احسب طول قوس قياسه ${_fmtDegree(pick['deg']!)} في دائرة نصف قطرها ${_fmtInt(pick['r']!)}.',
      explanationAr:
          'الطول = (${_fmtInt(pick['deg']!)} ÷ ٣٦٠) × ٢ط × ${_fmtInt(pick['r']!)} = ${_fmtPiMultiple(lenPi)}.',
      choices: <_Choice>[
        _Choice(label: _fmtPiMultiple(lenPi), tag: 'OK'),
        _Choice(
          label: _fmtPiMultiple(2 * pick['r']!.toDouble()),
          tag: 'خ_استخدم_المحيط_بدل_نصف_القطر_او_العكس',
        ),
        _Choice(
          label: _fmtPiMultiple((pick['deg']! / 180) * 2 * pick['r']!),
          tag: 'خ_اعتبر_المحيطية_تساوي_القوس_بدل_نصفه',
        ),
        _Choice(
          label: _fmtDegree(pick['deg']!),
          tag: 'خ_خلط_طول_القوس_وقياس_القوس',
        ),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _centralVsInscribed(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'محيطية_من_قوس',
      'مركزية_من_محيطية',
      'مقارنة_زاويتين',
    ]);
    final arc = <int>[
      80,
      100,
      120,
    ][_rngHashInt(<Object>[context.seed, context.stepIndex, template]) % 3];
    final diagram = _circleDiagram(
      'دائرة فيها زاوية مركزية وأخرى محيطية على القوس نفسه',
    );

    if (template == 'مركزية_من_محيطية') {
      final inscribed = arc / 2;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'قوس': arc,
          'زاوية_محيطية': _asSeededNumber(inscribed),
          ...diagram,
        },
        promptAr:
            'إذا كانت الزاوية المحيطية المقابلة للقوس أ ب تساوي ${_fmtDegree(inscribed)}، فما قياس الزاوية المركزية المقابلة لنفس القوس؟',
        explanationAr: 'الزاوية المركزية ضعف المحيطية على القوس نفسه.',
        choices: <_Choice>[
          _Choice(label: _fmtDegree(arc), tag: 'OK'),
          _Choice(
            label: _fmtDegree(inscribed),
            tag: 'خ_اعتبر_المحيطية_تساوي_القوس_بدل_نصفه',
          ),
          _Choice(
            label: _fmtDegree(inscribed / 2),
            tag: 'خ_خلط_طول_القوس_وقياس_القوس',
          ),
          _Choice(label: _fmtDegree(arc + 20), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 6,
      );
    }

    final inscribed = arc / 2;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: <String, Object?>{'قوس': arc, 'زاوية_مركزية': arc, ...diagram},
      promptAr:
          'قياس القوس أ ب هو ${_fmtDegree(arc)}. ما قياس الزاوية المحيطية المقابلة له؟',
      explanationAr: 'الزاوية المحيطية تساوي نصف قياس القوس المقابل.',
      choices: <_Choice>[
        _Choice(label: _fmtDegree(inscribed), tag: 'OK'),
        _Choice(
          label: _fmtDegree(arc),
          tag: 'خ_اعتبر_المحيطية_تساوي_القوس_بدل_نصفه',
        ),
        _Choice(label: _fmtDegree(arc / 4), tag: 'خ_خلط_طول_القوس_وقياس_القوس'),
        _Choice(
          label: _fmtDegree(arc + inscribed),
          tag: 'خ_المعطيات_غير_كافية',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _compSuppAlgebra(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'متتامة_خطية',
      'متكاملة_خطية',
      'مطلوب_زاوية_بعد_س',
    ]);
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 70, 'y': 180, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 260, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 160, 'y': 50, 'label_ar': 'ج'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'أ'},
        ],
        'angle_marks': <Map<String, Object?>>[
          {'at': 'أ', 'from': 'ج', 'to': 'ب', 'count': 1},
          {'at': 'ب', 'from': 'أ', 'to': 'ج', 'count': 1},
        ],
      },
      'diagram_alt_ar': 'زاويتان معلومتان بالعلاقة الجبرية',
    };

    if (template == 'متكاملة_خطية') {
      const s = 50;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'س': s, ...diagram},
        promptAr: 'زاويتان متكاملتان: إحداهما ٢س+٣٠ والأخرى س. ما قيمة س؟',
        explanationAr: 'المتكاملتان مجموعهما مئة وثمانون، فنحل ٣س + ٣٠ = ١٨٠.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(s), tag: 'OK'),
          _Choice(label: _fmtInt(30), tag: 'خ_خلط_متتامة_ومتكاملة'),
          _Choice(label: _fmtInt(75), tag: 'خ_حل_س_بدل_المطلوب_زاوية_ب'),
          _Choice(label: _fmtInt(60), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'مطلوب_زاوية_بعد_س') {
      const s = 30;
      const b = s + 20;
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'س': s, 'زاوية_ب': b, ...diagram},
        promptAr:
            'زاويتان متتامتان قياساهما س و ب، ومعطى أن ب = س + ٢٠. ما قياس ب؟',
        explanationAr: 'نكتب س + (س+٢٠) = ٩٠ ثم نجد س وبعدها نحسب ب.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(b), tag: 'OK'),
          _Choice(label: _fmtInt(s), tag: 'خ_حل_س_بدل_المطلوب_زاوية_ب'),
          _Choice(label: _fmtInt(70), tag: 'خ_خلط_متتامة_ومتكاملة'),
          _Choice(label: _fmtInt(90), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }

    const s = 25;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'س': s, ...diagram},
      promptAr: 'زاويتان متتامتان: الأولى س+١٥ والثانية س+٢٥. ما قيمة س؟',
      explanationAr: 'المتتامتان مجموعهما تسعون، فنحل ٢س + ٤٠ = ٩٠.',
      choices: <_Choice>[
        _Choice(label: _fmtInt(s), tag: 'OK'),
        _Choice(label: _fmtInt(70), tag: 'خ_خلط_متتامة_ومتكاملة'),
        _Choice(label: _fmtInt(50), tag: 'خ_حل_س_بدل_المطلوب_زاوية_ب'),
        _Choice(label: _fmtInt(15), tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _angleBisector(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'منصف_نسبة',
      'منصف_إيجاد_قطعة',
      'منصف_اختيار_نسبة',
    ]);
    const data = <String, int>{'ab': 6, 'ac': 9, 'bd': 4, 'dc': 6};
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 160, 'y': 40, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 70, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 260, 'y': 180, 'label_ar': 'ج'},
          {'id': 'د', 'x': 146, 'y': 180, 'label_ar': 'د'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'أ', 'to': 'ج'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'أ', 'to': 'د'},
        ],
        'angle_marks': <Map<String, Object?>>[
          {'at': 'أ', 'from': 'ب', 'to': 'د', 'count': 1},
          {'at': 'أ', 'from': 'د', 'to': 'ج', 'count': 1},
        ],
      },
      'diagram_alt_ar': 'مثلث فيه منصف للزاوية عند أ يقطع ب ج في د',
    };

    if (template == 'منصف_اختيار_نسبة') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{...data, ...diagram},
        promptAr: 'في المثلث أ ب ج حيث أ د منصف زاوية أ، أي نسبة صحيحة؟',
        explanationAr: 'نظرية منصف الزاوية: ب د ⁄ دج = أب ⁄ أج.',
        choices: const <_Choice>[
          _Choice(label: 'ب د ⁄ دج = أ ب ⁄ أ ج', tag: 'OK'),
          _Choice(label: 'ب د = د ج', tag: 'خ_منصف_زاوية_ليس_قطعة_متوسطة'),
          _Choice(label: 'أ ب = أ ج', tag: 'خ_منصف_زاوية_ليس_قطعة_متوسطة'),
          _Choice(label: 'ب د ⁄ دج = أ ج ⁄ أ ب', tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'منصف_إيجاد_قطعة') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{...data, ...diagram},
        promptAr:
            'إذا كان أ ب = ${_fmtInt(data['ab']!)} وأ ج = ${_fmtInt(data['ac']!)} وب د = ${_fmtInt(data['bd']!)} ومنصف الزاوية أ د، فما طول د ج؟',
        explanationAr:
            'نسبة القطعتين على القاعدة تساوي نسبة الضلعين المجاورين.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(data['dc']!), tag: 'OK'),
          _Choice(
            label: _fmtInt(data['bd']!),
            tag: 'خ_منصف_زاوية_ليس_قطعة_متوسطة',
          ),
          _Choice(label: _fmtInt(3), tag: 'خ_القطعة_المتوسطة_ليست_نصف_القاعدة'),
          _Choice(label: _fmtInt(9), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{...data, ...diagram},
      promptAr:
          'إذا كان أ ب = ${_fmtInt(data['ab']!)} وأ ج = ${_fmtInt(data['ac']!)} ود ج = ${_fmtInt(data['dc']!)} ومنصف الزاوية أ د، فما طول ب د؟',
      explanationAr: 'نطبق ب د ⁄ دج = أ ب ⁄ أ ج ثم نوجد ب د.',
      choices: <_Choice>[
        _Choice(label: _fmtInt(data['bd']!), tag: 'OK'),
        _Choice(
          label: _fmtInt(data['dc']!),
          tag: 'خ_منصف_زاوية_ليس_قطعة_متوسطة',
        ),
        _Choice(label: _fmtInt(5), tag: 'خ_المعطيات_غير_كافية'),
        _Choice(label: _fmtInt(2), tag: 'خ_القطعة_المتوسطة_ليست_نصف_القاعدة'),
      ],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _midsegment(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'متوسطة_طول',
      'متوسطة_عكس',
      'متوسطة_توازي',
    ]);
    const base = 14;
    const mid = 7;
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 60, 'y': 180, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 260, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 170, 'y': 60, 'label_ar': 'ج'},
          {'id': 'د', 'x': 115, 'y': 120, 'label_ar': 'د'},
          {'id': 'هـ', 'x': 215, 'y': 120, 'label_ar': 'هـ'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'أ'},
          {'from': 'د', 'to': 'هـ'},
        ],
        'parallel_marks': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب', 'count': 2},
          {'from': 'د', 'to': 'هـ', 'count': 2},
        ],
      },
      'diagram_alt_ar': 'مثلث أ ب ج مع قطعة متوسطة د هـ موازية للقاعدة أ ب',
    };

    if (template == 'متوسطة_عكس') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'القاعدة': base,
          'المتوسطة': mid,
          ...diagram,
        },
        promptAr:
            'طول القطعة المتوسطة د هـ يساوي ${_fmtInt(mid)}. ما طول القاعدة أ ب؟',
        explanationAr: 'طول القاعدة يساوي ضعف طول القطعة المتوسطة.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(base), tag: 'OK'),
          _Choice(
            label: _fmtInt(mid),
            tag: 'خ_القطعة_المتوسطة_ليست_نصف_القاعدة',
          ),
          _Choice(
            label: _fmtInt(mid + 2),
            tag: 'خ_التوازي_لا_يعني_تساوي_اطوال',
          ),
          _Choice(label: _fmtInt(base + mid), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'متوسطة_توازي') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'القاعدة': base,
          'المتوسطة': mid,
          ...diagram,
        },
        promptAr: 'أي عبارة صحيحة عن القطعة المتوسطة في المثلث؟',
        explanationAr: 'القطعة المتوسطة توازي الضلع الثالث وتساوي نصفه.',
        choices: const <_Choice>[
          _Choice(label: 'توازي القاعدة وطولها نصفها', tag: 'OK'),
          _Choice(
            label: 'تساوي القاعدة دائما',
            tag: 'خ_القطعة_المتوسطة_ليست_نصف_القاعدة',
          ),
          _Choice(
            label: 'تعامد القاعدة دائما',
            tag: 'خ_التوازي_لا_يعني_تساوي_اطوال',
          ),
          _Choice(
            label: 'لا علاقة بينها وبين القاعدة',
            tag: 'خ_المعطيات_غير_كافية',
          ),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'القاعدة': base,
        'المتوسطة': mid,
        ...diagram,
      },
      promptAr:
          'في مثلث طول القاعدة أ ب = ${_fmtInt(base)}. ما طول القطعة المتوسطة د هـ؟',
      explanationAr: 'طول القطعة المتوسطة يساوي نصف القاعدة.',
      choices: <_Choice>[
        _Choice(label: _fmtInt(mid), tag: 'OK'),
        _Choice(
          label: _fmtInt(base),
          tag: 'خ_القطعة_المتوسطة_ليست_نصف_القاعدة',
        ),
        _Choice(label: _fmtInt(base - 2), tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
        _Choice(label: _fmtInt(mid - 1), tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _parallelProportionality(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'توازي_نسبة',
      'توازي_قطعة',
      'توازي_اختيار',
    ]);
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 160, 'y': 40, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 70, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 260, 'y': 180, 'label_ar': 'ج'},
          {'id': 'د', 'x': 120, 'y': 110, 'label_ar': 'د'},
          {'id': 'هـ', 'x': 220, 'y': 110, 'label_ar': 'هـ'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'أ', 'to': 'ج'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'د', 'to': 'هـ'},
        ],
        'parallel_marks': <Map<String, Object?>>[
          {'from': 'د', 'to': 'هـ', 'count': 2},
          {'from': 'ب', 'to': 'ج', 'count': 2},
        ],
      },
      'diagram_alt_ar': 'مثلث أ ب ج وفيه د هـ موازية للقاعدة ب ج',
    };

    if (template == 'توازي_اختيار') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{...diagram},
        promptAr: 'إذا كان د هـ يوازي ب ج في المثلث أ ب ج، أي نسبة صحيحة؟',
        explanationAr: 'التوازي يعطي تناسب الأجزاء المناظرة على الضلعين.',
        choices: const <_Choice>[
          _Choice(label: 'أ د ⁄ د ب = أ هـ ⁄ هـ ج', tag: 'OK'),
          _Choice(label: 'أ د = أ هـ', tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
          _Choice(label: 'د ب = هـ ج', tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
          _Choice(
            label: 'أ د ⁄ د ب = هـ ج ⁄ أ هـ',
            tag: 'خ_المعطيات_غير_كافية',
          ),
        ],
        difficulty: 7,
      );
    }

    if (template == 'توازي_قطعة') {
      const ad = 4;
      const db = 6;
      const ah = 8;
      final hg = ((ah * db) / ad).round();
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: <String, Object?>{
          'أ_د': ad,
          'د_ب': db,
          'أ_هـ': ah,
          'هـ_ج': hg,
          ...diagram,
        },
        promptAr:
            'في مثلث أ ب ج، د هـ ∥ ب ج. إذا أ د = ${_fmtInt(ad)} ود ب = ${_fmtInt(db)} وأ هـ = ${_fmtInt(ah)} فما هـ ج؟',
        explanationAr: 'نستخدم أ د ⁄ د ب = أ هـ ⁄ هـ ج ثم نحل التناسب.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(hg), tag: 'OK'),
          _Choice(label: _fmtInt(ah), tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
          _Choice(label: _fmtInt(db), tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
          _Choice(label: _fmtInt(5), tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 8,
      );
    }

    const ad = 3;
    const db = 6;
    const ah = 5;
    const hg = 10;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{
        'أ_د': ad,
        'د_ب': db,
        'أ_هـ': ah,
        'هـ_ج': hg,
        ...diagram,
      },
      promptAr:
          'إذا أ د = ${_fmtInt(ad)} ود ب = ${_fmtInt(db)} وأ هـ = ${_fmtInt(ah)} في وضع توازي د هـ مع ب ج، فما هـ ج؟',
      explanationAr: 'النسب المناظرة متساوية بسبب التوازي.',
      choices: <_Choice>[
        _Choice(label: _fmtInt(hg), tag: 'OK'),
        _Choice(label: _fmtInt(ah), tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
        _Choice(label: _fmtInt(db), tag: 'خ_التوازي_لا_يعني_تساوي_اطوال'),
        _Choice(label: _fmtInt(8), tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _exteriorAngles(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const <String>[
      'خارجية_مثلث',
      'خارجية_مجموع',
      'خارجية_منتظم',
    ]);
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 70, 'y': 180, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 260, 'y': 180, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 160, 'y': 50, 'label_ar': 'ج'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'أ'},
        ],
        'angle_marks': <Map<String, Object?>>[
          {'at': 'أ', 'from': 'ج', 'to': 'ب', 'count': 1},
          {'at': 'ب', 'from': 'أ', 'to': 'ج', 'count': 1},
        ],
      },
      'diagram_alt_ar': 'مثلث مع زاوية خارجية عند أحد الرؤوس',
    };
    if (template == 'خارجية_مجموع') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{...diagram},
        promptAr:
            'ما مجموع الزوايا الخارجية لمضلع بسيط عندما نأخذ زاوية واحدة عند كل رأس؟',
        explanationAr: 'المجموع ثابت ويساوي دورة كاملة.',
        choices: const <_Choice>[
          _Choice(label: '٣٦٠ درجة', tag: 'OK'),
          _Choice(label: '١٨٠ درجة', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
          _Choice(label: '١٨٠×(ن−٢)', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
          _Choice(label: 'غير ثابت', tag: 'خ_مجموع_الخارجية_ليس_ثلاثمئة_وستين'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'خارجية_منتظم') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'عدد_الاضلاع': 8, ...diagram},
        promptAr:
            'في مضلع منتظم ثماني الأضلاع، كم قياس الزاوية الخارجية الواحدة؟',
        explanationAr: 'نقسم ثلاثمئة وستين على عدد الأضلاع.',
        choices: const <_Choice>[
          _Choice(label: '٤٥ درجة', tag: 'OK'),
          _Choice(label: '١٣٥ درجة', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
          _Choice(label: '٣٦٠ درجة', tag: 'خ_مجموع_الخارجية_ليس_ثلاثمئة_وستين'),
          _Choice(label: '٩٠ درجة', tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'بعيدة_١': 50, 'بعيدة_٢': 35, ...diagram},
      promptAr:
          'في مثلث، زاويتان داخليتان بعيدتان عن زاوية خارجية تساويان ٥٠ درجة و٣٥ درجة. ما قياس الزاوية الخارجية؟',
      explanationAr:
          'الزاوية الخارجية تساوي مجموع الزاويتين الداخليتين البعيدتين.',
      choices: const <_Choice>[
        _Choice(label: '٨٥ درجة', tag: 'OK'),
        _Choice(label: '١٥ درجة', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
        _Choice(label: '١٨٠ درجة', tag: 'خ_مجموع_الخارجية_ليس_ثلاثمئة_وستين'),
        _Choice(label: '٥٠ درجة', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _cyclicQuadrilateral(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'دائري_إيجاد_زاوية',
      'دائري_معادلة',
      'دائري_تحقق',
    ]);
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'م', 'x': 170, 'y': 105, 'label_ar': 'م'},
          {'id': 'أ', 'x': 90, 'y': 150, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 230, 'y': 165, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 250, 'y': 60, 'label_ar': 'ج'},
          {'id': 'د', 'x': 110, 'y': 40, 'label_ar': 'د'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'د'},
          {'from': 'د', 'to': 'أ'},
        ],
        'circles': <Map<String, Object?>>[
          {'center': 'م', 'radius': 92},
        ],
      },
      'diagram_alt_ar': 'رباعي دائري أ ب ج د',
    };

    if (template == 'دائري_معادلة') {
      const s = 40;
      const opposite = 180 - (2 * s + 20);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{
          'س': s,
          'زاوية_أ': 2 * s + 20,
          'زاوية_ج': opposite,
          ...diagram,
        },
        promptAr: 'في رباعي دائري، زاوية أ = ٢س+٢٠ وزاوية ج = ٨٠. ما قيمة س؟',
        explanationAr: 'الزاويتان المتقابلتان متكاملتان في الرباعي الدائري.',
        choices: <_Choice>[
          _Choice(label: _fmtInt(s), tag: 'OK'),
          _Choice(
            label: _fmtInt(30),
            tag: 'خ_الرباعي_الدائري_نسي_تكامل_المتقابلتين',
          ),
          _Choice(label: _fmtInt(80), tag: 'خ_المعطيات_غير_كافية'),
          _Choice(
            label: _fmtInt(50),
            tag: 'خ_الرباعي_الدائري_نسي_تكامل_المتقابلتين',
          ),
        ],
        difficulty: 7,
      );
    }

    if (template == 'دائري_تحقق') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{...diagram},
        promptAr: 'أي شرط يكفي للتحقق أن رباعيا مرسوما على دائرة؟',
        explanationAr:
            'تكامل الزاويتين المتقابلتين هو الشرط الأشهر في هذا المحور.',
        choices: const <_Choice>[
          _Choice(label: 'مجموع زاويتين متقابلتين يساوي ١٨٠', tag: 'OK'),
          _Choice(
            label: 'كل ضلعين متقابلين متساويان',
            tag: 'خ_المعطيات_غير_كافية',
          ),
          _Choice(
            label: 'كل الزوايا حادة',
            tag: 'خ_الرباعي_الدائري_نسي_تكامل_المتقابلتين',
          ),
          _Choice(label: 'القطران متعامدان', tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 5,
      );
    }

    const a = 72;
    const c = 180 - a;
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'زاوية_أ': a, 'زاوية_ج': c, ...diagram},
      promptAr: 'في رباعي دائري، إذا زاوية أ = ${_fmtDegree(a)} فما زاوية ج؟',
      explanationAr:
          'الزاويتان المتقابلتان في الرباعي الدائري مجموعهما مئة وثمانون.',
      choices: <_Choice>[
        _Choice(label: _fmtDegree(c), tag: 'OK'),
        _Choice(
          label: _fmtDegree(a),
          tag: 'خ_الرباعي_الدائري_نسي_تكامل_المتقابلتين',
        ),
        _Choice(label: _fmtDegree(180), tag: 'خ_المعطيات_غير_كافية'),
        _Choice(label: _fmtDegree(90), tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _polygonsRegularRules(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const <String>[
      'مضلع_مجموع_داخلية',
      'مضلع_زاوية_منتظمة',
      'سداسي_حقائق',
    ]);
    const diagram = <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          {'id': 'أ', 'x': 160, 'y': 30, 'label_ar': 'أ'},
          {'id': 'ب', 'x': 245, 'y': 70, 'label_ar': 'ب'},
          {'id': 'ج', 'x': 245, 'y': 150, 'label_ar': 'ج'},
          {'id': 'د', 'x': 160, 'y': 190, 'label_ar': 'د'},
          {'id': 'هـ', 'x': 75, 'y': 150, 'label_ar': 'هـ'},
          {'id': 'و', 'x': 75, 'y': 70, 'label_ar': 'و'},
        ],
        'segments': <Map<String, Object?>>[
          {'from': 'أ', 'to': 'ب'},
          {'from': 'ب', 'to': 'ج'},
          {'from': 'ج', 'to': 'د'},
          {'from': 'د', 'to': 'هـ'},
          {'from': 'هـ', 'to': 'و'},
          {'from': 'و', 'to': 'أ'},
        ],
      },
      'diagram_alt_ar': 'مضلع منتظم مرسوم على ستة رؤوس',
    };

    if (template == 'مضلع_زاوية_منتظمة') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'عدد_الاضلاع': 10, ...diagram},
        promptAr: 'في مضلع منتظم عشاري، كم قياس الزاوية الداخلية الواحدة؟',
        explanationAr: 'الخارجية = ٣٦٠ ÷ ١٠ = ٣٦ ثم الداخلية = ١٨٠ − ٣٦.',
        choices: const <_Choice>[
          _Choice(label: '١٤٤ درجة', tag: 'OK'),
          _Choice(label: '٣٦ درجة', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
          _Choice(label: '١٨٠ درجة', tag: 'خ_المعطيات_غير_كافية'),
          _Choice(label: '١٢٦ درجة', tag: 'خ_المعطيات_غير_كافية'),
        ],
        difficulty: 7,
      );
    }

    if (template == 'سداسي_حقائق') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{'عدد_الاضلاع': 6, ...diagram},
        promptAr: 'أي عبارة صحيحة عن السداسي المنتظم؟',
        explanationAr:
            'في السداسي المنتظم كل زاوية داخلية مئة وعشرون وكل خارجية ستون.',
        choices: const <_Choice>[
          _Choice(label: 'الخارجية ستون والداخلية مئة وعشرون', tag: 'OK'),
          _Choice(
            label: 'الخارجية تسعون والداخلية تسعون',
            tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية',
          ),
          _Choice(
            label: 'جميع زواياه تساوي مئة وثمانين',
            tag: 'خ_المعطيات_غير_كافية',
          ),
          _Choice(
            label: 'الخارجية ثلاثون والداخلية مئة وخمسون',
            tag: 'خ_المعطيات_غير_كافية',
          ),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{'عدد_الاضلاع': 9, ...diagram},
      promptAr: 'ما مجموع الزوايا الداخلية لمضلع عدد أضلاعه تسعة؟',
      explanationAr: 'المجموع = (ن−٢) × ١٨٠ = ٧ × ١٨٠.',
      choices: const <_Choice>[
        _Choice(label: '١٢٦٠ درجة', tag: 'OK'),
        _Choice(label: '١٦٢٠ درجة', tag: 'خ_استخدم_مجموع_داخلية_بدل_خارجية'),
        _Choice(label: '٣٦٠ درجة', tag: 'خ_مجموع_الخارجية_ليس_ثلاثمئة_وستين'),
        _Choice(label: '١٨٠ درجة', tag: 'خ_المعطيات_غير_كافية'),
      ],
      difficulty: 7,
    );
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
    final unique = _ensureChoices(choices);
    final shuffleRng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        templateId,
        context.seed,
        context.stepIndex,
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

  List<_Choice> _ensureChoices(List<_Choice> raw) {
    if (raw.length != 4) {
      throw ArgumentError('عدد الخيارات ليس أربعة');
    }
    final used = <String>{};
    final out = <_Choice>[];
    for (var i = 0; i < raw.length; i++) {
      final c = raw[i];
      var label = c.label;
      var k = 1;
      while (used.contains(label)) {
        label = '${c.label} ${_toArabicDigits(k)}';
        k += 1;
      }
      used.add(label);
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

  String _pickTemplate(FoundationGenerationContext context, List<String> ids) {
    final index =
        _rngHashInt(<Object>[
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        ids.length;
    return ids[index];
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

  String _fmtDegree(num n) {
    final v = n.toDouble();
    if (v == v.roundToDouble()) return '${_toArabicDigits(v.toInt())} درجة';
    final s = v
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
    return '${_toArabicDigits(s)} درجة';
  }

  String _fmtDec(double n, [int dp = 2]) {
    final rounded = (n * math.pow(10, dp)).round() / math.pow(10, dp);
    final negative = rounded < 0;
    final absVal = rounded.abs();
    final fixed = absVal.toStringAsFixed(dp);
    final parts = fixed.split('.');
    final whole = _toArabicDigits(parts[0]);
    final frac = parts.length > 1
        ? parts[1].replaceFirst(RegExp(r'0+$'), '')
        : '';
    final sign = negative ? '−' : '';
    if (frac.isEmpty) return '$sign$whole';
    return '$sign$whole٫${_toArabicDigits(frac)}';
  }

  String _fmtInt(int n) {
    final sign = n < 0 ? '−' : '';
    return '$sign${_toArabicDigits(n.abs())}';
  }

  String _fmtPoint(double x, double y) {
    return '(${_fmtDec(x, 2)}، ${_fmtDec(y, 2)})';
  }

  String _fmtPiMultiple(double mult) {
    if ((mult - 1).abs() < 1e-9) return 'ط';
    return '${_fmtDec(mult, 2)}ط';
  }

  Map<String, Object?> _coordinateDiagram(
    String alt,
    int ax,
    int ay,
    int bx,
    int by,
  ) {
    return <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'grid': <String, Object?>{
          'min_x': 30,
          'max_x': 290,
          'min_y': 30,
          'max_y': 190,
          'step': 20,
        },
        'points': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'أ',
            'x': 160 + (ax * 20),
            'y': 110 - (ay * 20),
            'label_ar': 'أ',
          },
          <String, Object?>{
            'id': 'ب',
            'x': 160 + (bx * 20),
            'y': 110 - (by * 20),
            'label_ar': 'ب',
          },
        ],
        'segments': <Map<String, Object?>>[
          <String, Object?>{'from': 'أ', 'to': 'ب'},
        ],
      },
      'diagram_alt_ar': alt,
    };
  }

  Map<String, Object?> _circleDiagram(String alt) {
    return <String, Object?>{
      'diagram': <String, Object?>{
        'width': 320,
        'height': 220,
        'points': <Map<String, Object?>>[
          <String, Object?>{'id': 'م', 'x': 160, 'y': 110, 'label_ar': 'م'},
          <String, Object?>{'id': 'أ', 'x': 240, 'y': 110, 'label_ar': 'أ'},
          <String, Object?>{'id': 'ب', 'x': 160, 'y': 30, 'label_ar': 'ب'},
          <String, Object?>{'id': 'ج', 'x': 95, 'y': 70, 'label_ar': 'ج'},
        ],
        'circles': <Map<String, Object?>>[
          <String, Object?>{'center': 'م', 'radius': 80},
        ],
        'segments': <Map<String, Object?>>[
          <String, Object?>{'from': 'م', 'to': 'أ'},
          <String, Object?>{'from': 'م', 'to': 'ب'},
          <String, Object?>{'from': 'ج', 'to': 'أ'},
          <String, Object?>{'from': 'ج', 'to': 'ب'},
        ],
        'angle_marks': <Map<String, Object?>>[
          <String, Object?>{'at': 'م', 'from': 'أ', 'to': 'ب', 'count': 1},
          <String, Object?>{'at': 'ج', 'from': 'أ', 'to': 'ب', 'count': 1},
        ],
        'arc_marks': <Map<String, Object?>>[
          <String, Object?>{
            'center': 'م',
            'radius': 68,
            'start_deg': 0,
            'end_deg': -90,
            'label_ar': 'القوس',
          },
        ],
      },
      'diagram_alt_ar': alt,
    };
  }

  Object _asSeededNumber(double n) {
    final rounded = n.roundToDouble();
    if ((n - rounded).abs() < 1e-9) return rounded.toInt();
    return n;
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserGeometryDiagramsReplayJsonByKey[key];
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

class _Choice {
  const _Choice({required this.label, required this.tag});

  final String label;
  final String tag;
}

class _SeededRng {
  _SeededRng(int seed) : _state = seed & 0xffffffff;

  int _state;

  double nextDouble() {
    var t = (_state += 0x6D2B79F5) & 0xffffffff;
    t = (((t ^ (t >> 15)) * (t | 1)) & 0xffffffff);
    t ^= t + ((((t ^ (t >> 7)) * (t | 61)) & 0xffffffff));
    final out = ((t ^ (t >> 14)) & 0xffffffff);
    return out / 4294967296;
  }
}
