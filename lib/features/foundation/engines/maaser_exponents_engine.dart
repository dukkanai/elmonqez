import 'dart:convert';

import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_generation_policy.dart';
import 'replay/maaser_exponents_replay.dart';

class MaaserExponentsEngineAdapter implements FoundationEngineAdapter {
  static const String _engineId = 'maaserExponents';
  static const List<String> _digits = <String>[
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

  static const List<String> _compareChoices = <String>[
    'القيمة الأولى أكبر',
    'القيمة الثانية أكبر',
    'متساويتان',
    'المعطيات غير كافية',
  ];

  @override
  FoundationGeneratedItem generateItem(FoundationGenerationContext context) {
    final replayItem = _tryReplay(context);
    if (replayItem != null) {
      return replayItem;
    }
    return switch (context.axisId) {
      'speedBank' => _speedBank(context),
      'decisionGate' => _decisionGate(context),
      'zeroExponent' => _zeroExponent(context),
      'equalBase' => _equalBase(context),
      'equalExponentOddEven' => _equalExponentOddEven(context),
      'sameExponentDifferentBase' => _sameExponentDifferentBase(context),
      'reverseEngineering' => _reverseEngineering(context),
      'powerOfPower' => _powerOfPower(context),
      'sameBaseMulDiv' => _sameBaseMulDiv(context),
      'factorizationGate' => _factorizationGate(context),
      'signManagement' => _signManagement(context),
      'negativeExponentFlip' => _negativeExponentFlip(context),
      'bigExponentBenchmark' => _bigExponentBenchmark(context),
      _ => _speedBank(context),
    };
  }

  FoundationGeneratedItem _speedBank(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'pow_two',
      'pow_three',
      'square',
    ]);
    final rng = _seededRng(context, [template]);

    if (template == 'pow_two') {
      final e = _rngIntRange(rng, 4, 8);
      final correct = _pow(2, e);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'b': 2, 'e': e},
        promptAr: 'احسب ${_formatPow(2, e)}',
        explanationAr: 'في أساس اثنين نعتمد التضعيف المتتابع',
        choices: [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(e * e), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(
            label: _formatInt(correct + _pow(2, e - 1)),
            tag: 'خ_جمع_بدل_ضرب_الأسس',
          ),
          _Choice(label: _formatInt(correct - 2), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'pow_three') {
      final e = _rngIntRange(rng, 3, 6);
      final correct = _pow(3, e);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'b': 3, 'e': e},
        promptAr: 'احسب ${_formatPow(3, e)}',
        explanationAr: 'الأس يعني تكرار ضرب الأساس في نفسه',
        choices: [
          _Choice(label: _formatInt(correct), tag: 'OK'),
          _Choice(label: _formatInt(e * 3), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(correct + 3), tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(label: _formatInt(correct - 3), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 4,
      );
    }

    final n = _rngIntRange(rng, 11, 18);
    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'n': n},
      promptAr: 'احسب ${_formatPow(n, 2)}',
      explanationAr: 'التربيع يعني ضرب العدد في نفسه',
      choices: [
        _Choice(label: _formatInt(n * n), tag: 'OK'),
        _Choice(label: _formatInt(n + n), tag: 'خ_خلط_الأساس_والأس'),
        _Choice(label: _formatInt(n * n + n), tag: 'خ_جمع_بدل_ضرب_الأسس'),
        _Choice(label: _formatInt(n * n - n), tag: 'خ_مقارنة_السوالب'),
      ],
      difficulty: 3,
    );
  }

  FoundationGeneratedItem _decisionGate(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'pick_mul',
      'pick_compare',
      'not_enough',
    ]);

    if (template == 'pick_mul') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'mode': 'mul'},
        promptAr:
            'أي قاعدة أنسب لتبسيط ${_formatPow(5, 7)} × ${_formatPow(5, 3)} ؟',
        explanationAr: 'القاعدة الأسرع هنا هي جمع الأسس لأن الأساس متشابه',
        choices: const [
          _Choice(label: 'جمع الأسس', tag: 'OK'),
          _Choice(label: 'طرح الأسس', tag: 'خ_جمع_بدل_طرح_في_القسمة'),
          _Choice(label: 'ضرب الأسس', tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(label: 'المعطيات غير كافية', tag: 'خ_غير_كاف'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'pick_compare') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'mode': 'cmp'},
        promptAr:
            'أي طريقة أسرع لمقارنة ${_formatPow(2, 10)} و ${_formatPow(4, 5)} ؟',
        explanationAr: 'الأفضل توحيد الأساس إلى اثنين ثم المقارنة المباشرة',
        choices: const [
          _Choice(label: 'توحيد الأساس', tag: 'OK'),
          _Choice(label: 'اعتبارهما غير قابلين للمقارنة', tag: 'خ_غير_كاف'),
          _Choice(label: 'اختيار أكبر أس فقط', tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: 'المعطيات غير كافية', tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 6,
      );
    }

    return _mkCompareItem(
      context: context,
      templateId: template,
      params: {'mode': 'unknown_sign'},
      promptAr: 'قارن بين س أس ${_formatInt(2)} و س أس ${_formatInt(3)}',
      explanationAr: 'بدون معرفة إشارة س لا يمكن الحسم يقينا',
      tags: const ['خ_مقارنة_السوالب', 'خ_خلط_الأساس_والأس', 'خ_غير_كاف', 'OK'],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _zeroExponent(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const ['basic', 'sum', 'equation']);
    final rng = _seededRng(context, [template]);

    if (template == 'basic') {
      final b = _rngIntRange(rng, 2, 12);
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'b': b},
        promptAr: 'احسب ${_formatPow(b, 0)}',
        explanationAr: 'قاعدة الأس صفر تعطي واحدا دائما للأساس غير الصفر',
        choices: [
          _Choice(label: _formatInt(1), tag: 'OK'),
          _Choice(label: _formatInt(0), tag: 'خ_نسي_الأس_صفر'),
          _Choice(label: _formatInt(b), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(b - 1), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 3,
      );
    }

    if (template == 'sum') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'a': 9, 'b': 4},
        promptAr: 'احسب ${_formatPow(9, 0)} + ${_formatPow(4, 0)}',
        explanationAr: 'كل حد يساوي واحدا ثم نجمع',
        choices: [
          _Choice(label: _formatInt(2), tag: 'OK'),
          _Choice(label: _formatInt(1), tag: 'خ_نسي_الأس_صفر'),
          _Choice(label: _formatInt(13), tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(label: _formatInt(0), tag: 'خ_خلط_الأساس_والأس'),
        ],
        difficulty: 4,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: {'base': 5},
      promptAr: 'إذا ${_formatPow(5, 0)} = ${_formatPowVar(5)} فما قيمة س؟',
      explanationAr: 'حتى يتساوى الطرفان يلزم أن يكون الأس صفرا',
      choices: [
        _Choice(label: _formatInt(0), tag: 'OK'),
        _Choice(label: _formatInt(1), tag: 'خ_نسي_الأس_صفر'),
        _Choice(label: _formatInt(5), tag: 'خ_خلط_الأساس_والأس'),
        _Choice(label: _formatInt(-1), tag: 'خ_قلب_الأس_السالب'),
      ],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _equalBase(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'direct',
      'ask_expression',
      'shifted',
    ]);

    if (template == 'direct') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'e': 6},
        promptAr: 'إذا ${_formatPowVar(3)} = ${_formatPow(3, 6)} فإن س يساوي',
        explanationAr: 'عند تساوي الأساس تتساوى الأسس',
        choices: [
          _Choice(label: _formatInt(6), tag: 'OK'),
          _Choice(label: _formatInt(3), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(7), tag: 'خ_المطلوب_ليس_المجهول'),
          _Choice(label: _formatInt(0), tag: 'خ_نسي_الأس_صفر'),
        ],
        difficulty: 4,
      );
    }

    if (template == 'ask_expression') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: {'e': 4},
        promptAr:
            'إذا ${_formatPowVar(2)} = ${_formatPow(2, 4)} فأوجد ${_formatInt(3)}ل',
        explanationAr: 'المطلوب ثلاثة ل وليس ل',
        choices: [
          _Choice(label: _formatInt(12), tag: 'OK'),
          _Choice(label: _formatInt(4), tag: 'خ_المطلوب_ليس_المجهول'),
          _Choice(label: _formatInt(8), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(3), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'إذا ${_formatInt(5)} أس (س + ${_formatInt(1)}) = ${_formatPow(5, 7)} فإن س يساوي',
      explanationAr: 'نساوي الأسين ثم نطرح واحدا',
      choices: [
        _Choice(label: _formatInt(6), tag: 'OK'),
        _Choice(label: _formatInt(7), tag: 'خ_المطلوب_ليس_المجهول'),
        _Choice(label: _formatInt(5), tag: 'خ_خلط_الأساس_والأس'),
        _Choice(label: _formatInt(1), tag: 'خ_مقارنة_السوالب'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _equalExponentOddEven(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const ['even', 'odd', 'compare']);

    if (template == 'even') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'حل ${_formatPowVarWithVarExp('س', 2)} = ${_formatInt(25)}',
        explanationAr: 'الأس الزوجي يعطي حلين متعاكسين',
        choices: [
          _Choice(label: '٥ أو −٥', tag: 'OK'),
          _Choice(label: _formatInt(5), tag: 'خ_نسي_±_في_الزوجي'),
          _Choice(label: _formatInt(-5), tag: 'خ_مقارنة_السوالب'),
          _Choice(label: _formatInt(25), tag: 'خ_خلط_الأساس_والأس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'odd') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'حل ${_formatPowVarWithVarExp('س', 3)} = ${_formatInt(-27)}',
        explanationAr: 'الأس الفردي يعطي حلا واحدا بإشارة مطابقة',
        choices: [
          _Choice(label: _formatInt(-3), tag: 'OK'),
          _Choice(label: _formatInt(3), tag: 'خ_مقارنة_السوالب'),
          _Choice(label: '٣ أو −٣', tag: 'خ_نسي_±_في_الزوجي'),
          _Choice(label: _formatInt(9), tag: 'خ_خلط_الأساس_والأس'),
        ],
        difficulty: 5,
      );
    }

    return _mkCompareItem(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'قارن بين ${_formatPow(-2, 4, parenthesizeBase: true)} و ${_formatPow(2, 4)}',
      explanationAr: 'كلاهما موجب وبنفس القيمة',
      tags: const ['خ_مقارنة_السوالب', 'خ_إشارة_خارج_القوس', 'OK', 'خ_غير_كاف'],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _sameExponentDifferentBase(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'basic',
      'variant',
      'ask_target',
    ]);

    if (template == 'basic') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'إذا ${_formatPowVar(2)} = ${_formatPowVar(5)} فإن س يساوي',
        explanationAr: 'الأس المشترك مع أساسين مختلفين يؤدي غالبا إلى الصفر',
        choices: [
          _Choice(label: _formatInt(0), tag: 'OK'),
          _Choice(label: _formatInt(1), tag: 'خ_أس_مشترك_مختلف_أساس'),
          _Choice(label: _formatInt(2), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(-1), tag: 'خ_قلب_الأس_السالب'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'variant') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'إذا ${_formatPowVar(3)} = ${_formatPowVar(9)} فما قيمة س؟',
        explanationAr: 'تساوي الطرفين يتحقق عند الأس صفر',
        choices: [
          _Choice(label: _formatInt(0), tag: 'OK'),
          _Choice(label: _formatInt(1), tag: 'خ_أس_مشترك_مختلف_أساس'),
          _Choice(label: _formatInt(2), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: 'لا حل', tag: 'خ_غير_كاف'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'إذا ${_formatPowVar(4)} = ${_formatPowVar(7)} فأوجد ${_formatInt(4)}س',
      explanationAr: 'نجد س أولا ثم نحسب المطلوب',
      choices: [
        _Choice(label: _formatInt(0), tag: 'OK'),
        _Choice(label: _formatInt(4), tag: 'خ_المطلوب_ليس_المجهول'),
        _Choice(label: _formatInt(1), tag: 'خ_أس_مشترك_مختلف_أساس'),
        _Choice(label: _formatInt(-4), tag: 'خ_قلب_الأس_السالب'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _reverseEngineering(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'target_not_x',
      'shift',
      'next_power',
    ]);

    if (template == 'target_not_x') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'إذا ${_formatPowVar(2)} = ${_formatInt(16)} فأوجد ${_formatInt(3)}ل',
        explanationAr: 'المطلوب مضاعف المجهول',
        choices: [
          _Choice(label: _formatInt(12), tag: 'OK'),
          _Choice(label: _formatInt(4), tag: 'خ_المطلوب_ليس_المجهول'),
          _Choice(label: _formatInt(8), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(3), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 6,
      );
    }

    if (template == 'shift') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'إذا ${_formatInt(3)} أس (س − ${_formatInt(1)}) = ${_formatPow(3, 4)} فأوجد س',
        explanationAr: 'بعد مساواة الأسين نعيد الإزاحة',
        choices: [
          _Choice(label: _formatInt(5), tag: 'OK'),
          _Choice(label: _formatInt(4), tag: 'خ_المطلوب_ليس_المجهول'),
          _Choice(label: _formatInt(3), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(1), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 6,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'إذا ${_formatPowVar(2)} = ${_formatInt(32)} فأي قيمة تساوي ${_formatInt(2)} أس (ل + ${_formatInt(1)}) ؟',
      explanationAr: 'زيادة الأس واحدا تعني الضرب في الأساس',
      choices: [
        _Choice(label: _formatInt(64), tag: 'OK'),
        _Choice(label: _formatInt(32), tag: 'خ_المطلوب_ليس_المجهول'),
        _Choice(label: _formatInt(16), tag: 'خ_خلط_الأساس_والأس'),
        _Choice(label: _formatInt(6), tag: 'خ_مقارنة_السوالب'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _powerOfPower(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'direct',
      'paren_trap',
      'nested',
    ]);

    if (template == 'direct') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'بس ط (${_formatPow(2, 3)}) أس ${_formatInt(4)}',
        explanationAr: 'قاعدة أس الأس هي ضرب الأسين',
        choices: [
          _Choice(label: _formatPow(2, 12), tag: 'OK'),
          _Choice(label: _formatPow(2, 7), tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(label: _formatPow(2, 1), tag: 'خ_جمع_بدل_طرح_في_القسمة'),
          _Choice(label: _formatPow(8, 4), tag: 'خ_فرق_القوس_في_أس_الأس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'paren_trap') {
      return _mkCompareItem(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'قارن بين ${_formatPow(-5, 2, parenthesizeBase: true)} و −(${_formatPow(5, 2)})',
        explanationAr: 'القوس يجعل الأولى موجبة والثانية سالبة',
        tags: const [
          'OK',
          'خ_إشارة_خارج_القوس',
          'خ_مقارنة_السوالب',
          'خ_غير_كاف',
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'أي تبسيط صحيح لـ (${_formatPow(3, 2)}) أس ${_formatInt(3)} ؟',
      explanationAr: 'نحافظ على الأساس ونضرب الأسين',
      choices: [
        _Choice(label: _formatPow(3, 6), tag: 'OK'),
        _Choice(label: _formatPow(3, 5), tag: 'خ_جمع_بدل_ضرب_الأسس'),
        _Choice(label: _formatPow(9, 3), tag: 'خ_فرق_القوس_في_أس_الأس'),
        _Choice(label: _formatPow(3, 1), tag: 'خ_جمع_بدل_طرح_في_القسمة'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _sameBaseMulDiv(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'mul',
      'div',
      'ab_same_exp',
    ]);

    if (template == 'mul') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'بس ط ${_formatPow(7, 4)} × ${_formatPow(7, 3)}',
        explanationAr: 'في الضرب نجمع الأسس',
        choices: [
          _Choice(label: _formatPow(7, 7), tag: 'OK'),
          _Choice(label: _formatPow(7, 12), tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(label: _formatPow(7, 1), tag: 'خ_جمع_بدل_طرح_في_القسمة'),
          _Choice(label: _formatPow(49, 4), tag: 'خ_قاعدة_ab_نفس_الأس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'div') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'بس ط ${_formatPow(9, 6)} ÷ ${_formatPow(9, 2)}',
        explanationAr: 'في القسمة نطرح الأسس',
        choices: [
          _Choice(label: _formatPow(9, 4), tag: 'OK'),
          _Choice(label: _formatPow(9, 8), tag: 'خ_جمع_بدل_طرح_في_القسمة'),
          _Choice(label: _formatPow(9, 3), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatPow(9, 1), tag: 'خ_جمع_بدل_ضرب_الأسس'),
        ],
        difficulty: 5,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'أي مساواة صحيحة؟',
      explanationAr: 'عند تساوي الأس نضرب الأساسين',
      choices: [
        _Choice(
          label:
              '${_formatPow(2, 3)} × ${_formatPow(5, 3)} = ${_formatPow(10, 3)}',
          tag: 'OK',
        ),
        _Choice(
          label:
              '${_formatPow(2, 3)} × ${_formatPow(5, 3)} = ${_formatPow(7, 3)}',
          tag: 'خ_قاعدة_ab_نفس_الأس',
        ),
        _Choice(
          label:
              '${_formatPow(2, 3)} × ${_formatPow(5, 3)} = ${_formatPow(10, 6)}',
          tag: 'خ_جمع_بدل_ضرب_الأسس',
        ),
        _Choice(
          label:
              '${_formatPow(2, 3)} × ${_formatPow(5, 3)} = ${_formatPow(25, 3)}',
          tag: 'خ_أس_مشترك_مختلف_أساس',
        ),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _factorizationGate(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'extract_plus',
      'extract_minus',
      'analysis',
    ]);

    if (template == 'extract_plus') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'عامل: ${_formatPow(2, 6)} + ${_formatPow(2, 4)}',
        explanationAr: 'نستخرج القوة الأصغر كعامل مشترك',
        choices: [
          _Choice(
            label:
                '${_formatPow(2, 4)} × (${_formatPow(2, 2)} + ${_formatInt(1)})',
            tag: 'OK',
          ),
          _Choice(label: _formatPow(2, 10), tag: 'خ_عامل_مشترك_مفقود'),
          _Choice(
            label:
                '${_formatPow(2, 2)} × (${_formatPow(2, 4)} + ${_formatInt(1)})',
            tag: 'خ_قاعدة_ab_نفس_الأس',
          ),
          _Choice(
            label: '${_formatPow(2, 4)} + ${_formatPow(2, 2)}',
            tag: 'خ_جمع_بدل_ضرب_الأسس',
          ),
        ],
        difficulty: 7,
      );
    }

    if (template == 'extract_minus') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'عامل: ${_formatPow(3, 5)} − ${_formatPow(3, 3)}',
        explanationAr: 'قاعدة العامل المشترك تنطبق على الطرح أيضا',
        choices: [
          _Choice(
            label:
                '${_formatPow(3, 3)} × (${_formatPow(3, 2)} − ${_formatInt(1)})',
            tag: 'OK',
          ),
          _Choice(
            label:
                '${_formatPow(3, 2)} × (${_formatPow(3, 3)} − ${_formatInt(1)})',
            tag: 'خ_عامل_مشترك_مفقود',
          ),
          _Choice(label: _formatPow(3, 8), tag: 'خ_جمع_بدل_ضرب_الأسس'),
          _Choice(
            label: '${_formatPow(3, 3)} − ${_formatPow(3, 2)}',
            tag: 'خ_قاعدة_ab_نفس_الأس',
          ),
        ],
        difficulty: 7,
      );
    }

    return _buildItemWithChoices(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'أي تحليل صحيح لـ ${_formatPow(5, 4)} + ${_formatPow(5, 3)} ؟',
      explanationAr: 'العامل المشترك هو خمسة أس ثلاثة',
      choices: [
        _Choice(
          label: '${_formatPow(5, 3)} × (${_formatInt(5)} + ${_formatInt(1)})',
          tag: 'OK',
        ),
        _Choice(label: _formatPow(5, 7), tag: 'خ_عامل_مشترك_مفقود'),
        _Choice(
          label:
              '${_formatPow(5, 1)} × (${_formatPow(5, 3)} + ${_formatInt(1)})',
          tag: 'خ_قاعدة_ab_نفس_الأس',
        ),
        _Choice(label: 'المعطيات غير كافية', tag: 'خ_غير_كاف'),
      ],
      difficulty: 6,
    );
  }

  FoundationGeneratedItem _signManagement(FoundationGenerationContext context) {
    final template = _pickTemplate(context, const [
      'outside_inside',
      'inside_odd',
      'compare_forms',
    ]);

    if (template == 'outside_inside') {
      return _mkCompareItem(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'قارن بين −(${_formatPow(5, 6)}) و ${_formatPow(-5, 6, parenthesizeBase: true)}',
        explanationAr: 'الأول سالب والثاني موجب',
        tags: const [
          'خ_مقارنة_السوالب',
          'OK',
          'خ_إشارة_خارج_القوس',
          'خ_غير_كاف',
        ],
        difficulty: 7,
      );
    }

    if (template == 'inside_odd') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'احسب ${_formatPow(-2, 5, parenthesizeBase: true)}',
        explanationAr: 'الأس الفردي يحافظ على السالب',
        choices: [
          _Choice(label: _formatInt(-32), tag: 'OK'),
          _Choice(label: _formatInt(32), tag: 'خ_إشارة_خارج_القوس'),
          _Choice(label: _formatInt(-10), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatInt(10), tag: 'خ_مقارنة_السوالب'),
        ],
        difficulty: 5,
      );
    }

    return _mkCompareItem(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'قارن بين ${_formatPow(-3, 4, parenthesizeBase: true)} و −(${_formatPow(3, 4)})',
      explanationAr: 'الأس الزوجي يجعل الأولى موجبة بينما الثانية سالبة',
      tags: const ['OK', 'خ_مقارنة_السوالب', 'خ_إشارة_خارج_القوس', 'خ_غير_كاف'],
      difficulty: 7,
    );
  }

  FoundationGeneratedItem _negativeExponentFlip(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const [
      'basic',
      'with_mul',
      'compare',
    ]);

    if (template == 'basic') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'بس ط ${_formatPow(3, -2)}',
        explanationAr: 'الأس السالب يعني المقلوب',
        choices: [
          _Choice(label: _formatFrac(1, 9), tag: 'OK'),
          _Choice(label: _formatInt(9), tag: 'خ_قلب_الأس_السالب'),
          _Choice(label: _formatFrac(2, 3), tag: 'خ_خلط_الأساس_والأس'),
          _Choice(label: _formatFrac(1, 6), tag: 'خ_جمع_بدل_ضرب_الأسس'),
        ],
        difficulty: 5,
      );
    }

    if (template == 'with_mul') {
      return _buildItemWithChoices(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'بس ط ${_formatPow(2, -3)} × ${_formatPow(2, 5)}',
        explanationAr: 'حوّل السالب إلى مقلوب ثم طبّق قاعدة الجمع',
        choices: [
          _Choice(label: _formatPow(2, 2), tag: 'OK'),
          _Choice(label: _formatPow(2, 8), tag: 'خ_قلب_الأس_السالب'),
          _Choice(label: _formatPow(2, -2), tag: 'خ_جمع_بدل_طرح_في_القسمة'),
          _Choice(label: _formatFrac(1, 4), tag: 'خ_خلط_الأساس_والأس'),
        ],
        difficulty: 6,
      );
    }

    return _mkCompareItem(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr: 'قارن بين ${_formatPow(5, -1)} و ${_formatFrac(1, 5)}',
      explanationAr: 'خمسة أس سالب واحد يساوي واحدا على خمسة',
      tags: const ['خ_قلب_الأس_السالب', 'خ_مقارنة_السوالب', 'OK', 'خ_غير_كاف'],
      difficulty: 5,
    );
  }

  FoundationGeneratedItem _bigExponentBenchmark(
    FoundationGenerationContext context,
  ) {
    final template = _pickTemplate(context, const ['unify', 'neg', 'cancel']);

    if (template == 'unify') {
      return _mkCompareItem(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr: 'قارن بين ${_formatPow(8, 4)} و ${_formatPow(4, 5)}',
        explanationAr: 'بتوحيد الأساس إلى اثنين تكون الأولى أكبر',
        tags: const [
          'OK',
          'خ_مقارنة_السوالب',
          'خ_خلط_الأساس_والأس',
          'خ_غير_كاف',
        ],
        difficulty: 7,
      );
    }

    if (template == 'neg') {
      return _mkCompareItem(
        context: context,
        templateId: template,
        params: const <String, Object?>{},
        promptAr:
            'قارن بين ${_formatPow(-2, 7, parenthesizeBase: true)} و ${_formatPow(-2, 8, parenthesizeBase: true)}',
        explanationAr: 'الثانية موجبة والأولى سالبة',
        tags: const [
          'خ_مقارنة_السوالب',
          'OK',
          'خ_إشارة_خارج_القوس',
          'خ_غير_كاف',
        ],
        difficulty: 7,
      );
    }

    return _mkCompareItem(
      context: context,
      templateId: template,
      params: const <String, Object?>{},
      promptAr:
          'قارن بين ${_formatPow(3, 9)} × ${_formatPow(5, 4)} و ${_formatPow(3, 8)} × ${_formatPow(5, 5)}',
      explanationAr: 'نحذف المشترك ثم نقارن ثلاثة مع خمسة',
      tags: const [
        'خ_مقارنة_السوالب',
        'OK',
        'خ_قاعدة_ab_نفس_الأس',
        'خ_غير_كاف',
      ],
      difficulty: 8,
    );
  }

  FoundationGeneratedItem _mkCompareItem({
    required FoundationGenerationContext context,
    required String templateId,
    required Map<String, Object?> params,
    required String promptAr,
    required String explanationAr,
    required List<String> tags,
    required int difficulty,
  }) {
    return _buildItemWithChoices(
      context: context,
      templateId: templateId,
      params: params,
      promptAr: promptAr,
      explanationAr: explanationAr,
      choices: [
        _Choice(label: _compareChoices[0], tag: tags[0]),
        _Choice(label: _compareChoices[1], tag: tags[1]),
        _Choice(label: _compareChoices[2], tag: tags[2]),
        _Choice(label: _compareChoices[3], tag: tags[3]),
      ],
      difficulty: difficulty,
    );
  }

  String _formatPow(int base, int exp, {bool parenthesizeBase = false}) {
    final b = parenthesizeBase || base < 0
        ? '(${_formatInt(base)})'
        : _formatInt(base);
    return '$b أس ${_formatInt(exp)}';
  }

  String _formatPowVar(int base, {String varName = 'س'}) {
    final b = base < 0 ? '(${_formatInt(base)})' : _formatInt(base);
    return '$b أس $varName';
  }

  String _formatPowVarWithVarExp(String varName, int exp) {
    return '$varName أس ${_formatInt(exp)}';
  }

  String _toArabicDigits(String input) {
    final out = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        out.write(_digits[code - 48]);
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  String _formatInt(int n) {
    final sign = n < 0 ? '−' : '';
    final abs = n.abs();
    final grouped = '$abs'.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '$sign${_toArabicDigits(grouped)}';
  }

  String _formatFrac(int n, int d) {
    final sign = n * d < 0 ? '−' : '';
    return '$sign${_formatInt(n.abs())}⁄${_formatInt(d.abs())}';
  }

  int _pow(int base, int exp) {
    var out = 1;
    for (var i = 0; i < exp; i++) {
      out *= base;
    }
    return out;
  }

  String _pickTemplate(FoundationGenerationContext context, List<String> ids) {
    final i =
        _rngHashInt([
          _engineId,
          context.axisId,
          context.seed,
          context.stepIndex,
          'tpl',
        ]) %
        ids.length;
    return ids[i];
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
    final shuffleRng = _seededRng(context, [templateId, 'shuffle']);
    final unique = _finalizeChoices(choices);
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

  List<_Choice> _finalizeChoices(List<_Choice> raw) {
    final used = <String>{};
    return raw
        .asMap()
        .entries
        .map((entry) {
          final idx = entry.key;
          final c = entry.value;
          var label = c.label;
          var k = 1;
          while (used.contains(label)) {
            label = '${c.label} اختيار ${_formatInt(idx + k)}';
            k += 1;
          }
          used.add(label);
          return _Choice(label: label, tag: c.tag);
        })
        .toList(growable: false);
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

  _SeededRng _seededRng(
    FoundationGenerationContext context, [
    List<Object> suffixParts = const <Object>[],
  ]) {
    final parts = <Object>[
      _engineId,
      context.axisId,
      context.seed,
      context.stepIndex,
    ];
    if (suffixParts.isNotEmpty) {
      parts.addAll(suffixParts);
    }
    return _SeededRng(_rngHashInt(parts));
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

  FoundationGeneratedItem? _tryReplay(FoundationGenerationContext context) {
    if (!shouldUseFoundationReplayForAxis(context.engineId, context.axisId)) {
      return null;
    }
    final key = '${context.axisId}|${context.seed}|${context.stepIndex}';
    final raw = kMaaserExponentsReplayJsonByKey[key];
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
