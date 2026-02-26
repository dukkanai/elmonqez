import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_rectangle_replay.dart';

class MaaserRectangleEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserRectangle';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'rect_area_perimeter' => _rectAreaPerimeter(context),
      'rect_dimensions_from_constraints' => _rectDimensionsFromConstraints(
        context,
      ),
      'rect_diagonals_pythagoras' => _rectDiagonalsPythagoras(context),
      'rect_partitions_shading' => _rectPartitionsShading(context),
      'rect_angles_quadrilaterals' => _rectAnglesQuadrilaterals(context),
      'rect_composites_counting' => _rectCompositesCounting(context),
      _ => _rectAreaPerimeter(context),
    };
  }

  FoundationGeneratedItem _rectAreaPerimeter(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'area_mul',
      'perimeter_double',
      'half_perimeter',
      'two_laps',
      'decimal_mul_compare',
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

    switch (templateId) {
      case 'area_mul':
        final l = _rngIntRange(rng, 6, 14);
        final w = _rngIntRange(rng, 3, 9);
        final area = l * w;
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'area': area,
            'diagram': <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'vertices',
              'length_ar': 'ل=${_fmtIntAr(l)}',
              'width_ar': 'ع=${_fmtIntAr(w)}',
            },
            'diagram_alt_ar': 'مستطيل مع الطول والعرض',
          },
          promptAr:
              'مستطيل طوله ${_fmtIntAr(l)} وعرضه ${_fmtIntAr(w)}. ما مساحته؟',
          explanationAr: 'المساحة تساوي الطول في العرض.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr(area), tag: 'OK'),
            _Choice(label: _fmtIntAr(2 * (l + w)), tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: _fmtIntAr(l + w), tag: 'خ_نصف_المحيط_خاطئ'),
            _Choice(label: _fmtIntAr(l * 2 + w), tag: 'خ_خلط_مساحة_محيط'),
          ],
          difficulty: 5,
        );
      case 'perimeter_double':
        final l = _rngIntRange(rng, 8, 16);
        final w = _rngIntRange(rng, 2, 7);
        final p = 2 * (l + w);
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'p': p,
            'diagram': <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'vertices',
              'length_ar': 'ل=${_fmtIntAr(l)}',
              'width_ar': 'ع=${_fmtIntAr(w)}',
            },
            'diagram_alt_ar': 'مستطيل مع قياسات',
          },
          promptAr:
              'ما محيط مستطيل طوله ${_fmtIntAr(l)} وعرضه ${_fmtIntAr(w)}؟',
          explanationAr: 'المحيط = اثنان × مجموع الطول والعرض.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr(p), tag: 'OK'),
            _Choice(label: _fmtIntAr(l + w), tag: 'خ_نسيان_الضرب_في_٢_للمحيط'),
            _Choice(label: _fmtIntAr(l * w), tag: 'خ_خلط_مساحة_محيط'),
            _Choice(
              label: _fmtIntAr(2 * l + w),
              tag: 'خ_نسيان_الضرب_في_٢_للمحيط',
            ),
          ],
          difficulty: 5,
        );
      case 'half_perimeter':
        final l = _rngIntRange(rng, 7, 12);
        final w = _rngIntRange(rng, 3, 8);
        final p = 2 * (l + w);
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'p': p,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل',
          },
          promptAr: 'محيط مستطيل يساوي ${_fmtIntAr(p)}. ما قيمة الطول + العرض؟',
          explanationAr: 'نصف المحيط يساوي الطول + العرض.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr(p ~/ 2), tag: 'OK'),
            _Choice(label: _fmtIntAr(p), tag: 'خ_نصف_المحيط_خاطئ'),
            _Choice(label: _fmtIntAr((p ~/ 2) + 1), tag: 'خ_نصف_المحيط_خاطئ'),
            _Choice(label: _fmtIntAr(p ~/ 4), tag: 'خ_تطبيق_واحد_ونصف_خطأ'),
          ],
          difficulty: 6,
        );
      case 'two_laps':
        final l = _rngIntRange(rng, 6, 10);
        final w = _rngIntRange(rng, 4, 7);
        final p = 2 * (l + w);
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'p': p,
            'diagram': const <String, Object?>{
              'kind': 'wire_rect_triangle',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مضمار حول مستطيل',
          },
          promptAr:
              'شخص دار حول مستطيل دورتين كاملتين. إذا كان طوله ${_fmtIntAr(l)} وعرضه ${_fmtIntAr(w)} فما المسافة؟',
          explanationAr: 'المسافة تساوي اثنين في المحيط.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr(2 * p), tag: 'OK'),
            _Choice(label: _fmtIntAr(p), tag: 'خ_نسيان_الضرب_في_٢_للمحيط'),
            _Choice(label: _fmtIntAr(l * w), tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: _fmtIntAr(p + 2), tag: 'خ_سلك_محيط_توزيع_خاطئ'),
          ],
          difficulty: 6,
        );
      default:
        const x = 2.2;
        const y = 3.5;
        const v = x * y;
        return _buildRectItem(
          context: context,
          templateId: 'decimal_mul_compare',
          params: <String, Object?>{
            'x': x,
            'y': y,
            'v': v,
            'diagram': <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
              'length_ar': 'ل=${_fmtDecAr(x, 1)}',
              'width_ar': 'ع=${_fmtDecAr(y, 1)}',
            },
            'diagram_alt_ar': 'مستطيل بأبعاد عشرية',
          },
          promptAr:
              'قارن ناتج ${_fmtDecAr(x, 1)} × ${_fmtDecAr(y, 1)} مع ${_fmtIntAr(7)}.',
          explanationAr:
              'الناتج ${_fmtDecAr(v, 1)} وهو أكبر من ${_fmtIntAr(7)}.',
          choices: const <_Choice>[
            _Choice(label: 'أكبر من ٧', tag: 'OK'),
            _Choice(label: 'يساوي ٧', tag: 'خ_خطأ_فاصلة_عشرية'),
            _Choice(label: 'أصغر من ٧', tag: 'خ_تحريك_فاصلة_عكس'),
            _Choice(label: 'المعطيات غير كافية', tag: 'خ_المعطيات_غير_كافية'),
          ],
          difficulty: 7,
        );
    }
  }

  FoundationGeneratedItem _buildRectItem({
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
        'shf',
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

  String _fmtDecAr(double n, int dp) {
    final fixed = n.toStringAsFixed(dp);
    final parts = fixed.split('.');
    final whole = _toArabicDigits(parts[0]);
    final frac = parts.length > 1 ? _toArabicDigits(parts[1]) : '';
    if (frac.isEmpty) return whole;
    return '$whole٫$frac';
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

  FoundationGeneratedItem _rectDimensionsFromConstraints(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'dim_from_area_halfp',
      'dim_from_perimeter_side',
      'wire_area',
      'parity_half_perimeter',
      'poly_factor_length',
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
    switch (templateId) {
      case 'dim_from_area_halfp':
        const l = 9;
        const w = 5;
        const hp = l + w;
        const area = l * w;
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'hp': hp,
            'area': area,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل مجهول الأبعاد',
          },
          promptAr:
              'مساحة مستطيل ${_fmtIntAr(area)} ونصف محيطه ${_fmtIntAr(hp)}. ما الفرق بين الطول والعرض؟',
          explanationAr:
              'نبحث عن عددين حاصل ضربهما المساحة ومجموعهما نصف المحيط.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr((l - w).abs()), tag: 'OK'),
            _Choice(label: _fmtIntAr(hp), tag: 'خ_حل_معادلة_أبعاد_خطأ'),
            _Choice(label: _fmtIntAr(area), tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: _fmtIntAr(2), tag: 'خ_حل_معادلة_أبعاد_خطأ'),
          ],
          difficulty: 8,
        );
      case 'dim_from_perimeter_side':
        final l = _rngIntRange(rng, 7, 12);
        final w = _rngIntRange(rng, 3, 6);
        final p = 2 * (l + w);
        final area = l * w;
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'p': p,
            'area': area,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل بقياس ضلع معلوم',
          },
          promptAr:
              'محيط مستطيل ${_fmtIntAr(p)} وطوله ${_fmtIntAr(l)}. ما مساحته؟',
          explanationAr: 'نستنتج العرض من المحيط ثم نحسب المساحة.',
          choices: <_Choice>[
            _Choice(label: _fmtIntAr(area), tag: 'OK'),
            _Choice(
              label: _fmtIntAr(((p / 2) * l).toInt()),
              tag: 'خ_حل_معادلة_أبعاد_خطأ',
            ),
            _Choice(label: _fmtIntAr(p - l), tag: 'خ_نصف_المحيط_خاطئ'),
            _Choice(label: _fmtIntAr(p), tag: 'خ_خلط_مساحة_محيط'),
          ],
          difficulty: 7,
        );
      case 'wire_area':
        const p = 32;
        const area = 60;
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'p': p,
            'area': area,
            'diagram': const <String, Object?>{
              'kind': 'wire_rect_triangle',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'سلك حول مستطيل',
          },
          promptAr:
              'سلك طوله ${_fmtIntAr(p)} كو ن إطار مستطيل ومساحته ${_fmtIntAr(area)}. ما بعداه الممكنان؟',
          explanationAr: 'البعدان يجب أن يحققا المحيط والمساحة معا.',
          choices: const <_Choice>[
            _Choice(label: '١٠ و٦', tag: 'OK'),
            _Choice(label: '٨ و٨', tag: 'خ_سلك_محيط_توزيع_خاطئ'),
            _Choice(label: '١٢ و٤', tag: 'خ_حل_معادلة_أبعاد_خطأ'),
            _Choice(label: '١٥ و٢', tag: 'خ_حل_معادلة_أبعاد_خطأ'),
          ],
          difficulty: 8,
        );
      case 'parity_half_perimeter':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'hp': 13,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل',
          },
          promptAr: 'إذا كان الطول + العرض = ١٣ فما المحيط الصحيح؟',
          explanationAr: 'المحيط يساوي ضعفي المجموع.',
          choices: const <_Choice>[
            _Choice(label: '٢٦', tag: 'OK'),
            _Choice(label: '١٣', tag: 'خ_نصف_المحيط_خاطئ'),
            _Choice(label: '٢٧', tag: 'خ_حل_معادلة_أبعاد_خطأ'),
            _Choice(label: '٣٩', tag: 'خ_سلك_محيط_توزيع_خاطئ'),
          ],
          difficulty: 6,
        );
      default:
        return _buildRectItem(
          context: context,
          templateId: 'poly_factor_length',
          params: <String, Object?>{
            'width_factor': 'س+٣',
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل جبري',
          },
          promptAr:
              'مساحة مستطيل = س² + ٨س + ١٥، وإذا كان العرض س+٣ فما الطول؟',
          explanationAr: 'نحلل كثيرة الحدود إلى عاملين.',
          choices: const <_Choice>[
            _Choice(label: 'س+٥', tag: 'OK'),
            _Choice(label: 'س+٣', tag: 'خ_تحليل_كثيرة_حدود_خاطئ'),
            _Choice(label: 'س+١٥', tag: 'خ_تحليل_كثيرة_حدود_خاطئ'),
            _Choice(label: 'س²+٥', tag: 'خ_حل_معادلة_أبعاد_خطأ'),
          ],
          difficulty: 9,
        );
    }
  }

  FoundationGeneratedItem _rectDiagonalsPythagoras(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'diag_six_eight',
      'diag_root17_ratio',
      'diag_area_compare',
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
    switch (templateId) {
      case 'diag_six_eight':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'l': 8,
            'w': 6,
            'd': 10,
            'diagram': const <String, Object?>{
              'kind': 'rect_diagonals',
              'label_mode': 'vertices',
            },
            'diagram_alt_ar': 'مستطيل مع قطرين',
          },
          promptAr: 'مستطيل طوله ٨ وعرضه ٦. ما طول القطر؟',
          explanationAr: 'القطر وتر فيثاغورس للضلعين.',
          choices: const <_Choice>[
            _Choice(label: '١٠', tag: 'OK'),
            _Choice(label: '١٤', tag: 'خ_خطأ_فيثاغورس_بدون_تربيع'),
            _Choice(label: '٢', tag: 'خ_جمع_بدل_طرح_في_فيثاغورس'),
            _Choice(label: '١١', tag: 'خ_اختيار_ثلاثية_خاطئة'),
          ],
          difficulty: 6,
        );
      case 'diag_root17_ratio':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'd': '√١٧',
            'ratio': 'ع = ل⁄٤',
            'diagram': const <String, Object?>{
              'kind': 'rect_diagonals',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل قطره جذر سبعة عشر',
          },
          promptAr: 'قطر مستطيل = √١٧ وعرضه يساوي ربع طوله. ما العرض؟',
          explanationAr: 'نفترض الطول ٤ع ثم نطبق فيثاغورس.',
          choices: const <_Choice>[
            _Choice(label: '١', tag: 'OK'),
            _Choice(label: '٢', tag: 'خ_جمع_بدل_طرح_في_فيثاغورس'),
            _Choice(label: '٤', tag: 'خ_خطأ_فيثاغورس_بدون_تربيع'),
            _Choice(label: '√١٧', tag: 'خ_اختيار_ثلاثية_خاطئة'),
          ],
          difficulty: 8,
        );
      default:
        return _buildRectItem(
          context: context,
          templateId: 'diag_area_compare',
          params: <String, Object?>{
            'd': 13,
            'diff': 7,
            'diagram': const <String, Object?>{
              'kind': 'rect_diagonals',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل مع قطر',
          },
          promptAr: 'في مستطيل قطره ١٣ والفرق بين بعديه ٧، أي مساحة صحيحة؟',
          explanationAr: 'الأبعاد ٥ و١٢ وبالتالي المساحة ٦٠.',
          choices: const <_Choice>[
            _Choice(label: '٦٠', tag: 'OK'),
            _Choice(label: '١٦٩', tag: 'خ_خطأ_فيثاغورس_بدون_تربيع'),
            _Choice(label: '٣٥', tag: 'خ_جمع_بدل_طرح_في_فيثاغورس'),
            _Choice(label: '٧٨', tag: 'خ_اختيار_ثلاثية_خاطئة'),
          ],
          difficulty: 8,
        );
    }
  }

  FoundationGeneratedItem _rectPartitionsShading(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'partition_three_one',
      'door_window_fraction',
      'rearrange_area',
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
    switch (templateId) {
      case 'partition_three_one':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'parts': 3,
            'shaded': 1,
            'diagram': const <String, Object?>{
              'kind': 'rect_partition',
              'partitions': 3,
              'shaded_parts': 1,
              'label_mode': 'none',
              'ratio_ar': 'مظلل',
            },
            'diagram_alt_ar': 'مستطيل مقسم إلى ثلاثة أجزاء',
          },
          promptAr:
              'مستطيل مقسم إلى ٣ أجزاء متساوية ومظلل جزء واحد. ما نسبة المظلل إلى الكل؟',
          explanationAr: 'النسبة = جزء واحد من ثلاثة.',
          choices: const <_Choice>[
            _Choice(label: '١⁄٣', tag: 'OK'),
            _Choice(label: '٣⁄١', tag: 'خ_نسبة_جزء_إلى_كل_مقلوبة'),
            _Choice(label: '١⁄٢', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
            _Choice(label: '٢⁄٣', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
          ],
          difficulty: 6,
        );
      case 'door_window_fraction':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            's': 'س',
            'sad': 'ص',
            'fraction': '٣⁄٨',
            'diagram': const <String, Object?>{
              'kind': 'rect_two_triangles',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'باب ونافذة كنسبة',
          },
          promptAr:
              'مساحة باب = س×ص. مساحة نافذة تساوي ٣⁄٨ من مساحة الباب. ما مساحة النافذة؟',
          explanationAr: 'نضرب مساحة الباب في الكسر ٣⁄٨.',
          choices: const <_Choice>[
            _Choice(label: '٣⁄٨×س×ص', tag: 'OK'),
            _Choice(label: '٨⁄٣×س×ص', tag: 'خ_نسبة_جزء_إلى_كل_مقلوبة'),
            _Choice(label: 'س+ص', tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: 'س×ص', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
          ],
          difficulty: 7,
        );
      default:
        return _buildRectItem(
          context: context,
          templateId: 'rearrange_area',
          params: <String, Object?>{
            'l': 9,
            'w': 2,
            'diagram': const <String, Object?>{
              'kind': 'rect_two_triangles',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'قطع أعيد ترتيبها إلى مستطيل',
          },
          promptAr:
              'بعد إعادة ترتيب القطع تشكل مستطيلا أبعاده ٩ و٢. ما المساحة الناتجة؟',
          explanationAr: 'إعادة الترتيب لا تغير المساحة الكلية.',
          choices: const <_Choice>[
            _Choice(label: '١٨', tag: 'OK'),
            _Choice(label: '٢٢', tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: '١١', tag: 'خ_تطبيق_واحد_ونصف_خطأ'),
            _Choice(label: '٩', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
          ],
          difficulty: 5,
        );
    }
  }

  FoundationGeneratedItem _rectAnglesQuadrilaterals(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'quad_sum_360',
      'straight_180',
      'external_angle',
      'corner_split',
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
    switch (templateId) {
      case 'quad_sum_360':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'a': 90,
            'b': 90,
            'c': 110,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'vertices',
            },
            'diagram_alt_ar': 'رباعي بزاويا معطاة',
          },
          promptAr: 'في رباعي ثلاث زواياه ٩٠ و٩٠ و١١٠. ما الزاوية الرابعة؟',
          explanationAr: 'مجموع زوايا الرباعي ٣٦٠.',
          choices: const <_Choice>[
            _Choice(label: '٧٠', tag: 'OK'),
            _Choice(label: '١٨٠', tag: 'خ_مجموع_زوايا_رباعي_خاطئ'),
            _Choice(label: '٩٠', tag: 'خ_زاوية_مستقيمة_خاطئ'),
            _Choice(label: '٥٠', tag: 'خ_زاوية_خارجية_سوء_تطبيق'),
          ],
          difficulty: 6,
        );
      case 'straight_180':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'given': 65,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'زاويتان على خط مستقيم',
          },
          promptAr: 'زاويتان متجاورتان على خط مستقيم، إحداهما ٦٥. ما الأخرى؟',
          explanationAr: 'المجموع على مستقيم يساوي ١٨٠.',
          choices: const <_Choice>[
            _Choice(label: '١١٥', tag: 'OK'),
            _Choice(label: '٦٥', tag: 'خ_زاوية_مستقيمة_خاطئ'),
            _Choice(label: '٢٤٥', tag: 'خ_مجموع_زوايا_رباعي_خاطئ'),
            _Choice(label: '٩٠', tag: 'خ_زاوية_خارجية_سوء_تطبيق'),
          ],
          difficulty: 5,
        );
      case 'external_angle':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'b1': 40,
            'b2': 55,
            'diagram': const <String, Object?>{
              'kind': 'rect_basic',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مثلث داخل مستطيل مع زاوية خارجية',
          },
          promptAr:
              'زاويتان داخليتان بعيدتان عن زاوية خارجية قياسهما ٤٠ و٥٥. ما قياس الزاوية الخارجية؟',
          explanationAr: 'الخارجية تساوي مجموع الداخليتين البعيدتين.',
          choices: const <_Choice>[
            _Choice(label: '٩٥', tag: 'OK'),
            _Choice(label: '١٥', tag: 'خ_زاوية_خارجية_سوء_تطبيق'),
            _Choice(label: '١٨٠', tag: 'خ_زاوية_مستقيمة_خاطئ'),
            _Choice(label: '٣٦٠', tag: 'خ_مجموع_زوايا_رباعي_خاطئ'),
          ],
          difficulty: 6,
        );
      default:
        return _buildRectItem(
          context: context,
          templateId: 'corner_split',
          params: <String, Object?>{
            'known': 60,
            'diagram': const <String, Object?>{
              'kind': 'rect_diagonals',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'زاوية ركن في مستطيل مقسومة',
          },
          promptAr:
              'زاوية ركن في مستطيل قياسها ٩٠ وقسمها قطر إلى زاويتين: الأولى ٦٠ والثانية س. ما س؟',
          explanationAr: 'الزاويتان داخل الركن مجموعهما ٩٠.',
          choices: const <_Choice>[
            _Choice(label: '٣٠', tag: 'OK'),
            _Choice(label: '٦٠', tag: 'خ_زاوية_مستقيمة_خاطئ'),
            _Choice(label: '٩٠', tag: 'خ_مجموع_زوايا_رباعي_خاطئ'),
            _Choice(label: '١٢٠', tag: 'خ_زاوية_خارجية_سوء_تطبيق'),
          ],
          difficulty: 6,
        );
    }
  }

  FoundationGeneratedItem _rectCompositesCounting(
    FoundationGenerationContext context,
  ) {
    const templates = <String>[
      'diag_triangles_count',
      'trapezoid_shaded',
      'stepped_perimeter',
      'irregular_minus_triangle',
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
    switch (templateId) {
      case 'diag_triangles_count':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'count': 8,
            'diagram': const <String, Object?>{
              'kind': 'rect_diagonals',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل مرسوم فيه القطران',
          },
          promptAr:
              'في مستطيل ر سم فيه القطران، كم مثلثا يمكن عده مع المثلثات المتداخلة؟',
          explanationAr: 'العد الكامل يشمل المثلثات الصغيرة والكبيرة.',
          choices: const <_Choice>[
            _Choice(label: '٨', tag: 'OK'),
            _Choice(label: '٤', tag: 'خ_عد_مثلثات_ناقص_المتداخل'),
            _Choice(label: '٦', tag: 'خ_عد_مثلثات_ناقص_المتداخل'),
            _Choice(label: '١٢', tag: 'خ_عد_مثلثات_ناقص_المتداخل'),
          ],
          difficulty: 7,
        );
      case 'trapezoid_shaded':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            'shaded': 30,
            'rest': 18,
            'diagram': const <String, Object?>{
              'kind': 'rect_trapezoid_shaded',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'شبه منحرف مظلل داخل مستطيل',
          },
          promptAr:
              'مساحة الجزء المظلل ٣٠ وغير المظلل ١٨. ما مساحة المستطيل كله؟',
          explanationAr: 'المساحة الكلية = مظلل + غير مظلل.',
          choices: const <_Choice>[
            _Choice(label: '٤٨', tag: 'OK'),
            _Choice(label: '١٢', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
            _Choice(label: '٣٠', tag: 'خ_نسبة_جزء_إلى_كل_مقلوبة'),
            _Choice(label: '٥٤', tag: 'خ_خلط_مساحة_محيط'),
          ],
          difficulty: 7,
        );
      case 'stepped_perimeter':
        return _buildRectItem(
          context: context,
          templateId: templateId,
          params: <String, Object?>{
            's': 9,
            'sad': 5,
            'diagram': const <String, Object?>{
              'kind': 'rect_stepped_outline',
              'label_mode': 'none',
              'vars_ar': <String, Object?>{'s': 'س', 'sad': 'ص'},
            },
            'diagram_alt_ar': 'شكل مدرج',
          },
          promptAr:
              'لشكل مدرج أبعاده الكلية س=٩ وص=٥، ما المحيط الخارجي الذكي؟',
          explanationAr: 'في الشكل المدرج الخارجي فقط: المحيط = ٢×(س+ص).',
          choices: const <_Choice>[
            _Choice(label: '٢٨', tag: 'OK'),
            _Choice(label: '١٤', tag: 'خ_نسيان_الضرب_في_٢_للمحيط'),
            _Choice(label: '٣٨', tag: 'خ_محيط_شكل_مدرج_يحسب_الداخلي'),
            _Choice(label: '٤٥', tag: 'خ_خلط_مساحة_محيط'),
          ],
          difficulty: 8,
        );
      default:
        return _buildRectItem(
          context: context,
          templateId: 'irregular_minus_triangle',
          params: <String, Object?>{
            'rectArea': 72,
            'triArea': 12,
            'diagram': const <String, Object?>{
              'kind': 'rect_minus_right_triangle',
              'label_mode': 'none',
            },
            'diagram_alt_ar': 'مستطيل مطروح منه مثلث قائم',
          },
          promptAr:
              'مساحة مستطيل ٧٢ وتم حذف مثلث قائم مساحته ١٢. ما المساحة المتبقية؟',
          explanationAr: 'المتبقي = مساحة المستطيل − مساحة المثلث.',
          choices: const <_Choice>[
            _Choice(label: '٦٠', tag: 'OK'),
            _Choice(label: '٨٤', tag: 'خ_خلط_مساحة_محيط'),
            _Choice(label: '١٢', tag: 'خ_تظليل_عدد_الأجزاء_خاطئ'),
            _Choice(label: '٣٦', tag: 'خ_تطبيق_واحد_ونصف_خطأ'),
          ],
          difficulty: 7,
        );
    }
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserRectangleReplayJsonByKey[key];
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
    return ((t ^ (t >>> 14)) & 0xffffffff) / 4294967296.0;
  }
}
