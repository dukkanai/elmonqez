import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/three_dim_solids_replay.dart';

class ThreeDimSolidsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'three_dim_solids_v1';

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final templates = _templateIdsByAxis[context.axisId];
    if (templates == null || templates.isEmpty) {
      return _safeFailure(context);
    }

    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final index =
            _rngHashInt(<Object>[
              _engineId,
              context.axisId,
              context.seed,
              context.stepIndex,
              attempt,
            ]) %
            templates.length;
        final templateId = templates[index];
        final built = _buildTemplate(context, templateId, attempt);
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
        final shuffled = _shuffleChoices(
          _uniqueChoices(built.choices),
          shuffleRng,
        );
        final correct = shuffled.indexWhere((c) => c.tag == 'OK');
        return FoundationGeneratedItem(
          itemId:
              'itm:${context.engineId}:${_fnv1a36(<Object>[context.engineId, context.axisId, templateId, context.seed, context.stepIndex, built.difficulty])}',
          engineId: context.engineId,
          axisId: context.axisId,
          templateId: templateId,
          params: built.params,
          promptAr: built.promptAr,
          choicesAr: shuffled.map((e) => e.label).toList(growable: false),
          correctIndex: correct < 0 ? 0 : correct,
          explanationAr: built.explanationAr,
          distractorTags: shuffled.map((e) => e.tag).toList(growable: false),
          difficulty: built.difficulty,
        );
      } catch (_) {
        if (attempt == 2) {
          return _safeFailure(context);
        }
      }
    }
    return _safeFailure(context);
  }

  static const Map<String, List<String>> _templateIdsByAxis =
      <String, List<String>>{
        'RP_VOL': <String>['rp_vol_direct', 'rp_vol_missing_dim'],
        'RP_LSA': <String>['rp_lsa_compute', 'rp_lsa_decision_gate'],
        'RP_TSA': <String>['rp_tsa_formula_a', 'rp_tsa_formula_b'],
        'UNIT_M3_L': <String>['unit_m3_to_liter', 'unit_liter_time'],
        'CUBE_VOL_SA': <String>['cube_volume', 'cube_surface_or_lateral'],
        'CUBE_FACE_DIAG': <String>[
          'cube_face_diag_direct',
          'cube_face_diag_inverse_then_vol',
        ],
        'CUBE_COMPOSE': <String>[
          'cube_compose_difference',
          'cube_compose_one_third_tank',
        ],
        'CYL_VOL_BASEAREA': <String>['cyl_vol_from_basearea', 'cyl_vol_units'],
        'CYL_R_FROM_CIRC': <String>['cyl_r_from_circ_direct', 'cyl_r_then_vol'],
        'COMPARE_SUFF': <String>[
          'compare_insufficient',
          'compare_sufficient_equal',
        ],
        'TRAPS_LANGUAGE': <String>['trap_double_radius', 'trap_phrase_variant'],
        'PYR_VERTICES': <String>[
          'pyr_vertices_count',
          'pyr_vertices_with_labels',
        ],
      };

  _BuiltTemplate _buildTemplate(
    FoundationGenerationContext context,
    String templateId,
    int attempt,
  ) {
    final axis = context.axisId;
    final variant = _variantForTemplate(templateId);
    final d = _diffSeed(context, axis, '$variant');
    final rng = _SeededRng(
      _rngHashInt(<Object>[
        _engineId,
        context.axisId,
        context.seed,
        context.stepIndex,
        templateId,
        attempt,
      ]),
    );

    if (axis == 'RP_VOL') {
      if (templateId == 'rp_vol_direct') {
        final l = _rangeByDifficulty(d, const [2, 6], const [6, 12], const [
          12,
          24,
        ], rng);
        final w = _rangeByDifficulty(d, const [2, 5], const [5, 10], const [
          10,
          20,
        ], rng);
        final h = _rangeByDifficulty(d, const [2, 5], const [5, 10], const [
          10,
          18,
        ], rng);
        final v = l * w * h;
        return _BuiltTemplate(
          promptAr:
              'متوازي مستطيلات أبعاده ${_fmtInt(l)} و${_fmtInt(w)} و${_fmtInt(h)}. ما حجمه بوحدة سم³؟',
          explanationAr: 'الحجم = الطول × العرض × الارتفاع.',
          difficulty: d,
          params: <String, Object?>{
            'l': l,
            'w': w,
            'h': h,
            'v': v,
            'difficulty': d,
            ..._solidSpec(
              solid: 'rect_prism',
              titleAr: 'متوازي مستطيلات',
              descAr: 'شكل متوازي مستطيلات مع أسهم طول وعرض وارتفاع',
              dims: <String, Object?>{
                'l': l,
                'w': w,
                'h': h,
                'seed': context.seed,
              },
              target: 'base',
              diagramAltAr:
                  'متوازي مستطيلات مع القاعدة بارزة وقيم الطول والعرض والارتفاع معطاة',
            ),
          },
          choices: <_Choice>[
            _Choice(label: _fmtInt(v), tag: 'OK'),
            _Choice(label: _fmtInt(l + w + h), tag: 'خ_حجم_جمع_بدل_ضرب'),
            _Choice(label: _fmtInt(l * w), tag: 'خ_حجم_نسي_بعد'),
            _Choice(label: _fmtInt(l * h), tag: 'خ_حجم_نسي_بعد'),
          ],
        );
      }
      final l = _rangeByDifficulty(d, const [2, 6], const [5, 11], const [
        10,
        20,
      ], rng);
      final w = _rangeByDifficulty(d, const [2, 6], const [5, 11], const [
        10,
        20,
      ], rng);
      final h = _rangeByDifficulty(d, const [2, 6], const [5, 11], const [
        10,
        20,
      ], rng);
      final v = l * w * h;
      final missing =
          _rngHashInt(<Object>[context.seed, context.stepIndex, 'rpv']) % 3;
      final unk = missing == 0
          ? 'الطول'
          : (missing == 1 ? 'العرض' : 'الارتفاع');
      final ans = missing == 0 ? l : (missing == 1 ? w : h);
      final knownA = missing == 0 ? w : l;
      final knownB = missing == 2 ? w : h;
      return _BuiltTemplate(
        promptAr:
            'حجم متوازي مستطيلات = ${_fmtInt(v)} سم³. إذا ${missing == 0 ? 'العرض' : 'الطول'} = ${_fmtInt(knownA)} و${missing == 2 ? 'الطول' : 'الارتفاع'} = ${_fmtInt(knownB)} فكم $unk؟',
        explanationAr: 'البعد المجهول = الحجم ÷ حاصل ضرب البعدين المعلومين.',
        difficulty: d,
        params: <String, Object?>{
          'l': l,
          'w': w,
          'h': h,
          'v': v,
          'missing': missing,
          'difficulty': d,
          ..._solidSpec(
            solid: 'rect_prism',
            titleAr: 'متوازي مستطيلات',
            descAr: 'متوازي مستطيلات مع بعد مطلوب استنتاجه من الحجم',
            dims: <String, Object?>{
              'l': l,
              'w': w,
              'h': h,
              'seed': context.seed,
            },
            target: 'height',
            diagramAltAr:
                'متوازي مستطيلات مع بعد مجهول مطلوب وقيمتان معلومتان مع الحجم الكلي',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(ans), tag: 'OK'),
          _Choice(label: _fmtInt((v / knownA).floor()), tag: 'خ_حجم_نسي_بعد'),
          _Choice(label: _fmtInt((v / knownB).floor()), tag: 'خ_حجم_نسي_بعد'),
          _Choice(label: _fmtInt(v), tag: 'خ_حجم_جمع_بدل_ضرب'),
        ],
      );
    }

    if (axis == 'RP_LSA') {
      final l = _rangeByDifficulty(d, const [2, 7], const [5, 12], const [
        10,
        20,
      ], rng);
      final w = _rangeByDifficulty(d, const [2, 6], const [4, 10], const [
        8,
        16,
      ], rng);
      final h = _rangeByDifficulty(d, const [2, 6], const [4, 10], const [
        7,
        14,
      ], rng);
      final lsa = 2 * (l + w) * h;
      final tsa = 2 * (l * w + l * h + w * h);
      return _BuiltTemplate(
        promptAr: templateId == 'rp_lsa_compute'
            ? 'متوازي مستطيلات أبعاده ${_fmtInt(l)} و${_fmtInt(w)} و${_fmtInt(h)}. ما مساحته الجانبية؟'
            : 'أي قيمة تمثل المساحة الجانبية لمتوازي أبعاده ${_fmtInt(l)} و${_fmtInt(w)} و${_fmtInt(h)}؟',
        explanationAr:
            'الجانبية = محيط القاعدة × الارتفاع = ٢(الطول + العرض)×الارتفاع.',
        difficulty: d,
        params: <String, Object?>{
          'l': l,
          'w': w,
          'h': h,
          'lsa': lsa,
          'tsa': tsa,
          'difficulty': d,
          ..._solidSpec(
            solid: 'rect_prism',
            titleAr: 'متوازي مستطيلات',
            descAr: 'شكل متوازي مستطيلات مع إبراز الوجوه الجانبية',
            dims: <String, Object?>{
              'l': l,
              'w': w,
              'h': h,
              'seed': context.seed,
            },
            target: 'height',
            diagramAltAr:
                'متوازي مستطيلات حيث المطلوب المساحة الجانبية دون القاعدتين',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(lsa), tag: 'OK'),
          _Choice(label: _fmtInt(tsa), tag: 'خ_جانبية_استخدم_كلية'),
          _Choice(label: _fmtInt((l + w) * h), tag: 'خ_كلية_نسي_الضرب_في_٢'),
          _Choice(label: _fmtInt(l * w * h), tag: 'خ_حجم_نسي_بعد'),
        ],
      );
    }

    if (axis == 'RP_TSA') {
      final l = _rangeByDifficulty(d, const [2, 6], const [5, 11], const [
        9,
        17,
      ], rng);
      final w = _rangeByDifficulty(d, const [2, 5], const [4, 9], const [
        8,
        14,
      ], rng);
      final h = _rangeByDifficulty(d, const [2, 5], const [4, 9], const [
        8,
        14,
      ], rng);
      final tsa = 2 * (l * w + l * h + w * h);
      return _BuiltTemplate(
        promptAr:
            'أوجد المساحة الكلية لمتوازي أبعاده ${_fmtInt(l)} و${_fmtInt(w)} و${_fmtInt(h)}.',
        explanationAr:
            'المساحة الكلية تساوي ضعفي مجموع مساحات الأزواج الثلاثة.',
        difficulty: d,
        params: <String, Object?>{
          'l': l,
          'w': w,
          'h': h,
          'tsa': tsa,
          'difficulty': d,
          ..._solidSpec(
            solid: 'rect_prism',
            titleAr: 'متوازي مستطيلات',
            descAr: 'متوازي مستطيلات مع إشارة إلى جميع الأوجه',
            dims: <String, Object?>{
              'l': l,
              'w': w,
              'h': h,
              'seed': context.seed,
            },
            target: 'base',
            diagramAltAr:
                'متوازي مستطيلات والمطلوب المساحة الكلية لجميع الأوجه',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(tsa), tag: 'OK'),
          _Choice(
            label: _fmtInt(l * w + l * h + w * h),
            tag: 'خ_كلية_نسي_الضرب_في_٢',
          ),
          _Choice(
            label: _fmtInt(2 * (l * w + w * h)),
            tag: 'خ_كلية_خلط_الأزواج',
          ),
          _Choice(label: _fmtInt(l * w * h), tag: 'خ_حجم_نسي_بعد'),
        ],
      );
    }

    if (axis == 'UNIT_M3_L') {
      if (templateId == 'unit_m3_to_liter') {
        final m3 = _rangeByDifficulty(d, const [1, 9], const [10, 40], const [
          50,
          180,
        ], rng);
        final liters = m3 * 1000;
        return _BuiltTemplate(
          promptAr: 'خزان سعته ${_fmtInt(m3)} م³. كم تساوي سعته باللتر؟',
          explanationAr: 'كل متر مكعب يساوي ألف لتر.',
          difficulty: d,
          params: <String, Object?>{
            'm3': m3,
            'liters': liters,
            'difficulty': d,
            ..._solidSpec(
              solid: 'rect_prism',
              titleAr: 'خزان متوازي',
              descAr: 'خزان متوازي المستطيلات بسعة معطاة',
              dims: <String, Object?>{
                'l': 8,
                'w': 5,
                'h': 6,
                'seed': context.seed,
              },
              target: 'base',
              diagramAltAr:
                  'خزان متوازي المستطيلات مع سعة معطاة بالمتر المكعب والمطلوب تحويلها للتر',
            ),
          },
          choices: <_Choice>[
            _Choice(label: _fmtInt(liters), tag: 'OK'),
            _Choice(label: _fmtInt(m3), tag: 'خ_تحويل_م٣_لتر_نسي_١٠٠٠'),
            _Choice(
              label: _fmtInt((m3 / 1000).floor()),
              tag: 'خ_تحويل_اتجاه_عكسي',
            ),
            _Choice(label: _fmtInt(m3 * 100), tag: 'خ_تحويل_م٣_لتر_نسي_١٠٠٠'),
          ],
        );
      }
      final liters = _rangeByDifficulty(
        d,
        const [1000, 9000],
        const [12000, 45000],
        const [60000, 180000],
        rng,
      );
      final flow = _rangeByDifficulty(
        d,
        const [50, 150],
        const [180, 350],
        const [360, 700],
        rng,
      );
      final mins = liters / flow;
      return _BuiltTemplate(
        promptAr:
            'خزان يحوي ${_fmtInt(liters)} لتر ومعدل التدفق ${_fmtInt(flow)} لتر لكل دقيقة. كم الزمن بالدقائق؟',
        explanationAr: 'الزمن = الحجم باللتر ÷ معدل التدفق.',
        difficulty: d,
        params: <String, Object?>{
          'liters': liters,
          'flow': flow,
          'mins': mins,
          'difficulty': d,
          ..._solidSpec(
            solid: 'rect_prism',
            titleAr: 'خزان ماء',
            descAr: 'خزان معطى بالحجم والتدفق والمطلوب زمن التفريغ',
            dims: <String, Object?>{
              'l': 9,
              'w': 6,
              'h': 7,
              'seed': context.seed,
            },
            target: 'height',
            diagramAltAr: 'خزان مع حجم باللتر ومعدل تدفق والمطلوب زمن',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _formatDecimal(mins, 2), tag: 'OK'),
          _Choice(
            label: _formatDecimal((liters * flow).toDouble(), 2),
            tag: 'خ_تحويل_اتجاه_عكسي',
          ),
          _Choice(
            label: _formatDecimal(liters / (flow * 10), 2),
            tag: 'خ_عشري_فاصلة',
          ),
          _Choice(
            label: _formatDecimal((liters / flow) * 10, 2),
            tag: 'خ_عشري_فاصلة',
          ),
        ],
      );
    }

    if (axis == 'CUBE_VOL_SA') {
      final a = _rangeByDifficulty(d, const [2, 7], const [6, 13], const [
        12,
        22,
      ], rng);
      final vol = a * a * a;
      final sa = 6 * a * a;
      final lsa = 4 * a * a;
      final mode = templateId == 'cube_volume'
          ? 'حجم'
          : ((_rngHashInt(<Object>[context.seed, context.stepIndex, axis]) %
                        2 ==
                    0)
                ? 'مساحة سطح'
                : 'مساحة جانبية');
      final ok = mode == 'حجم' ? vol : (mode == 'مساحة سطح' ? sa : lsa);
      return _BuiltTemplate(
        promptAr: 'مكعب طول حرفه ${_fmtInt(a)}. ما $mode المكعب؟',
        explanationAr: mode == 'حجم'
            ? 'حجم المكعب = حرف³.'
            : (mode == 'مساحة سطح'
                  ? 'مساحة السطح = ٦×حرف².'
                  : 'المساحة الجانبية = ٤×حرف².'),
        difficulty: d,
        params: <String, Object?>{
          'a': a,
          'vol': vol,
          'sa': sa,
          'lsa': lsa,
          'mode': mode,
          'difficulty': d,
          ..._solidSpec(
            solid: 'cube',
            titleAr: 'مكعب',
            descAr: 'مكعب مع سهم يوضح طول الحرف',
            dims: <String, Object?>{'a': a, 'seed': context.seed},
            target: 'face_diag',
            diagramAltAr:
                'مكعب مع طول الحرف معطى والمطلوب تطبيق القانون المناسب',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(ok), tag: 'OK'),
          _Choice(
            label: _fmtInt(vol),
            tag: mode == 'حجم'
                ? 'خ_مكعب_حجم_استخدم_٦a²'
                : 'خ_مكعب_سطح_استخدم_a³',
          ),
          _Choice(
            label: _fmtInt(sa),
            tag: mode == 'مساحة سطح'
                ? 'خ_مكعب_سطح_استخدم_a³'
                : 'خ_مكعب_جانبية_استخدم_٦a²',
          ),
          _Choice(label: _fmtInt(lsa), tag: 'خ_مكعب_جانبية_استخدم_٦a²'),
        ],
      );
    }

    if (axis == 'CUBE_FACE_DIAG') {
      if (templateId == 'cube_face_diag_direct') {
        final a = _rangeByDifficulty(d, const [2, 7], const [6, 12], const [
          11,
          20,
        ], rng);
        return _BuiltTemplate(
          promptAr: 'مكعب حرفه ${_fmtInt(a)}. ما قطر الوجه؟',
          explanationAr: 'قطر الوجه = الحرف × جذر٢.',
          difficulty: d,
          params: <String, Object?>{
            'a': a,
            'difficulty': d,
            ..._solidSpec(
              solid: 'cube',
              titleAr: 'مكعب',
              descAr: 'مكعب مع إبراز قطر الوجه',
              dims: <String, Object?>{'a': a, 'seed': context.seed},
              target: 'face_diag',
              diagramAltAr: 'مكعب مع قطر وجه بارز والمطلوب قيمة قطر الوجه',
            ),
          },
          choices: <_Choice>[
            _Choice(label: '${_fmtInt(a)}جذر٢', tag: 'OK'),
            _Choice(label: _fmtInt(a * 2), tag: 'خ_قطر_وجه_نسي_جذر٢'),
            _Choice(label: '${_fmtInt(a)}⁄جذر٢', tag: 'خ_قطر_وجه_عكسية_خاطئة'),
            _Choice(label: '${_fmtInt(a)}²', tag: 'خ_قطر_وجه_نسي_جذر٢'),
          ],
        );
      }
      final a = _rangeByDifficulty(d, const [2, 6], const [5, 11], const [
        10,
        18,
      ], rng);
      final vol = a * a * a;
      return _BuiltTemplate(
        promptAr: 'قطر وجه مكعب يساوي ${_fmtInt(a)}جذر٢. ما حجم المكعب؟',
        explanationAr: 'من قطر الوجه نستنتج الحرف ثم نحسب الحجم.',
        difficulty: d,
        params: <String, Object?>{
          'a': a,
          'vol': vol,
          'difficulty': d,
          ..._solidSpec(
            solid: 'cube',
            titleAr: 'مكعب',
            descAr: 'مكعب بقطر وجه معلوم',
            dims: <String, Object?>{'a': a, 'seed': context.seed},
            target: 'face_diag',
            diagramAltAr: 'مكعب مع قطر وجه معلوم بصيغة جذر٢ والمطلوب حجمه',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(vol), tag: 'OK'),
          _Choice(label: _fmtInt(a * a), tag: 'خ_قطر_وجه_عكسية_خاطئة'),
          _Choice(label: _fmtInt(6 * a * a), tag: 'خ_مكعب_حجم_استخدم_٦a²'),
          _Choice(label: _fmtInt(a), tag: 'خ_قطر_وجه_نسي_جذر٢'),
        ],
      );
    }

    if (axis == 'CUBE_COMPOSE') {
      if (templateId == 'cube_compose_difference') {
        final big = _rangeByDifficulty(d, const [4, 8], const [8, 14], const [
          14,
          22,
        ], rng);
        final small = _rangeByDifficulty(d, const [2, 4], const [4, 7], const [
          7,
          11,
        ], rng);
        final diff = (big * big * big) - (small * small * small);
        return _BuiltTemplate(
          promptAr:
              'مكعب كبير حرفه ${_fmtInt(big)} ومكعب صغير حرفه ${_fmtInt(small)}. ما فرق الحجمين؟',
          explanationAr: 'فرق الحجم = حجم الكبير − حجم الصغير.',
          difficulty: d,
          params: <String, Object?>{
            'big': big,
            'small': small,
            'diff': diff,
            'difficulty': d,
            ..._solidSpec(
              solid: 'cube',
              titleAr: 'مكعبان',
              descAr: 'مكعبان بأحجام مختلفة والمطلوب الفرق',
              dims: <String, Object?>{
                'a': big,
                'b': small,
                'seed': context.seed,
              },
              target: 'height',
              diagramAltAr: 'مكعبان مختلفا الحرف والمطلوب فرق الحجم',
            ),
          },
          choices: <_Choice>[
            _Choice(label: _fmtInt(diff), tag: 'OK'),
            _Choice(
              label: _fmtInt((big * big * big) + (small * small * small)),
              tag: 'خ_حجم_جمع_بدل_ضرب',
            ),
            _Choice(label: _fmtInt(big * big * big), tag: 'خ_حجم_نسي_بعد'),
            _Choice(
              label: _fmtInt(small * small * small),
              tag: 'خ_حجم_نسي_بعد',
            ),
          ],
        );
      }
      final a = _rangeByDifficulty(d, const [3, 8], const [8, 14], const [
        14,
        20,
      ], rng);
      final oneThird = (a * a * a) / 3;
      return _BuiltTemplate(
        promptAr: 'خزان مكعب حرفه ${_fmtInt(a)} وممتلئ حتى ثلثه. كم حجم الماء؟',
        explanationAr: 'حجم الماء = ثلث حجم المكعب.',
        difficulty: d,
        params: <String, Object?>{
          'a': a,
          'oneThird': _jsonNumber(oneThird),
          'difficulty': d,
          ..._solidSpec(
            solid: 'cube',
            titleAr: 'خزان مكعب',
            descAr: 'مكعب يمثل خزانا ومطلوب حجم ثلثه',
            dims: <String, Object?>{'a': a, 'seed': context.seed},
            target: 'height',
            diagramAltAr: 'خزان مكعب والمطلوب حجم ثلث السعة',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _formatDecimal(oneThird, 2), tag: 'OK'),
          _Choice(label: _fmtInt(a * a * a), tag: 'خ_حجم_نسي_بعد'),
          _Choice(
            label: _formatDecimal((a * a * a) / 2, 2),
            tag: 'خ_تحويل_اتجاه_عكسي',
          ),
          _Choice(
            label: _formatDecimal((a * a * a) / 4, 2),
            tag: 'خ_كم_مرة_زاد_خلط_٤_و٣',
          ),
        ],
      );
    }

    if (axis == 'CYL_VOL_BASEAREA') {
      final baseArea = _rangeByDifficulty(
        d,
        const [12, 40],
        const [50, 140],
        const [150, 420],
        rng,
      );
      final h = _rangeByDifficulty(d, const [3, 8], const [8, 15], const [
        15,
        30,
      ], rng);
      final vol = baseArea * h;
      return _BuiltTemplate(
        promptAr:
            'مساحة قاعدة أسطوانة = ${_fmtInt(baseArea)} سم² وارتفاعها ${_fmtInt(h)} سم. ما حجمها؟',
        explanationAr: 'حجم الأسطوانة = مساحة القاعدة × الارتفاع.',
        difficulty: d,
        params: <String, Object?>{
          'baseArea': baseArea,
          'h': h,
          'vol': vol,
          'difficulty': d,
          ..._solidSpec(
            solid: 'cylinder',
            titleAr: 'أسطوانة',
            descAr: 'أسطوانة مع إبراز مساحة القاعدة والارتفاع',
            dims: <String, Object?>{'r': 5, 'h': h, 'seed': context.seed},
            target: 'height',
            diagramAltAr:
                'أسطوانة مع مساحة قاعدة وارتفاع معلومين والمطلوب الحجم',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _fmtInt(vol), tag: 'OK'),
          _Choice(
            label: _fmtInt(baseArea + h),
            tag: 'خ_أسطوانة_حجم_استخدم_محيط',
          ),
          _Choice(label: _fmtInt(baseArea), tag: 'خ_أسطوانة_حجم_نسي_π'),
          _Choice(label: _fmtInt(h), tag: 'خ_أسطوانة_حجم_استخدم_محيط'),
        ],
      );
    }

    if (axis == 'CYL_R_FROM_CIRC') {
      if (templateId == 'cyl_r_from_circ_direct') {
        final r = _rangeByDifficulty(d, const [2, 8], const [8, 15], const [
          15,
          28,
        ], rng);
        final c = 2 * 3.14 * r;
        return _BuiltTemplate(
          promptAr:
              'محيط قاعدة أسطوانة = ${_formatDecimal(c, 2)} مع ط=٣٫١٤. ما نصف القطر؟',
          explanationAr: 'نق = المحيط ÷ ٢ط.',
          difficulty: d,
          params: <String, Object?>{
            'r': r,
            'c': c,
            'difficulty': d,
            ..._solidSpec(
              solid: 'cylinder',
              titleAr: 'أسطوانة',
              descAr: 'أسطوانة مع محيط قاعدة معلوم والمطلوب نصف القطر',
              dims: <String, Object?>{'r': r, 'h': 9, 'seed': context.seed},
              target: 'radius',
              diagramAltAr: 'أسطوانة مع محيط القاعدة معلوم والمطلوب نصف القطر',
            ),
          },
          choices: <_Choice>[
            _Choice(label: _formatDecimal(r.toDouble(), 2), tag: 'OK'),
            _Choice(
              label: _formatDecimal((r * 2).toDouble(), 2),
              tag: 'خ_نصف_قطر_من_محيط_نسي_٢',
            ),
            _Choice(
              label: _formatDecimal(c / 3.14, 2),
              tag: 'خ_نصف_قطر_من_محيط_نسي_٢',
            ),
            _Choice(label: _formatDecimal(r / 2, 2), tag: 'خ_عشري_فاصلة'),
          ],
        );
      }
      final r = _rangeByDifficulty(d, const [2, 6], const [6, 11], const [
        11,
        17,
      ], rng);
      final h = _rangeByDifficulty(d, const [3, 8], const [8, 15], const [
        15,
        22,
      ], rng);
      final c = 2 * 3.14 * r;
      final vol = 3.14 * r * r * h;
      return _BuiltTemplate(
        promptAr:
            'محيط قاعدة أسطوانة ${_formatDecimal(c, 2)} وارتفاعها ${_fmtInt(h)}. أوجد حجمها عند ط=٣٫١٤.',
        explanationAr: 'نستخرج نق من المحيط ثم نطبق ط نق² × الارتفاع.',
        difficulty: d,
        params: <String, Object?>{
          'r': r,
          'h': h,
          'c': c,
          'vol': _jsonNumber(vol),
          'difficulty': d,
          ..._solidSpec(
            solid: 'cylinder',
            titleAr: 'أسطوانة',
            descAr: 'أسطوانة مع محيط قاعدة وارتفاع معطى',
            dims: <String, Object?>{'r': r, 'h': h, 'seed': context.seed},
            target: 'radius',
            diagramAltAr: 'أسطوانة مع محيط وارتفاع معطيين والمطلوب الحجم',
          ),
        },
        choices: <_Choice>[
          _Choice(label: _formatDecimal(vol, 2), tag: 'OK'),
          _Choice(
            label: _formatDecimal(3.14 * r * h, 2),
            tag: 'خ_أسطوانة_حجم_استخدم_محيط',
          ),
          _Choice(
            label: _formatDecimal(2 * 3.14 * r * h, 2),
            tag: 'خ_أسطوانة_حجم_استخدم_محيط',
          ),
          _Choice(label: _formatDecimal(vol / 10, 2), tag: 'خ_عشري_فاصلة'),
        ],
      );
    }

    if (axis == 'COMPARE_SUFF') {
      if (templateId == 'compare_insufficient') {
        return _BuiltTemplate(
          promptAr:
              'أسطوانتان لهما نفس الارتفاع فقط دون معرفة نصف القطر أو مساحة القاعدة. قارن الحجمين.',
          explanationAr: 'المعطيات لا تكفي لأن مساحة القاعدة غير معلومة.',
          difficulty: d,
          params: <String, Object?>{
            'mode': 1,
            'difficulty': d,
            ..._solidSpec(
              solid: 'cylinder',
              titleAr: 'مقارنة أسطوانتين',
              descAr: 'أسطوانتان بارتفاع معلوم فقط دون أبعاد القاعدة',
              dims: <String, Object?>{'r': 5, 'h': 8, 'seed': context.seed},
              target: 'height',
              diagramAltAr:
                  'شكلان أسطوانيان بارتفاع معلوم فقط دون معلومات القاعدة',
            ),
          },
          choices: _cmpChoices('المعطيات غير كافية'),
        );
      }
      final x = _rangeByDifficulty(d, const [2, 7], const [8, 14], const [
        15,
        25,
      ], rng);
      final y = x;
      return _BuiltTemplate(
        promptAr:
            'القيمة الأولى = ${_fmtInt(x)}×${_fmtInt(x)}×٧ والقيمة الثانية = ${_fmtInt(y)}×٧×${_fmtInt(y)}. قارن.',
        explanationAr: 'الضرب تبادلي والعوامل متماثلة إذن القيمتان متساويتان.',
        difficulty: d,
        params: <String, Object?>{
          'x': x,
          'y': y,
          'difficulty': d,
          ..._solidSpec(
            solid: 'rect_prism',
            titleAr: 'مقارنة حجمين',
            descAr: 'شكلان متكافئان بعوامل متشابهة',
            dims: <String, Object?>{
              'l': x,
              'w': x,
              'h': 7,
              'seed': context.seed,
            },
            target: 'base',
            diagramAltAr: 'شكلان بثوابت مشتركة توضح كفاية المعطيات للمقارنة',
          ),
        },
        choices: _cmpChoices('القيمتان متساويتان'),
      );
    }

    if (axis == 'TRAPS_LANGUAGE') {
      final mode = templateId == 'trap_double_radius' ? 1 : 2;
      return _BuiltTemplate(
        promptAr: mode == 1
            ? 'إذا تضاعف نصف القطر فكم مرة زاد الحجم؟'
            : 'زاد الحجم من وحدة إلى أربع وحدات. كم مرة صار؟',
        explanationAr: 'كم مرة يعني معامل الضرب لا مقدار الزيادة.',
        difficulty: d,
        params: <String, Object?>{
          'mode': mode,
          'difficulty': d,
          ..._solidSpec(
            solid: 'cube',
            titleAr: 'فخ لغوي',
            descAr: 'شكل توضيحي لفكرة كم مرة زاد',
            dims: <String, Object?>{'a': 4, 'seed': context.seed},
            target: 'height',
            diagramAltAr: 'شكل توضيحي لمفهوم عدد الأضعاف وليس فرق القيم',
          ),
        },
        choices: const <_Choice>[
          _Choice(label: 'أربع أضعاف', tag: 'OK'),
          _Choice(label: 'زاد ثلاث مرات', tag: 'خ_كم_مرة_زاد_خلط_٤_و٣'),
          _Choice(label: 'زاد مرتين', tag: 'خ_كم_مرة_زاد_خلط_٤_و٣'),
          _Choice(
            label: 'المعطيات غير كافية',
            tag: 'خ_قارن_اختار_غير_كافية_وهي_كافية',
          ),
        ],
      );
    }

    final v = 5;
    return _BuiltTemplate(
      promptAr: templateId == 'pyr_vertices_count'
          ? 'كم عدد رؤوس الهرم الرباعي؟'
          : 'هرم رباعي قاعدته مربعة وله رأس علوي واحد. كم عدد الرؤوس؟',
      explanationAr: 'أربعة في القاعدة وواحد علوي فيكون المجموع خمسة.',
      difficulty: d,
      params: <String, Object?>{
        'v': v,
        'difficulty': d,
        ..._solidSpec(
          solid: 'pyramid',
          titleAr: 'هرم رباعي',
          descAr: 'هرم رباعي مع إبراز الرؤوس',
          dims: <String, Object?>{'v': v, 'seed': context.seed},
          target: 'vertices',
          labelsAr: const <String>['أ', 'ب', 'ج', 'د'],
          diagramAltAr:
              'هرم رباعي بقاعدة رباعية ورأس علوي مع المطلوب عدد الرؤوس',
        ),
      },
      choices: const <_Choice>[
        _Choice(label: '٥', tag: 'OK'),
        _Choice(label: '٤', tag: 'خ_هرم_حسب_قاعدة_فقط'),
        _Choice(label: '١', tag: 'خ_هرم_حسب_الرأس_فقط'),
        _Choice(label: '٨', tag: 'خ_هرم_حسب_قاعدة_فقط'),
      ],
    );
  }

  Map<String, Object?> _solidSpec({
    required String solid,
    required String titleAr,
    required String descAr,
    required Map<String, Object?> dims,
    required String diagramAltAr,
    String? target,
    List<String>? labelsAr,
  }) {
    final spec = <String, Object?>{
      'kind': 'solid_3d',
      'solid': solid,
      'meta_ar': <String, Object?>{'title_ar': titleAr, 'desc_ar': descAr},
      'style': const <String, Object?>{'variant': 'clean'},
      'dims': dims,
    };
    if (target != null) {
      spec['highlights'] = <String, Object?>{'target': target};
    }
    if (labelsAr != null) {
      spec['labels_ar'] = labelsAr;
    }
    return <String, Object?>{
      'diagram_spec': spec,
      'diagram_alt_ar': diagramAltAr,
    };
  }

  List<_Choice> _cmpChoices(String ok) {
    final arr = <_Choice>[
      const _Choice(label: 'القيمة الأولى أكبر', tag: 'خ_قارن_حكم_بدون_معطيات'),
      const _Choice(
        label: 'القيمة الثانية أكبر',
        tag: 'خ_قارن_حكم_بدون_معطيات',
      ),
      const _Choice(
        label: 'القيمتان متساويتان',
        tag: 'خ_قارن_اختار_غير_كافية_وهي_كافية',
      ),
      const _Choice(label: 'المعطيات غير كافية', tag: 'خ_قارن_حكم_بدون_معطيات'),
    ];
    final idx = arr.indexWhere((c) => c.label == ok);
    if (idx >= 0) {
      arr[idx] = _Choice(label: arr[idx].label, tag: 'OK');
    }
    return arr;
  }

  int _diffSeed(FoundationGenerationContext ctx, String axis, String tpl) {
    return (_rngHashInt(<Object>[ctx.seed, ctx.stepIndex, axis, tpl, 'd']) %
            3) +
        1;
  }

  int _variantForTemplate(String templateId) {
    switch (templateId) {
      case 'rp_vol_missing_dim':
      case 'rp_lsa_decision_gate':
      case 'rp_tsa_formula_b':
      case 'unit_liter_time':
      case 'cube_surface_or_lateral':
      case 'cube_face_diag_inverse_then_vol':
      case 'cube_compose_one_third_tank':
      case 'cyl_vol_units':
      case 'cyl_r_then_vol':
      case 'compare_sufficient_equal':
      case 'trap_phrase_variant':
      case 'pyr_vertices_with_labels':
        return 2;
      default:
        return 1;
    }
  }

  int _rangeByDifficulty(
    int d,
    List<int> low,
    List<int> med,
    List<int> high,
    _SeededRng rng,
  ) {
    if (d == 1) return _rngIntRange(rng, low[0], low[1]);
    if (d == 2) return _rngIntRange(rng, med[0], med[1]);
    return _rngIntRange(rng, high[0], high[1]);
  }

  FoundationGeneratedItem _safeFailure(FoundationGenerationContext context) {
    return FoundationGeneratedItem(
      itemId:
          'itm:${context.engineId}:safe:${context.seed}:${context.stepIndex}',
      engineId: context.engineId,
      axisId: context.axisId,
      templateId: 'safe_failure',
      params: <String, Object?>{
        'seed': context.seed,
        'step': context.stepIndex,
      },
      promptAr: 'تعذر توليد سؤال جديد الآن حاول مرة أخرى.',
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
        'خ_قارن_حكم_بدون_معطيات',
        'خ_تحويل_اتجاه_عكسي',
        'خ_عشري_فاصلة',
      ],
      difficulty: 1,
    );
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

  String _fnv1a36(List<Object> parts) {
    var h = 0x811c9dc5;
    for (final part in parts) {
      final s = '$part';
      for (var i = 0; i < s.length; i++) {
        h ^= s.codeUnitAt(i);
        h = _imul32(h, 0x01000193);
      }
    }
    return (h & 0xffffffff).toRadixString(36);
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

  num _jsonNumber(num value) {
    final d = value.toDouble();
    if (d == d.truncateToDouble()) {
      return d.toInt();
    }
    return d;
  }

  String _toArabicDigits(Object value) {
    final s = '$value';
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        out.writeCharCode(0x0660 + (code - 48));
      } else {
        out.writeCharCode(code);
      }
    }
    return out.toString();
  }

  String _fmtInt(num n) {
    final value = n.toInt();
    final sign = value < 0 ? '−' : '';
    final grouped = value.abs().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(grouped)}';
  }

  String _formatDecimal(num value, [int dp = 2]) {
    final factor = 1;
    final rounded =
        ((value * (factor * (10).pow(dp))).round()) / (factor * (10).pow(dp));
    final sign = rounded < 0 ? '−' : '';
    final absValue = rounded.abs();
    final fixed = absValue.toStringAsFixed(dp);
    final parts = fixed.split('.');
    final w = parts[0];
    final f = parts.length > 1 ? parts[1].replaceFirst(RegExp(r'0+$'), '') : '';
    if (f.isEmpty) {
      return '$sign${_toArabicDigits(w)}';
    }
    return '$sign${_toArabicDigits(w)}٫${_toArabicDigits(f)}';
  }

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kThreeDimSolidsReplayJsonByKey[key];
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

class _BuiltTemplate {
  const _BuiltTemplate({
    required this.promptAr,
    required this.explanationAr,
    required this.choices,
    required this.params,
    required this.difficulty,
  });

  final String promptAr;
  final String explanationAr;
  final List<_Choice> choices;
  final Map<String, Object?> params;
  final int difficulty;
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

extension on int {
  int pow(int exp) {
    var result = 1;
    for (var i = 0; i < exp; i++) {
      result *= this;
    }
    return result;
  }
}
