import 'dart:convert';
import 'dart:math' as math;

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_strategy_playbook_replay.dart';

class MaaserStrategyPlaybookEngineAdapter implements FoundationEngineAdapter {
  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    final rng = _Rng(_mixSeed(context.seed, context.stepIndex, context.axisId));
    return switch (context.axisId) {
      'trial_filter_equation' => _trialFilterEquation(context, rng),
      'equality_gate_trials' => _equalityGateTrials(context, rng),
      'smart_constraints' => _smartConstraints(context, rng),
      'visual_mapping_deltas' => _visualMappingDeltas(context, rng),
      'substitution_comparisons' => _substitutionComparisons(context, rng),
      'strategy_selector' => _strategySelector(context, rng),
      _ => _trialFilterEquation(context, rng),
    };
  }

  FoundationGeneratedItem _trialFilterEquation(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA1(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _equalityGateTrials(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA2(rng);
    return _buildFromBuilt(context, built, rng);
  }

  _SeededRng _seededRng(FoundationGenerationContext context) {
    final seed = _rngHashInt([
      'eng:foundation:quant:maaser_strategy_playbook',
      context.axisId,
      context.seed,
      context.stepIndex,
      0,
    ]);
    return _SeededRng(seed);
  }

  FoundationGeneratedItem _buildFromBuilt(
    FoundationGenerationContext context,
    _Built built,
    _SeededRng rng,
  ) {
    final seed = _rngHashInt([
      'eng:foundation:quant:maaser_strategy_playbook',
      context.axisId,
      context.seed,
      context.stepIndex,
      0,
    ]);
    final mcq = _buildChoiceMcq(built.correctLabel, built.choices, rng);
    return FoundationGeneratedItem(
      itemId:
          'itm:eng:foundation:quant:maaser_strategy_playbook:${context.axisId}:${_rngHashInt([seed, built.templateId])}',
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

  _Built _axisA1(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 3);
    if (template == 1) {
      const bagOptions = [24, 30, 32, 36];
      final bag = bagOptions[_rngIntRange(rng, 0, bagOptions.length - 1)];
      final book = bag ~/ 2;
      final total = bag + book;
      return _Built(
        templateId: 'A1.T1',
        params: {'bag': bag, 'book': book, 'total': total, 'tpl': 'A1T1'},
        promptAr:
            'حقيبة + كتاب = ${_formatIntAr(total)}، والكتاب نصف الحقيبة. ما قيمة الحقيبة؟',
        explanationAr: _withExplanation(
          'مجموع مع نسبة ثابتة',
          'إذا كانت الحقيبة س فالكتاب ${_formatFractionAr(1, 2)}س، وبالتجربة الصحيحة نجد س = ${_formatIntAr(bag)}.',
          '${_formatIntAr(bag)} + ${_formatIntAr(book)} = ${_formatIntAr(total)}.',
        ),
        correctLabel: _formatIntAr(bag),
        choices: [
          _LabeledChoice(label: _formatIntAr(bag), tag: 'OK'),
          _LabeledChoice(
            label: _formatIntAr(
              (total / 3).round() < 1 ? 1 : (total / 3).round(),
            ),
            tag: 'خ_عكس_النسبة',
          ),
          _LabeledChoice(
            label: _formatIntAr((total - bag) < 1 ? 1 : (total - bag)),
            tag: 'خ_جمع_بدل_ضرب',
          ),
          _LabeledChoice(
            label: _formatIntAr(bag + 2),
            tag: 'خ_تجربة_غير_محققة',
          ),
        ],
        difficulty: 5,
      );
    }
    if (template == 2) {
      final k = _rngIntRange(rng, 2, 6);
      final x = _rngIntRange(rng, 6, 14);
      final diff = x + k;
      return _Built(
        templateId: 'A1.T2',
        params: {'k': k, 'x': x, 'diff': diff, 'tpl': 'A1T2'},
        promptAr:
            'الفرق بين عددين هو ${_formatIntAr(diff)}، والأكبر يساوي ضعفي الأصغر + ${_formatIntAr(k)}. ما الأصغر؟',
        explanationAr: _withExplanation(
          'فرق مع علاقة ضعف وزيادة',
          'بوضع الأكبر = ٢س + ${_formatIntAr(k)} ينتج الفرق = س + ${_formatIntAr(k)}، إذن س = ${_formatIntAr(x)}.',
          'التحقق: ${_formatIntAr(2 * x + k)} − ${_formatIntAr(x)} = ${_formatIntAr(diff)}.',
        ),
        correctLabel: _formatIntAr(x),
        choices: [
          _LabeledChoice(label: _formatIntAr(x), tag: 'OK'),
          _LabeledChoice(label: _formatIntAr(diff), tag: 'خ_نسيان_الزيادة'),
          _LabeledChoice(
            label: _formatIntAr(diff + k),
            tag: 'خ_زيادة_على_الخطأ',
          ),
          _LabeledChoice(
            label: _formatIntAr((k - x + 2) < 1 ? 1 : (k - x + 2)),
            tag: 'خ_عكس_الطرفين',
          ),
        ],
        difficulty: 6,
      );
    }
    const mOptions = [6, 7, 8, 9];
    final m = mOptions[_rngIntRange(rng, 0, mOptions.length - 1)];
    final correct = _rngIntRange(rng, 5, 12) * m;
    final limit = correct + _rngIntRange(rng, 1, m - 1);
    return _Built(
      templateId: 'A1.T3',
      params: {'m': m, 'limit': limit, 'correct': correct, 'tpl': 'A1T3'},
      promptAr:
          'ما أكبر عدد أقل من ${_formatIntAr(limit)} ويقبل القسمة على ${_formatIntAr(m)}؟',
      explanationAr: _withExplanation(
        'أكبر عدد أقل من حد',
        'ننزل إلى أقرب مضاعف صالح قبل الحد مباشرة، فنحصل على ${_formatIntAr(correct)}.',
        '${_formatIntAr(correct)} < ${_formatIntAr(limit)} وهو من مضاعفات ${_formatIntAr(m)}.',
      ),
      correctLabel: _formatIntAr(correct),
      choices: [
        _LabeledChoice(label: _formatIntAr(correct), tag: 'OK'),
        _LabeledChoice(label: _formatIntAr(correct + m), tag: 'خ_تجاوز_الحد'),
        _LabeledChoice(
          label: _formatIntAr((correct - 1) < 1 ? 1 : (correct - 1)),
          tag: 'خ_نقص_واحد_خطأ',
        ),
        _LabeledChoice(label: _formatIntAr(m), tag: 'خ_بدء_من_الأصغر'),
      ],
      difficulty: 4,
    );
  }

  _Built _axisA2(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 3);
    if (template == 1) {
      final denom = _rngIntRange(rng, 4, 12);
      final x = denom - 1;
      return _Built(
        templateId: 'A2.T1',
        params: {'denom': denom, 'x': x, 'tpl': 'A2T1'},
        promptAr:
            'في المعادلة ${_formatIntAr(12)}⁄(س + ${_formatIntAr(1)}) = ${_formatIntAr(12)}⁄${_formatIntAr(denom)}، ما قيمة س؟',
        explanationAr: _withExplanation(
          'تساوي بسطين',
          'عند تساوي البسطين نساوي المقامين مباشرة.',
          'س + ١ = ${_formatIntAr(denom)} إذن س = ${_formatIntAr(x)}.',
        ),
        correctLabel: _formatIntAr(x),
        choices: [
          _LabeledChoice(label: _formatIntAr(x), tag: 'OK'),
          _LabeledChoice(
            label: _formatIntAr(denom + 1),
            tag: 'خ_تسوية_جمع_بدل_مقامات',
          ),
          _LabeledChoice(
            label: _formatIntAr(
              (denom / 2).floor() < 1 ? 1 : (denom / 2).floor(),
            ),
            tag: 'خ_خطأ_نصف',
          ),
          _LabeledChoice(label: _formatIntAr(x + 2), tag: 'خ_تعويض_بلا_تحقق'),
        ],
        difficulty: 5,
      );
    }
    if (template == 2) {
      final x = _rngIntRange(rng, 3, 11);
      final right = 2 * x + 5;
      return _Built(
        templateId: 'A2.T2',
        params: {'x': x, 'right': right, 'tpl': 'A2T2'},
        promptAr:
            'حل المعادلة: ${_formatIntAr(3)}س + ${_formatIntAr(5)} = ${_formatIntAr(right)} + س.',
        explanationAr: _withExplanation(
          'نقل حدود ثم تبسيط',
          'ننقل س إلى اليسار والثابت إلى اليمين فنحصل على ٢س = ${_formatIntAr(2 * x)}.',
          'إذن س = ${_formatIntAr(x)}.',
        ),
        correctLabel: _formatIntAr(x),
        choices: [
          _LabeledChoice(label: _formatIntAr(x), tag: 'OK'),
          _LabeledChoice(
            label: _formatIntAr((x - 1) < 1 ? 1 : (x - 1)),
            tag: 'خ_إشارة_مقلوبة',
          ),
          _LabeledChoice(label: _formatIntAr(x + 5), tag: 'خ_حذف_حد'),
          _LabeledChoice(
            label: _formatIntAr(
              (_sqrtInt(2 * x)).round() < 1 ? 1 : (_sqrtInt(2 * x)).round(),
            ),
            tag: 'خ_جذر_بدل_تعويض',
          ),
        ],
        difficulty: 6,
      );
    }
    final x = _rngIntRange(rng, 2, 6);
    final power = x + 1;
    final rhs = _powInt(2, power);
    return _Built(
      templateId: 'A2.T3',
      params: {'x': x, 'rhs': rhs, 'power': power, 'tpl': 'A2T3'},
      promptAr:
          'إذا كان ${_formatIntAr(2)}^(س + ${_formatIntAr(1)}) = ${_formatIntAr(rhs)}، فما س؟',
      explanationAr: _withExplanation(
        'قوى بنفس الأساس',
        '${_formatIntAr(rhs)} يساوي ${_formatIntAr(2)}^${_formatIntAr(power)}، إذن س + ١ = ${_formatIntAr(power)}.',
        'س = ${_formatIntAr(x)}.',
      ),
      correctLabel: _formatIntAr(x),
      choices: [
        _LabeledChoice(label: _formatIntAr(x), tag: 'OK'),
        _LabeledChoice(label: _formatIntAr(rhs), tag: 'خ_نسيان_تحويل_العدد'),
        _LabeledChoice(
          label: _formatIntAr(
            (_sqrtInt(power)).round() < 1 ? 1 : (_sqrtInt(power)).round(),
          ),
          tag: 'خ_جذر_خطأ',
        ),
        _LabeledChoice(label: _formatIntAr(power + 1), tag: 'خ_طرح_بدل_جمع'),
      ],
      difficulty: 6,
    );
  }

  _Built _axisA3(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 3);
    if (template == 1) {
      final x = _rngIntRange(rng, 4, 9);
      final value = 8 * x - 13;
      return _Built(
        templateId: 'A3.T1',
        params: {'x': x, 'value': value, 'tpl': 'A3T1'},
        promptAr:
            'أي قيمة صحيحة موجبة لـس تجعل ${_formatIntAr(8)}س − ${_formatIntAr(13)} قابلة للقسمة على ${_formatIntAr(7)}؟',
        explanationAr: _withExplanation(
          'قيد قسمة مباشر',
          'نجرب بسرعة حتى يصبح الناتج مضاعفًا لـ٧، والقيمة الصحيحة هنا س = ${_formatIntAr(x)}.',
          '${_formatIntAr(8 * x)} − ${_formatIntAr(13)} = ${_formatIntAr(value)} و ${_formatIntAr(value)} ÷ ٧ عدد صحيح.',
        ),
        correctLabel: _formatIntAr(x),
        choices: [
          _LabeledChoice(label: _formatIntAr(x), tag: 'OK'),
          _LabeledChoice(
            label: _formatIntAr((x - 1) < 1 ? 1 : (x - 1)),
            tag: 'خ_اختبار_ناتج_غير_مقسم',
          ),
          _LabeledChoice(label: _formatIntAr(x + 1), tag: 'خ_خطأ_باقي_القسمة'),
          _LabeledChoice(label: _formatIntAr(x + 7), tag: 'خ_قفزة_كبيرة'),
        ],
        difficulty: 5,
      );
    }
    if (template == 2) {
      final base = _rngIntRange(rng, 9, 16);
      final p = _nextPrime(base);
      final even = p + 1;
      final compositeOdd = p + 2;
      return _Built(
        templateId: 'A3.T2',
        params: {'base': base, 'p': p, 'tpl': 'A3T2'},
        promptAr: 'ما أصغر عدد أولي أكبر من ${_formatIntAr(base)}؟',
        explanationAr: _withExplanation(
          'قيد أولية',
          'نستبعد الزوجي الأكبر من ٢ ثم نفحص القسمة على القيم الصغيرة.',
          'أصغر عدد أولي بعد ${_formatIntAr(base)} هو ${_formatIntAr(p)}.',
        ),
        correctLabel: _formatIntAr(p),
        choices: [
          _LabeledChoice(label: _formatIntAr(p), tag: 'OK'),
          _LabeledChoice(label: _formatIntAr(even), tag: 'خ_قبول_زوجي'),
          _LabeledChoice(label: _formatIntAr(compositeOdd), tag: 'خ_تحقق_جزئي'),
          _LabeledChoice(label: _formatIntAr(2), tag: 'خ_نسيان_٢'),
        ],
        difficulty: 5,
      );
    }
    final upper = _pickOne(rng, [8, 9, 10]);
    final step = _pickOne(rng, [3, 4]);
    final correct = ((upper - 1) ~/ step) * step;
    return _Built(
      templateId: 'A3.T3',
      params: {'upper': upper, 'step': step, 'correct': correct, 'tpl': 'A3T3'},
      promptAr:
          'اختر أكبر عدد صحيح يحقق الشروط: موجب، أقل من ${_formatIntAr(upper)}، ويقبل القسمة على ${_formatIntAr(step)}.',
      explanationAr: _withExplanation(
        'قيود مزدوجة',
        'نستبعد الصفر ثم نطبق شرط الحد وشرط القسمة معًا.',
        'القيمة الصحيحة هي ${_formatIntAr(correct)}.',
      ),
      correctLabel: _formatIntAr(correct),
      choices: [
        _LabeledChoice(label: _formatIntAr(correct), tag: 'OK'),
        _LabeledChoice(label: _formatIntAr(0), tag: 'خ_قبول_الصفر'),
        _LabeledChoice(label: _formatIntAr(correct + step), tag: 'خ_خرق_الحد'),
        _LabeledChoice(
          label: _formatIntAr(upper - 1),
          tag: 'خ_إهمال_الشرط_الثاني',
        ),
      ],
      difficulty: 5,
    );
  }

  _Built _axisA4(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 3);
    if (template == 1) {
      final d1 = _pickOne(rng, [600, 700, 800]);
      final d2 = _pickOne(rng, [400, 500, 600]);
      final correct = d1 - d2;
      return _Built(
        templateId: 'A4.T1',
        params: {'d1': d1, 'd2': d2, 'correct': correct, 'tpl': 'A4T1'},
        promptAr:
            'خالد أعلى من محمد بـ${_formatIntAr(d1)}، وسليمان أعلى من محمد بـ${_formatIntAr(d2)}. كم خالد أعلى من سليمان؟',
        explanationAr: _withExplanation(
          'فرق الفروق بثبات المرجع',
          'نفس المرجع هو محمد، إذن المطلوب = ${_formatIntAr(d1)} − ${_formatIntAr(d2)}.',
          'الناتج ${_formatIntAr(correct)}.',
        ),
        correctLabel: _formatIntAr(correct),
        choices: [
          _LabeledChoice(label: _formatIntAr(correct), tag: 'OK'),
          _LabeledChoice(label: _formatIntAr(d1 + d2), tag: 'خ_جمع_بدل_طرح'),
          _LabeledChoice(label: _formatIntAr(-correct), tag: 'خ_عكس_الفوق_تحت'),
          _LabeledChoice(label: _formatIntAr(d2), tag: 'خ_اختيار_مرجع_خاطئ'),
        ],
        difficulty: 4,
      );
    }
    if (template == 2) {
      final aB = _pickOne(rng, [300, 350, 400]);
      final bC = _pickOne(rng, [120, 150, 180]);
      final cD = _pickOne(rng, [80, 90, 100]);
      final correct = aB + bC + cD;
      return _Built(
        templateId: 'A4.T2',
        params: {
          'aB': aB,
          'bC': bC,
          'cD': cD,
          'correct': correct,
          'tpl': 'A4T2',
        },
        promptAr:
            'أ أعلى من ب بـ${_formatIntAr(aB)}، وب أعلى من ج بـ${_formatIntAr(bC)}، وج أعلى من د بـ${_formatIntAr(cD)}. كم أ أعلى من د؟',
        explanationAr: _withExplanation(
          'تراكم فروق متسلسل',
          'نجمع الفروق على نفس اتجاه السلسلة.',
          '${_formatIntAr(aB)} + ${_formatIntAr(bC)} + ${_formatIntAr(cD)} = ${_formatIntAr(correct)}.',
        ),
        correctLabel: _formatIntAr(correct),
        choices: [
          _LabeledChoice(label: _formatIntAr(correct), tag: 'OK'),
          _LabeledChoice(label: _formatIntAr(aB + bC), tag: 'خ_تراكم_خاطئ'),
          _LabeledChoice(
            label: _formatIntAr(aB - bC + cD),
            tag: 'خ_نسيان_إشارة',
          ),
          _LabeledChoice(label: _formatIntAr(aB), tag: 'خ_مقارنة_بلا_مرجع'),
        ],
        difficulty: 6,
      );
    }
    return _Built(
      templateId: 'A4.T3',
      params: {'tpl': 'A4T3'},
      promptAr:
          'نعلم أن أ أعلى من ب، و ج أعلى من ب. هل يمكن الجزم أيهما أعلى: أ أم ج؟',
      explanationAr: _withExplanation(
        'علاقة بلا مقدار',
        'غياب القيم يمنع بناء فرق ثابت بين أ و ج.',
        'لا يمكن الحسم من هذه المعطيات وحدها.',
      ),
      correctLabel: 'المعطيات غير كافية',
      choices: _comparisonChoices('المعطيات غير كافية', [
        'خ_استنتاج_قاطع',
        'خ_تسلسل_وهمي',
        'خ_خلط_منطقي',
      ]),
      difficulty: 5,
    );
  }

  _Built _axisA5(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 3);
    if (template == 1) {
      return _Built(
        templateId: 'A5.T1',
        params: {'tpl': 'A5T1', 'bound': 6},
        promptAr:
            'إذا كان س > ٦، فقارن بين: القيمة الأولى = س، والقيمة الثانية = ٢س − ٦.',
        explanationAr: _withExplanation(
          'استبدال مع فحص حافة',
          'نجرب س = ٧ ثم نقترب من الحافة س = ٦٫١ فنجد الثانية أكبر في الحالتين.',
          'لأن ٢س − ٦ > س عندما س > ٦.',
        ),
        correctLabel: 'القيمة الثانية أكبر',
        choices: _comparisonChoices('القيمة الثانية أكبر', [
          'خ_اختبار_قيمة_واحدة',
          'خ_اختيار_قيمة_لا_تحقق_الشرط',
          'خ_حافة_مهملة',
        ]),
        difficulty: 6,
      );
    }
    if (template == 2) {
      return _Built(
        templateId: 'A5.T2',
        params: {'tpl': 'A5T2', 'bound': 3},
        promptAr:
            'إذا كان س عددًا فرديًا موجبًا وأكبر من ١، فقارن بين: القيمة الأولى = س × س، والقيمة الثانية = س + س.',
        explanationAr: _withExplanation(
          'زوجي فردي مع استبدال مضبوط',
          'نجرب س = ٣ فنحصل على ٩ مقابل ٦، والاتجاه يبقى نفسه للقيم الأكبر.',
          'القيمة الأولى أكبر لكل س فردي موجب أكبر من ١.',
        ),
        correctLabel: 'القيمة الأولى أكبر',
        choices: _comparisonChoices('القيمة الأولى أكبر', [
          'خ_قاعدة_زوجي_خطأ',
          'خ_خلط_الضرب',
          'خ_استبدال_غير_مضبوط',
        ]),
        difficulty: 6,
      );
    }
    return _Built(
      templateId: 'A5.T3',
      params: {'tpl': 'A5T3'},
      promptAr:
          'إذا كان س > ٠ فقط، فقارن بين: القيمة الأولى = س، والقيمة الثانية = ٣.',
      explanationAr: _withExplanation(
        'فحص كفاية المعطيات',
        'يمكن أن تكون س = ١ أو س = ٣ أو س = ٥، فتتغير النتيجة.',
        'إذن لا يوجد حكم واحد دائم.',
      ),
      correctLabel: 'المعطيات غير كافية',
      choices: _comparisonChoices('المعطيات غير كافية', [
        'خ_مثال_واحد',
        'خ_اختيار_أمثلة_منحازة',
        'خ_خلط_قيود',
      ]),
      difficulty: 5,
    );
  }

  _Built _axisA6(_SeededRng rng) {
    final template = _rngIntRange(rng, 1, 2);
    if (template == 1) {
      const correct = 'تجربة الخيارات وبناء المعادلة';
      return _Built(
        templateId: 'A6.T1',
        params: {'tpl': 'A6T1'},
        promptAr:
            'سؤال يقول: مجموع عددين مع نسبة ثابتة بينهما والمطلوب قيمة أحدهما سريعًا. ما الأداة الأنسب؟',
        explanationAr: _withExplanation(
          'تحديد نمط صياغة',
          'وجود مجموع مع نسبة يجعل تصفية الخيارات أسرع من حل طويل.',
          'اختيار الأداة الأقصر زمنًا.',
        ),
        correctLabel: correct,
        choices: [
          _LabeledChoice(label: correct, tag: 'OK'),
          _LabeledChoice(label: 'حل جبري مطوّل', tag: 'خ_اختيار_حل_طويل'),
          _LabeledChoice(
            label: 'رسم طبقات الفروق',
            tag: 'خ_اختيار_رسم_بلا_فروقات',
          ),
          _LabeledChoice(
            label: 'استبدال حر في كل خطوة',
            tag: 'خ_استبدال_في_معادلة',
          ),
        ],
        difficulty: 4,
      );
    }
    const correct = 'اختيار الاستراتيجية بالقرار السريع';
    return _Built(
      templateId: 'A6.T2',
      params: {'tpl': 'A6T2'},
      promptAr:
          'إذا ظهر في السؤال تلميح زمن قصير وصياغة مقارنة مباشرة، فما القرار الأنسب أولًا؟',
      explanationAr: _withExplanation(
        'إشارة وقت مع نمط',
        'نبدأ بتصنيف النمط ثم نلتقط الأداة الأسرع بدل التوسع.',
        'القرار الصحيح يسبق التنفيذ.',
      ),
      correctLabel: correct,
      choices: [
        _LabeledChoice(label: correct, tag: 'OK'),
        _LabeledChoice(
          label: 'تجاهل الزمن والبدء بحل تفصيلي',
          tag: 'خ_تجاهل_إشارة_الوقت',
        ),
        _LabeledChoice(
          label: 'بدء عشوائي بلا تصنيف للنمط',
          tag: 'خ_عدم_التعرف_على_نمط',
        ),
        _LabeledChoice(
          label: 'خلط بين محاور المقارنة والفروق',
          tag: 'خ_خلط_محاور',
        ),
      ],
      difficulty: 4,
    );
  }

  int _pickOne(_SeededRng rng, List<int> values) {
    return values[_rngIntRange(rng, 0, values.length - 1)];
  }

  bool _isPrime(int n) {
    if (n < 2) return false;
    for (var i = 2; i * i <= n; i++) {
      if (n % i == 0) return false;
    }
    return true;
  }

  int _nextPrime(int n) {
    var x = n + 1;
    if (x < 2) x = 2;
    while (!_isPrime(x)) {
      x += 1;
    }
    return x;
  }

  List<_LabeledChoice> _comparisonChoices(
    String correct,
    List<String> wrongTags,
  ) {
    const all = [
      'القيمة الأولى أكبر',
      'القيمة الثانية أكبر',
      'القيمتان متساويتان',
      'المعطيات غير كافية',
    ];
    final wrongs = all.where((e) => e != correct).toList(growable: false);
    return [
      _LabeledChoice(label: correct, tag: 'OK'),
      _LabeledChoice(label: wrongs[0], tag: wrongTags[0]),
      _LabeledChoice(label: wrongs[1], tag: wrongTags[1]),
      _LabeledChoice(label: wrongs[2], tag: wrongTags[2]),
    ];
  }

  int _powInt(int base, int exp) {
    var out = 1;
    for (var i = 0; i < exp; i++) {
      out *= base;
    }
    return out;
  }

  double _sqrtInt(int value) => value < 0 ? 0 : math.sqrt(value.toDouble());

  String _withExplanation(String idea, String quick, String verify) {
    return 'إشارة القرار: $idea\nالتنفيذ السريع: $quick\nتحقق: $verify';
  }

  _ChoiceMcq _buildChoiceMcq(
    String correctLabel,
    List<_LabeledChoice> choices,
    _SeededRng rng,
  ) {
    final byLabel = <String, _LabeledChoice>{};
    byLabel[correctLabel] = _LabeledChoice(label: correctLabel, tag: 'OK');
    for (final choice in choices) {
      if (choice.label.isEmpty ||
          choice.label == correctLabel ||
          (choice.tag == 'OK' && choice.label != correctLabel) ||
          byLabel.containsKey(choice.label)) {
        continue;
      }
      byLabel[choice.label] = choice;
    }
    final options = byLabel.values.toList(growable: true);
    var filler = 1;
    while (options.length < 4) {
      final label = 'اختيار ${_formatIntAr(filler)}';
      if (!byLabel.containsKey(label)) {
        final fill = _LabeledChoice(label: label, tag: 'خ_خيار_تكميلي');
        options.add(fill);
        byLabel[label] = fill;
      }
      filler += 1;
    }
    final shuffled = _shuffle(options.take(4).toList(), rng);
    var correctIndex = shuffled.indexWhere((e) => e.label == correctLabel);
    if (correctIndex < 0) {
      shuffled[0] = _LabeledChoice(label: correctLabel, tag: 'OK');
      correctIndex = 0;
    }
    final tags = <String>[];
    for (var i = 0; i < shuffled.length; i++) {
      final choice = shuffled[i];
      tags.add(
        i == correctIndex
            ? 'OK'
            : (choice.tag == 'OK' ? 'خ_خيار_تكميلي' : choice.tag),
      );
    }
    return _ChoiceMcq(
      choices: shuffled.map((e) => e.label).toList(growable: false),
      correctIndex: correctIndex.clamp(0, 3),
      tags: tags.take(4).toList(growable: false),
    );
  }

  List<_LabeledChoice> _shuffle(List<_LabeledChoice> list, _SeededRng rng) {
    final copy = List<_LabeledChoice>.from(list);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _rngIntRange(rng, 0, i);
      final t = copy[i];
      copy[i] = copy[j];
      copy[j] = t;
    }
    return copy;
  }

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

  String _formatFractionAr(int n, int d) {
    final s = _simplifyFraction(n, d);
    if (s.d == 1) return _formatIntAr(s.n);
    return '${_formatIntAr(s.n)}⁄${_formatIntAr(s.d)}';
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

  FoundationGeneratedItem _smartConstraints(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA3(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _visualMappingDeltas(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA4(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _substitutionComparisons(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA5(rng);
    return _buildFromBuilt(context, built, rng);
  }

  FoundationGeneratedItem _strategySelector(
    FoundationGenerationContext context,
    _Rng _,
  ) {
    final rng = _seededRng(context);
    final built = _axisA6(rng);
    return _buildFromBuilt(context, built, rng);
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
    final raw = kMaaserStrategyPlaybookReplayJsonByKey[key];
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

class _Built {
  const _Built({
    required this.templateId,
    required this.params,
    required this.promptAr,
    required this.explanationAr,
    required this.correctLabel,
    required this.choices,
    required this.difficulty,
  });

  final String templateId;
  final Map<String, Object?> params;
  final String promptAr;
  final String explanationAr;
  final String correctLabel;
  final List<_LabeledChoice> choices;
  final int difficulty;
}

class _LabeledChoice {
  const _LabeledChoice({required this.label, required this.tag});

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
    final span = max - min + 1;
    return min + (nextInt() % span);
  }
}
