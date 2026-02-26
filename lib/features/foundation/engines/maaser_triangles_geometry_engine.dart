import 'dart:convert';
import 'dart:math' as math;

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_triangles_geometry_replay.dart';

class MaaserTrianglesGeometryEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserTrianglesGeometry';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'tri_inequality_gate' => _triInequalityGate(context),
      'pythagoras_core' => _pythagorasCore(context),
      'pythagoras_triples' => _pythagorasTriples(context),
      'angle_side_decisions' => _angleSideDecisions(context),
      'special_45_45_90' => _special454590(context),
      'special_30_60_90' => _special306090(context),
      'radicals_pythagoras' => _radicalsPythagoras(context),
      'congruence_mapping' => _congruenceMapping(context),
      'similarity_proportions' => _similarityProportions(context),
      'area_height' => _areaHeight(context),
      'coordinate_triangles' => _coordinateTriangles(context),
      'parallels_midpoints_area' => _parallelsMidpointsArea(context),
      _ => _triInequalityGate(context),
    };
  }

  FoundationGeneratedItem _triInequalityGate(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'tri_ineq_validity_check',
      'tri_ineq_third_side_range',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
      ]),
    );

    if (templateId == 'tri_ineq_validity_check') {
      final pool = const <Map<String, Object>>[
        {'a': 3, 'b': 4, 'c': 8, 'valid': false},
        {'a': 5, 'b': 6, 'c': 10, 'valid': true},
        {'a': 7, 'b': 9, 'c': 16, 'valid': false},
        {'a': 6, 'b': 7, 'c': 11, 'valid': true},
      ];
      final pick = pool[_rngIntRange(rng, 0, pool.length - 1)];
      final a = pick['a'] as int;
      final b = pick['b'] as int;
      final c = pick['c'] as int;
      final valid = pick['valid'] as bool;
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: <String, Object?>{'ض١': a, 'ض٢': b, 'ض٣': c},
        promptAr:
            'هل يمكن تكوين مثلث من الأطوال ${_fmtIntAr(a)} و${_fmtIntAr(b)} و${_fmtIntAr(c)}؟',
        explanationAr: valid
            ? 'تحقق شرط مجموع كل ضلعين أكبر من الثالث.'
            : 'فشل شرط المتباينة لأن مجموع ضلعين ليس أكبر من الثالث.',
        choices: <_Choice>[
          _Choice(label: 'نعم يمكن', tag: valid ? 'OK' : 'خ_متباينة_مساواة'),
          _Choice(
            label: 'لا يمكن',
            tag: valid ? 'خ_متباينة_فحص_واحد_فقط' : 'OK',
          ),
          const _Choice(
            label: 'المعطيات غير كافية',
            tag: 'خ_متباينة_فحص_واحد_فقط',
          ),
          const _Choice(
            label: 'يعتمد على ترتيب الأطوال',
            tag: 'خ_متباينة_فحص_واحد_فقط',
          ),
        ],
        difficulty: 5,
      );
    }

    final a = _rngIntRange(rng, 4, 9);
    final b = _rngIntRange(rng, 5, 11);
    final low = (a - b).abs();
    final high = a + b;
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: <String, Object?>{'ض١': a, 'ض٢': b, 'أصغر': low, 'أكبر': high},
      promptAr:
          'إذا كان ضلعان في مثلث طولهما ${_fmtIntAr(a)} و${_fmtIntAr(b)}، فما المجال الصحيح لطول الضلع الثالث؟',
      explanationAr:
          'طول الضلع الثالث يقع بين فرق الضلعين ومجموعهما مع شرط صارم.',
      choices: <_Choice>[
        _Choice(
          label: 'أكبر من ${_fmtIntAr(low)} وأقل من ${_fmtIntAr(high)}',
          tag: 'OK',
        ),
        _Choice(label: 'أكبر من ${_fmtIntAr(high)} فقط', tag: 'خ_مجال_جمع_فقط'),
        _Choice(label: 'أقل من ${_fmtIntAr(low)} فقط', tag: 'خ_مجال_فرق_فقط'),
        _Choice(
          label: 'أكبر من ${_fmtIntAr(high)} وأقل من ${_fmtIntAr(low)}',
          tag: 'خ_مجال_عكس_الحدود',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _buildTriItem({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required String explanationAr,
    required List<_Choice> choices,
    required int difficulty,
    Map<String, Object?>? figure,
  }) {
    final unique = _uniqueChoiceLabels(choices);
    final shuffleRng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        '$templateId:shuffle',
      ]),
    );
    final shuffled = _shuffleChoices(unique, shuffleRng);
    final correctIndex = shuffled.indexWhere((c) => c.tag == 'OK');
    final fig = figure ?? _triGenericFigure();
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
      figureSvg: fig['svg'] as String,
      figureAltAr: fig['alt'] as String,
      figureMeta: fig['meta'] as Map<String, Object?>,
    );
  }

  List<_Choice> _uniqueChoiceLabels(List<_Choice> raw) {
    final seen = <String>{};
    final out = <_Choice>[];
    for (final c in raw) {
      var label = c.label.trim();
      var idx = 1;
      while (seen.contains(label)) {
        label = '${c.label.trim()} ${_toArabicDigits(idx)}';
        idx += 1;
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
    return '$sign${_toArabicDigits(n.abs())}';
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

  Map<String, Object?> _triGenericFigure() {
    return _triangleGenericFigure(const <String>[], withLabels: false);
  }

  Map<String, Object?> _triangleGenericFigure(
    List<String> labels, {
    bool withLabels = true,
  }) {
    final a = labels.isNotEmpty ? labels[0] : '';
    final b = labels.length > 1 ? labels[1] : '';
    final c = labels.length > 2 ? labels[2] : '';
    const alt = 'شكل مثلث عام يربط ثلاث نقاط';
    final body = StringBuffer()
      ..write(
        '<polygon points="55,175 260,175 165,45" stroke="#123a57" stroke-width="2" fill="none" fill-opacity="1" />',
      )
      ..write(
        '<circle cx="55" cy="175" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<circle cx="260" cy="175" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<circle cx="165" cy="45" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      );
    if (withLabels) {
      body
        ..write(
          '<text x="48" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$a</text>',
        )
        ..write(
          '<text x="272" y="185" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$b</text>',
        )
        ..write(
          '<text x="166" y="30" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$c</text>',
        );
    }
    return <String, Object?>{
      'svg':
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 220" role="img" aria-label="$alt">${body.toString()}</svg>',
      'alt': alt,
      'meta': <String, Object?>{
        'kind': 'triangle_generic',
        if (withLabels) 'labels_ar': labels,
      },
    };
  }

  Map<String, Object?> _parallelTrianglesFigure(
    List<String> labels, {
    bool withPoints = false,
  }) {
    final a = labels.isNotEmpty ? labels[0] : '';
    final b = labels.length > 1 ? labels[1] : '';
    final c = labels.length > 2 ? labels[2] : '';
    final d = labels.length > 3 ? labels[3] : '';
    final e = labels.length > 4 ? labels[4] : '';
    const alt = 'مثلث مع مستقيمين متوازيين ونقط منتصفة';
    final body = StringBuffer()
      ..write(
        '<line x1="70" y1="180" x2="250" y2="180" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="95" y1="120" x2="225" y2="120" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="160" y1="35" x2="70" y2="180" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="160" y1="35" x2="250" y2="180" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="160" y1="35" x2="95" y2="120" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="160" y1="35" x2="225" y2="120" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<circle cx="95" cy="120" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<circle cx="225" cy="120" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<text x="160" y="20" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$a</text>',
      )
      ..write(
        '<text x="60" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$b</text>',
      )
      ..write(
        '<text x="260" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$c</text>',
      );
    if (withPoints) {
      body
        ..write(
          '<text x="87" y="108" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$d</text>',
        )
        ..write(
          '<text x="233" y="108" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$e</text>',
        );
    }
    return <String, Object?>{
      'svg':
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 220" role="img" aria-label="$alt">${body.toString()}</svg>',
      'alt': alt,
      'meta': <String, Object?>{
        'kind': 'parallel_lines_triangles',
        'labels_ar': labels,
      },
    };
  }

  Map<String, Object?> _shadedAreaFigure(List<String> labels) {
    final a = labels.isNotEmpty ? labels[0] : '';
    final b = labels.length > 1 ? labels[1] : '';
    final c = labels.length > 2 ? labels[2] : '';
    const alt = 'مثلث مع جزء مظلل للمقارنة المساحية';
    final body = StringBuffer()
      ..write(
        '<polygon points="60,180 250,180 160,40" stroke="#123a57" stroke-width="2" fill="none" fill-opacity="1" />',
      )
      ..write(
        '<polygon points="120,180 200,180 160,115" stroke="#123a57" stroke-width="2" fill="#0ea5a3" fill-opacity="0.25" />',
      )
      ..write(
        '<line x1="160" y1="40" x2="160" y2="180" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<text x="50" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$a</text>',
      )
      ..write(
        '<text x="262" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$b</text>',
      )
      ..write(
        '<text x="160" y="28" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$c</text>',
      );
    return <String, Object?>{
      'svg':
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 220" role="img" aria-label="$alt">${body.toString()}</svg>',
      'alt': alt,
      'meta': <String, Object?>{
        'kind': 'shaded_area_composite',
        'labels_ar': labels,
      },
    };
  }

  Map<String, Object?> _coordinateFigure(
    List<String> labels, {
    bool withPoints = false,
  }) {
    final a = labels.isNotEmpty ? labels[0] : '';
    final b = labels.length > 1 ? labels[1] : '';
    final c = labels.length > 2 ? labels[2] : '';
    final d = labels.length > 3 ? labels[3] : '';
    final e = labels.length > 4 ? labels[4] : '';
    const alt = 'شبكة إحداثيات مع مثلث ومحوري السين والصاد';
    final body = StringBuffer();
    for (var x = 40; x <= 280; x += 30) {
      body.write(
        '<line x1="$x" y1="30" x2="$x" y2="190" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      );
    }
    for (var y = 30; y <= 190; y += 30) {
      body.write(
        '<line x1="40" y1="$y" x2="280" y2="$y" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      );
    }
    body
      ..write(
        '<line x1="40" y1="190" x2="280" y2="190" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<line x1="40" y1="190" x2="40" y2="30" stroke="#123a57" stroke-width="2" stroke-linecap="round" />',
      )
      ..write(
        '<text x="286" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">س</text>',
      )
      ..write(
        '<text x="40" y="20" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">ص</text>',
      )
      ..write(
        '<polygon points="70,170 250,170 130,80" stroke="#123a57" stroke-width="2" fill="none" fill-opacity="1" />',
      )
      ..write(
        '<text x="60" y="178" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$a</text>',
      )
      ..write(
        '<text x="260" y="178" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$b</text>',
      )
      ..write(
        '<text x="130" y="68" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$c</text>',
      );
    if (withPoints) {
      body
        ..write(
          '<text x="95" y="108" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$d</text>',
        )
        ..write(
          '<text x="225" y="108" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$e</text>',
        );
    }
    return <String, Object?>{
      'svg':
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 220" role="img" aria-label="$alt">${body.toString()}</svg>',
      'alt': alt,
      'meta': <String, Object?>{
        'kind': 'coordinate_grid_triangle',
        'labels_ar': labels,
      },
    };
  }

  Map<String, Object?> _triangleIsoscelesFigure(List<String> labels) {
    final base = _triangleGenericFigure(labels, withLabels: true);
    final svg = (base['svg'] as String).replaceFirst(
      '</svg>',
      '<line x1="106" y1="120" x2="114" y2="112" stroke="#123a57" stroke-width="2" stroke-linecap="round" />'
          '<line x1="201" y1="120" x2="209" y2="112" stroke="#123a57" stroke-width="2" stroke-linecap="round" />'
          '</svg>',
    );
    return <String, Object?>{
      'svg': svg,
      'alt': 'مثلث متساوي الساقين مع علامتي تساو',
      'meta': <String, Object?>{
        'kind': 'triangle_isosceles',
        'labels_ar': labels,
      },
    };
  }

  FoundationGeneratedItem _pythagorasCore(FoundationGenerationContext context) {
    const templates = <String>[
      'pyth_identify_hypotenuse',
      'pyth_find_hypotenuse_numeric',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
      ]),
    );

    if (templateId == 'pyth_identify_hypotenuse') {
      final labels = _pickLabels(context.seed + context.stepIndex, 3);
      final a = labels[0];
      final b = labels[1];
      final c = labels[2];
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: <String, Object?>{'رأس١': a, 'رأس٢': b, 'رأس٣': c},
        promptAr: 'في الشكل، أي ضلع هو الوتر؟',
        explanationAr: 'الوتر يقابل الزاوية القائمة مباشرة.',
        choices: <_Choice>[
          _Choice(label: '$b$c', tag: 'OK'),
          _Choice(label: '$a$b', tag: 'خ_وتر_غير_محدد'),
          _Choice(label: '$a$c', tag: 'خ_وتر_غير_محدد'),
          _Choice(label: '$c$b$a', tag: 'خ_وتر_غير_محدد'),
        ],
        difficulty: 5,
        figure: _triangleRightFigure(labels),
      );
    }

    const legsPool = <Map<String, int>>[
      {'a': 6, 'b': 8},
      {'a': 5, 'b': 12},
      {'a': 9, 'b': 12},
    ];
    final legs = legsPool[_rngIntRange(rng, 0, 2)];
    final a = legs['a']!;
    final b = legs['b']!;
    final h = math.sqrt((a * a + b * b).toDouble());
    final labels = _pickLabels(context.seed + 13, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: <String, Object?>{
        'ساق١': a,
        'ساق٢': b,
        'وتر': h == h.roundToDouble() ? h.toInt() : h,
      },
      promptAr:
          'في مثلث قائم إذا كان طول الساقين ${_fmtIntAr(a)} و${_fmtIntAr(b)} فكم طول الوتر؟',
      explanationAr: 'نطبق فيثاغورس: الوتر تربيعه يساوي مجموع تربيعي الساقين.',
      choices: <_Choice>[
        _Choice(label: _fmtDecAr(h, 0), tag: 'OK'),
        _Choice(label: _fmtIntAr(a + b), tag: 'خ_فيثاغورس_جمع_بدل_تربيع'),
        _Choice(
          label: _fmtDecAr(math.sqrt((a + b).toDouble()), 2),
          tag: 'خ_جذر_بدون_تربيع',
        ),
        _Choice(label: _fmtIntAr((a - b).abs()), tag: 'خ_فيثاغورس_جمع_بدل_طرح'),
      ],
      difficulty: 6,
      figure: _triangleRightFigure(labels),
    );
  }

  List<String> _pickLabels(int seed, int count) {
    const labels = <String>[
      'أ',
      'ب',
      'ج',
      'د',
      'هـ',
      'و',
      'ز',
      'ح',
      'ط',
      'ي',
      'ك',
      'ل',
      'م',
      'ن',
      'س',
      'ص',
      'ع',
      'ف',
      'ق',
      'ر',
      'ش',
      'ت',
    ];
    final span = labels.length - count;
    final start = span <= 0 ? 0 : seed % span;
    return labels.sublist(start, start + count);
  }

  String _fmtDecAr(double n, int dp) {
    final p = math.pow(10, dp).toDouble();
    final rounded = ((n * p).round()) / p;
    final sign = rounded < 0 ? '−' : '';
    final fixed = rounded.abs().toStringAsFixed(dp);
    final parts = fixed.split('.');
    final whole = _toArabicDigits(parts[0]);
    final frac = parts.length > 1
        ? parts[1].replaceAll(RegExp(r'0+$'), '')
        : '';
    if (frac.isEmpty) {
      return '$sign$whole';
    }
    return '$sign$whole٫${_toArabicDigits(frac)}';
  }

  String _fmtFracAr(int a, int b) {
    return '${_fmtIntAr(a)}⁄${_fmtIntAr(b)}';
  }

  Map<String, Object?> _triangleRightFigure(
    List<String> labels, {
    bool withLabels = true,
  }) {
    final a = labels.isNotEmpty ? labels[0] : '';
    final b = labels.length > 1 ? labels[1] : '';
    final c = labels.length > 2 ? labels[2] : '';
    const alt = 'مثلث قائم مع علامة زاوية قائمة';
    final body = StringBuffer()
      ..write(
        '<polygon points="60,180 250,180 60,60" stroke="#123a57" stroke-width="2" fill="none" fill-opacity="1" />',
      )
      ..write(
        '<rect x="68" y="162" width="10" height="10" stroke="#0f766e" stroke-width="2" fill="none" />',
      )
      ..write(
        '<circle cx="60" cy="180" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<circle cx="250" cy="180" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      )
      ..write(
        '<circle cx="60" cy="60" r="3.5" fill="#0f766e" stroke="#0f766e" stroke-width="1" />',
      );
    if (withLabels) {
      body
        ..write(
          '<text x="48" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$a</text>',
        )
        ..write(
          '<text x="262" y="190" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$b</text>',
        )
        ..write(
          '<text x="48" y="48" fill="#123a57" font-size="13" font-weight="700" text-anchor="middle" dominant-baseline="middle">$c</text>',
        );
    }
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 220" role="img" aria-label="$alt">${body.toString()}</svg>';
    return <String, Object?>{
      'svg': svg,
      'alt': alt,
      'meta': <String, Object?>{
        'kind': 'triangle_right',
        if (withLabels) 'labels_ar': labels,
      },
    };
  }

  FoundationGeneratedItem _pythagorasTriples(
    FoundationGenerationContext context,
  ) {
    const templates = <String>['triple_recognition', 'triple_scale'];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
      ]),
    );

    if (templateId == 'triple_recognition') {
      const pool = <Map<String, Object>>[
        {
          's': <int>[8, 15, 17],
          'ok': true,
        },
        {
          's': <int>[9, 12, 15],
          'ok': true,
        },
        {
          's': <int>[7, 9, 12],
          'ok': false,
        },
        {
          's': <int>[10, 14, 18],
          'ok': false,
        },
      ];
      final pick = pool[_rngIntRange(rng, 0, pool.length - 1)];
      final s = pick['s']! as List<int>;
      final ok = pick['ok']! as bool;
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: <String, Object?>{'أ': s[0], 'ب': s[1], 'ج': s[2]},
        promptAr:
            'هل الأطوال ${_fmtIntAr(s[0])} و${_fmtIntAr(s[1])} و${_fmtIntAr(s[2])} تشكل ثلاثية فيثاغورس؟',
        explanationAr:
            'الثلاثية الصحيحة تحقق مربع الأكبر يساوي مجموع مربعي العددين الآخرين.',
        choices: <_Choice>[
          _Choice(label: 'نعم', tag: ok ? 'OK' : 'خ_ثلاثيات_خليط'),
          _Choice(label: 'لا', tag: ok ? 'خ_ثلاثيات_وتر_خطأ' : 'OK'),
          const _Choice(
            label: 'فقط إذا كانت متساوية',
            tag: 'خ_ثلاثيات_مضاعف_غير_متسق',
          ),
          const _Choice(label: 'المعطيات غير كافية', tag: 'خ_قرار_كفاية_متسرع'),
        ],
        difficulty: 5,
        figure: _triangleRightFigure(const <String>[], withLabels: false),
      );
    }

    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'مضاعف': 3},
      promptAr:
          'إذا كانت الثلاثية الأصلية ثلاثة أربعة خمسة، فما الوتر عند ضرب جميع الأطوال في ثلاثة؟',
      explanationAr: 'الضرب في نفس العامل يحافظ على العلاقة ويضرب الوتر أيضا.',
      choices: const <_Choice>[
        _Choice(label: '١٥', tag: 'OK'),
        _Choice(label: '١٢', tag: 'خ_ثلاثيات_وتر_خطأ'),
        _Choice(label: '٩', tag: 'خ_ثلاثيات_مضاعف_غير_متسق'),
        _Choice(label: '١٠', tag: 'خ_ثلاثيات_خليط'),
      ],
      difficulty: 5,
      figure: _triangleRightFigure(const <String>[], withLabels: false),
    );
  }

  FoundationGeneratedItem _angleSideDecisions(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'angle_side_same_triangle_compare',
      'data_sufficiency_two_triangles_no_bridge',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];

    if (templateId == 'angle_side_same_triangle_compare') {
      final labels = _pickLabels(context.seed + 23, 3);
      final a = labels[0];
      final b = labels[1];
      final c = labels[2];
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'زاوية_ب': 80, 'زاوية_ج': 45},
        promptAr:
            'في المثلث $a$b$c إذا كانت ∠$a$b$c أكبر من ∠$a$c$b فأي ضلع أكبر؟',
        explanationAr: 'الضلع المقابل للزاوية الأكبر يكون أكبر طولا.',
        choices: <_Choice>[
          _Choice(label: '$a$c', tag: 'OK'),
          _Choice(label: '$a$b', tag: 'خ_مقابلة_زاوية_خطأ'),
          _Choice(label: '$b$c', tag: 'خ_أكبر_يقابل_أصغر'),
          const _Choice(label: 'لا يمكن المقارنة', tag: 'خ_قرار_كفاية_متسرع'),
        ],
        difficulty: 6,
        figure: _triangleGenericFigure(labels, withLabels: true),
      );
    }

    final labels = _pickLabels(context.seed + 27, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'حالة': 1},
      promptAr:
          'لدينا مثلثان بزاويتين متساويتين فقط دون ضلع رابط. هل تكفي المعطيات للمقارنة الدقيقة بين طولين غير متناظرين؟',
      explanationAr:
          'زاويتان فقط قد تثبتان تشابها نسبيا لكن لا تكفيان لكل مقارنة مطلقة دون جسر إضافي.',
      choices: const <_Choice>[
        _Choice(label: 'المعطيات غير كافية', tag: 'OK'),
        _Choice(label: 'نعم تكفي', tag: 'خ_قرار_كفاية_متسرع'),
        _Choice(
          label: 'نعم بسبب التشابه المؤكد',
          tag: 'خ_افتراض_تشابه_بدون_مبرر',
        ),
        _Choice(label: 'نعم بسبب التطابق', tag: 'خ_افتراض_تشابه_بدون_مبرر'),
      ],
      difficulty: 7,
      figure: _parallelTrianglesFigure(labels),
    );
  }

  FoundationGeneratedItem _special454590(FoundationGenerationContext context) {
    const templates = <String>[
      'isosceles_right_identification',
      'compute_using_sqrt2',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];

    if (templateId == 'isosceles_right_identification') {
      final labels = _pickLabels(context.seed + 29, 3);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'نوع': 1},
        promptAr: 'في مثلث قائم ومتساوي الساقين، ما قياس كل زاوية حادة؟',
        explanationAr: 'الزاويتان الحادتان متساويتان ومجموعهما تسعون.',
        choices: const <_Choice>[
          _Choice(label: '٤٥ درجة', tag: 'OK'),
          _Choice(label: '٣٠ درجة', tag: 'خ_٤٥٤٥٩٠_عدم_تمييز'),
          _Choice(label: '٦٠ درجة', tag: 'خ_٤٥٤٥٩٠_عدم_تمييز'),
          _Choice(label: '٩٠ درجة', tag: 'خ_وتر_غير_محدد'),
        ],
        difficulty: 5,
        figure: _triangleIsoscelesFigure(labels),
      );
    }

    const leg = 6;
    final labels = _pickLabels(context.seed + 31, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'ساق': leg},
      promptAr:
          'في مثلث ٤٥ ٤٥ ٩٠ إذا كانت الساق ${_fmtIntAr(leg)} فما طول الوتر؟',
      explanationAr: 'في هذا المثلث الوتر = الساق × جذر اثنين.',
      choices: const <_Choice>[
        _Choice(label: '٦√٢', tag: 'OK'),
        _Choice(label: '٦÷√٢', tag: 'خ_جذر٢_مقلوب'),
        _Choice(label: '٦×٢', tag: 'خ_ضرب_بدل_قسمة'),
        _Choice(label: '٦×√٣', tag: 'خ_إنطاق_المقام_خطأ'),
      ],
      difficulty: 6,
      figure: _triangleRightFigure(labels),
    );
  }

  FoundationGeneratedItem _special306090(FoundationGenerationContext context) {
    const templates = <String>[
      'ratio_from_hypotenuse',
      'rationalization_required',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];

    if (templateId == 'ratio_from_hypotenuse') {
      const hyp = 10;
      final labels = _pickLabels(context.seed + 37, 3);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'وتر': hyp},
        promptAr:
            'في مثلث ٣٠ ٦٠ ٩٠ إذا كان الوتر ${_fmtIntAr(hyp)} فما طول الضلع المقابل لزاوية ٣٠؟',
        explanationAr: 'الضلع المقابل لزاوية ثلاثين يساوي نصف الوتر.',
        choices: const <_Choice>[
          _Choice(label: '٥', tag: 'OK'),
          _Choice(label: '١٠', tag: 'خ_٣٠٦٠٩٠_نصف_غير_صحيح'),
          _Choice(label: '٥√٣', tag: 'خ_٣٠٦٠٩٠_نسبة_مقلوبة'),
          _Choice(label: '٢٠', tag: 'خ_ضرب_بدل_قسمة'),
        ],
        difficulty: 6,
        figure: _triangleRightFigure(labels),
      );
    }

    final labels = _pickLabels(context.seed + 41, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'قيمة': 8},
      promptAr:
          'إذا كان الوتر في مثلث ٣٠ ٦٠ ٩٠ يساوي ٨، فأي صيغة تمثل الساق القصيرة عند كتابتها بكسر مقامه منطق؟',
      explanationAr: 'الساق القصيرة نصف الوتر مباشرة.',
      choices: <_Choice>[
        _Choice(label: _fmtFracAr(8, 2), tag: 'OK'),
        _Choice(label: _fmtFracAr(2, 8), tag: 'خ_٣٠٦٠٩٠_نسبة_مقلوبة'),
        _Choice(label: _fmtFracAr(8, 3), tag: 'خ_إنطاق_المقام_خطأ'),
        _Choice(label: _fmtIntAr(8), tag: 'خ_٣٠٦٠٩٠_نصف_غير_صحيح'),
      ],
      difficulty: 6,
      figure: _triangleRightFigure(labels),
    );
  }

  FoundationGeneratedItem _radicalsPythagoras(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'square_radical_correctly',
      'pyth_with_radicals',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];

    if (templateId == 'square_radical_correctly') {
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'معامل': 4},
        promptAr: 'ما قيمة (٤√٢)² ؟',
        explanationAr: 'نربع المعامل ونربع الجذر، فينتج ١٦ × ٢ = ٣٢.',
        choices: const <_Choice>[
          _Choice(label: '٣٢', tag: 'OK'),
          _Choice(label: '١٦√٢', tag: 'خ_تربيع_المعامل_فقط'),
          _Choice(label: '٨', tag: 'خ_تربيع_الجذر_خطأ'),
          _Choice(label: '٦', tag: 'خ_جمع_داخل_التربيع'),
        ],
        difficulty: 6,
        figure: _triangleGenericFigure(const <String>[], withLabels: false),
      );
    }

    final labels = _pickLabels(context.seed + 47, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'ساق١': 3, 'ساق٢': 3},
      promptAr: 'في مثلث قائم طول كل ساق فيه ٣، ما طول الوتر؟',
      explanationAr: 'الوتر = جذر(٩ + ٩) = جذر ١٨ = ٣ جذر ٢.',
      choices: const <_Choice>[
        _Choice(label: '٣√٢', tag: 'OK'),
        _Choice(label: '٦', tag: 'خ_فيثاغورس_جمع_بدل_طرح'),
        _Choice(label: '٣', tag: 'خ_تبسيط_جذر_خطأ'),
        _Choice(label: '√١٨', tag: 'خ_تربيع_الجذر_خطأ'),
      ],
      difficulty: 7,
      figure: _triangleRightFigure(labels),
    );
  }

  FoundationGeneratedItem _congruenceMapping(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'read_marks_and_match_vertices',
      'compute_unknown_angle_180',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    if (templateId == 'read_marks_and_match_vertices') {
      final labels = _pickLabels(context.seed + 53, 3);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'ترتيب': 1},
        promptAr:
            'إذا كان ترتيب التطابق هو أ ب ج يطابق د هـ و، فما الزاوية المناظرة لزاوية ب؟',
        explanationAr: 'الترتيب الحرفي يحدد المناظرة مباشرة.',
        choices: const <_Choice>[
          _Choice(label: 'هـ', tag: 'OK'),
          _Choice(label: 'د', tag: 'خ_تطابق_ترتيب_مقلوب'),
          _Choice(label: 'و', tag: 'خ_تطابق_ترتيب_مقلوب'),
          _Choice(label: 'لا يمكن', tag: 'خ_إشارة_مُهملة'),
        ],
        difficulty: 6,
        figure: _triangleIsoscelesFigure(labels),
      );
    }

    final labels = _pickLabels(context.seed + 59, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'زاويتان': 50},
      promptAr:
          'زاويتان في مثلث متطابق قياس كل منهما ٥٠، فما قياس الزاوية الثالثة؟',
      explanationAr: 'مجموع زوايا أي مثلث يساوي ١٨٠ درجة.',
      choices: const <_Choice>[
        _Choice(label: '٨٠', tag: 'OK'),
        _Choice(label: '١٠٠', tag: 'خ_مجموع_زوايا_غير_١٨٠'),
        _Choice(label: '٥٠', tag: 'خ_إشارة_مُهملة'),
        _Choice(label: '٩٠', tag: 'خ_تطابق_ترتيب_مقلوب'),
      ],
      difficulty: 6,
      figure: _triangleIsoscelesFigure(labels),
    );
  }

  FoundationGeneratedItem _similarityProportions(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'identify_similarity_case',
      'solve_proportion_cross_multiply',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    if (templateId == 'identify_similarity_case') {
      final labels = _pickLabels(context.seed + 61, 3);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'حالة': 1},
        promptAr:
            'مثلثان لهما زاويتان متساويتان كل على حدة. ما الحالة المناسبة؟',
        explanationAr:
            'تساوي زاويتين متناظرتين يكفي لإثبات التشابه بحالة زاوية زاوية.',
        choices: const <_Choice>[
          _Choice(label: 'تشابه بحالة زاوية زاوية', tag: 'OK'),
          _Choice(
            label: 'تشابه بحالة ضلع ضلع زاوية دون زاوية معلومة',
            tag: 'خ_SAS_بدون_زاوية',
          ),
          _Choice(
            label: 'لا تشابه لأن زاوية واحدة تكفي',
            tag: 'خ_AA_غير_مكتمل',
          ),
          _Choice(label: 'تطابق مباشر', tag: 'خ_افتراض_تشابه_بدون_مبرر'),
        ],
        difficulty: 6,
        figure: _parallelTrianglesFigure(labels),
      );
    }

    final labels = _pickLabels(context.seed + 67, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'س': 4},
      promptAr: 'حل التناسب: ٢س⁄٣ = ٨⁄٣',
      explanationAr: 'بما أن المقامان متساويان نساوي البسطين مباشرة.',
      choices: const <_Choice>[
        _Choice(label: '٤', tag: 'OK'),
        _Choice(label: '٦', tag: 'خ_ضرب_تبادلي_خطأ'),
        _Choice(label: '٢', tag: 'خ_تشابه_نسبة_مقلوبة'),
        _Choice(label: '٨', tag: 'خ_ضرب_تبادلي_خطأ'),
      ],
      difficulty: 6,
      figure: _parallelTrianglesFigure(labels),
    );
  }

  FoundationGeneratedItem _areaHeight(FoundationGenerationContext context) {
    const templates = <String>[
      'basic_area_half_base_height',
      'external_height_extension',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    if (templateId == 'basic_area_half_base_height') {
      const base = 12;
      const h = 7;
      final labels = _pickLabels(context.seed + 71, 3);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'قاعدة': base, 'ارتفاع': h},
        promptAr:
            'مثلث قاعدته ${_fmtIntAr(base)} وارتفاعه ${_fmtIntAr(h)}. ما مساحته؟',
        explanationAr: 'المساحة = نصف القاعدة × الارتفاع العمودي.',
        choices: const <_Choice>[
          _Choice(label: '٤٢', tag: 'OK'),
          _Choice(label: '٨٤', tag: 'خ_مساحة_بدون_نصف'),
          _Choice(label: '٩', tag: 'خ_قاعدة_خطأ'),
          _Choice(label: '١٩', tag: 'خ_ارتفاع_ليس_عمودي'),
        ],
        difficulty: 6,
        figure: _triangleGenericFigure(labels, withLabels: true),
      );
    }

    final labels = _pickLabels(context.seed + 73, 3);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'قاعدة': 10, 'ارتفاع_خارجي': 6},
      promptAr:
          'عند امتداد القاعدة خارج المثلث وكان الارتفاع عموديا على الامتداد، هل يجوز استخدامه في حساب المساحة؟',
      explanationAr:
          'الارتفاع قد يقع خارج المثلث لكنه يبقى صحيحا إذا كان عموديا على خط القاعدة.',
      choices: const <_Choice>[
        _Choice(label: 'نعم إذا كان عموديا على خط القاعدة', tag: 'OK'),
        _Choice(
          label: 'لا لأن الارتفاع يجب أن يبقى داخل المثلث',
          tag: 'خ_ارتفاع_داخل_دائماً',
        ),
        _Choice(label: 'نعم دون شرط', tag: 'خ_ارتفاع_ليس_عمودي'),
        _Choice(
          label: 'المساحة تساوي القاعدة في الارتفاع دون نصف',
          tag: 'خ_مساحة_بدون_نصف',
        ),
      ],
      difficulty: 7,
      figure: _shadedAreaFigure(labels),
    );
  }

  FoundationGeneratedItem _coordinateTriangles(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'area_from_coordinates_axis_aligned',
      'find_missing_point_equilateral',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    if (templateId == 'area_from_coordinates_axis_aligned') {
      final labels = _pickLabels(context.seed + 79, 5);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'قاعدة': 8, 'ارتفاع': 5},
        promptAr:
            'في شبكة إحداثية إذا كانت القاعدة ٨ والارتفاع ٥ فما مساحة المثلث؟',
        explanationAr: 'المساحة = نصف حاصل ضرب القاعدة في الارتفاع.',
        choices: const <_Choice>[
          _Choice(label: '٢٠', tag: 'OK'),
          _Choice(label: '٤٠', tag: 'خ_نصف_مفقود'),
          _Choice(label: '١٣', tag: 'خ_قاعدة_خطأ'),
          _Choice(label: '١٦', tag: 'خ_ارتفاع_ليس_عمودي'),
        ],
        difficulty: 6,
        figure: _coordinateFigure(labels, withPoints: true),
      );
    }

    final labels = _pickLabels(context.seed + 83, 5);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'ضلع': 4},
      promptAr: 'في مثلث متطابق الأضلاع طول ضلعه ٤، ما ارتفاعه؟',
      explanationAr: 'ارتفاع متطابق الأضلاع يساوي نصف الضلع في جذر ثلاثة.',
      choices: const <_Choice>[
        _Choice(label: '٢√٣', tag: 'OK'),
        _Choice(label: '٤√٣', tag: 'خ_تبسيط_جذر_خطأ'),
        _Choice(label: '√١٢', tag: 'خ_إحداثي_سيني_خطأ'),
        _Choice(label: '٤', tag: 'خ_قاعدة_خطأ'),
      ],
      difficulty: 7,
      figure: _coordinateFigure(labels, withPoints: true),
    );
  }

  FoundationGeneratedItem _parallelsMidpointsArea(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'same_height_area_ratio',
      'insufficient_data_gate',
    ];
    final templateId =
        templates[_rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              'tpl',
            ]) %
            templates.length];
    if (templateId == 'same_height_area_ratio') {
      final labels = _pickLabels(context.seed + 89, 5);
      return _buildTriItem(
        context: context,
        templateId: templateId,
        params: const <String, Object?>{'قاعدة١': 4, 'قاعدة٢': 10},
        promptAr:
            'مثلثان بين مستقيمين متوازيين ولهما نفس الارتفاع، قاعدتاهما ٤ و١٠. ما نسبة المساحتين الأولى إلى الثانية؟',
        explanationAr: 'مع ثبات الارتفاع تتناسب المساحة مباشرة مع القاعدة.',
        choices: <_Choice>[
          _Choice(label: _fmtFracAr(2, 5), tag: 'OK'),
          _Choice(label: _fmtFracAr(5, 2), tag: 'خ_نسبة_مساحات_مقلوبة'),
          const _Choice(label: '١', tag: 'خ_افتراض_توازي'),
          _Choice(label: _fmtFracAr(4, 9), tag: 'خ_ارتفاع_غير_ثابت'),
        ],
        difficulty: 7,
        figure: _parallelTrianglesFigure(labels, withPoints: false),
      );
    }

    final labels = _pickLabels(context.seed + 97, 5);
    return _buildTriItem(
      context: context,
      templateId: templateId,
      params: const <String, Object?>{'حالة': 2},
      promptAr:
          'يوجد شكل يحوي نقاطا على ضلعين دون علامة منتصف أو توازي، هل تكفي المعطيات لاستخراج نسبة مساحة محددة؟',
      explanationAr:
          'لا بد من معطى صريح يثبت التوازي أو المنتصف قبل قرار النسبة.',
      choices: const <_Choice>[
        _Choice(label: 'المعطيات غير كافية', tag: 'OK'),
        _Choice(label: 'نعم لأن أي نقطة تعني منتصف', tag: 'خ_افتراض_منتصف'),
        _Choice(
          label: 'نعم لأن الخطين متوازيان تلقائيا',
          tag: 'خ_افتراض_توازي',
        ),
        _Choice(label: 'نعم دائما', tag: 'خ_قرار_كفاية_متسرع'),
      ],
      difficulty: 7,
      figure: _parallelTrianglesFigure(labels, withPoints: true),
    );
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserTrianglesGeometryReplayJsonByKey[key];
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
    _state = (_state + 0x6D2B79F5) & 0xffffffff;
    var t = _state;
    t = (t ^ (t >>> 15)) * (t | 1);
    t &= 0xffffffff;
    t ^= t + ((t ^ (t >>> 7)) * (t | 61));
    t &= 0xffffffff;
    final out = ((t ^ (t >>> 14)) & 0xffffffff) / 4294967296.0;
    return out;
  }
}
