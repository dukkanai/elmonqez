import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../../../core/text/arabic_math_text.dart';
import '../domain/bank_exam_models.dart';

class BankTabScreen extends ConsumerStatefulWidget {
  const BankTabScreen({super.key});

  @override
  ConsumerState<BankTabScreen> createState() => _BankTabScreenState();
}

class _BankTabScreenState extends ConsumerState<BankTabScreen> {
  bool _loading = true;
  String? _error;
  BankExamSessionLite? _session;
  BankExamQuestionLite? _currentQuestion;
  BankExamReportLite? _report;
  List<BankExamSessionLite> _paused = const <BankExamSessionLite>[];
  String _selectedMode = BankExamModes.skillsAll;
  String _selectedSkillKey = kBankSkills.first.key;
  int? _selectedChoice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      if (!db.isOpen) await db.open();
      final service = ref.read(bankExamServiceProvider);
      final active = await service.getActiveSession();
      final current = active == null
          ? null
          : await service.getCurrentQuestion(active.sessionId);
      final paused = await service.listPausedSessions();
      final report = active == null
          ? await service.getLatestCompletedReport()
          : await service.getReport(active.sessionId);
      if (!mounted) return;
      setState(() {
        _session = active;
        _currentQuestion = current;
        _paused = paused;
        _report = report;
        _selectedChoice = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل بيانات البنك الآن. حاول مرة أخرى.';
        _loading = false;
      });
    }
  }

  Future<void> _startSelectedMode() async {
    setState(() => _loading = true);
    try {
      final service = ref.read(bankExamServiceProvider);
      await service.startSession(
        mode: _selectedMode,
        skillKey: _selectedMode == BankExamModes.skillSingle
            ? _selectedSkillKey
            : null,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم بدء اختبار البنك بنجاح.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _resume(String sessionId) async {
    setState(() => _loading = true);
    try {
      final service = ref.read(bankExamServiceProvider);
      await service.resumeSession(sessionId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم استئناف الجلسة المحفوظة.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _pauseCurrent() async {
    final session = _session;
    if (session == null) return;
    setState(() => _loading = true);
    try {
      await ref.read(bankExamServiceProvider).pauseSession(session.sessionId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ التقدم ويمكنك المتابعة لاحقًا.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _completeCurrent() async {
    final session = _session;
    if (session == null) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(bankExamServiceProvider)
          .completeSession(session.sessionId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إنهاء الاختبار وإعداد التقرير.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _submitAnswer() async {
    final session = _session;
    final selected = _selectedChoice;
    if (session == null || selected == null) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(bankExamServiceProvider)
          .submitAnswer(sessionId: session.sessionId, chosenIndex: selected);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final session = _session;
    final question = _currentQuestion;

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const AppGradientHero(
          title: 'البنك',
          subtitle: 'اختبارات مهارية جاهزة مع حفظ التقدم وتقرير واضح.',
          assetPath: 'assets/illustrations/home_hero.png',
          height: 165,
        ),
        Transform.translate(
          offset: Offset(0, -tokens.firstCardLift),
          child: AppPageContent(
            padding: EdgeInsets.symmetric(horizontal: tokens.space4),
            child: Column(
              children: <Widget>[
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'بنك الأسئلة',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      SizedBox(height: tokens.space2),
                      Text(
                        'اختر نوع الاختبار ثم ابدأ مباشرة. يمكنك الخروج والعودة دون فقدان التقدم.',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  AppSurfaceCard(
                    backgroundColor: tokens.stateWrongBg,
                    borderColor: tokens.stateWrongFg.withValues(alpha: 0.35),
                    child: Text(
                      _error!,
                      style: TextStyle(color: tokens.stateWrongFg),
                    ),
                  ),
                ],
                SizedBox(height: tokens.space3),
                if (session != null) ...<Widget>[
                  _sessionStatusCard(context, session),
                  SizedBox(height: tokens.space3),
                  if (question != null) _questionCard(context, session, question),
                ],
                if (session == null) ...<Widget>[
                  _modeSelectorCard(context),
                ],
                if (_paused.isNotEmpty) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  _pausedSessionsCard(context),
                ],
                if (_report != null) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  _reportCard(context, _report!),
                ],
                if (session != null) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  _modeSelectorCard(context),
                ],
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('تحديث'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: tokens.space4),
      ],
    );
  }

  Widget _modeSelectorCard(BuildContext context) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'ابدأ اختبارًا جديدًا',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: tokens.space2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                label: const Text('شامل المهارات'),
                selected: _selectedMode == BankExamModes.skillsAll,
                onSelected: (_) {
                  setState(() {
                    _selectedMode = BankExamModes.skillsAll;
                  });
                },
              ),
              ChoiceChip(
                label: const Text('مهارة واحدة'),
                selected: _selectedMode == BankExamModes.skillSingle,
                onSelected: (_) {
                  setState(() {
                    _selectedMode = BankExamModes.skillSingle;
                  });
                },
              ),
              ChoiceChip(
                label: const Text('تسريبات'),
                selected: _selectedMode == BankExamModes.leaks,
                onSelected: (_) {
                  setState(() {
                    _selectedMode = BankExamModes.leaks;
                  });
                },
              ),
            ],
          ),
          if (_selectedMode == BankExamModes.skillSingle) ...<Widget>[
            SizedBox(height: tokens.space2),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final skill in kBankSkills)
                  FilterChip(
                    label: Text(skill.labelAr),
                    selected: _selectedSkillKey == skill.key,
                    onSelected: (_) {
                      setState(() {
                        _selectedSkillKey = skill.key;
                      });
                    },
                  ),
              ],
            ),
          ],
          SizedBox(height: tokens.space2),
          FilledButton(
            onPressed: _startSelectedMode,
            child: Text(_startButtonLabel()),
          ),
        ],
      ),
    );
  }

  Widget _pausedSessionsCard(BuildContext context) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('جلسات محفوظة', style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: tokens.space2),
          for (final session in _paused) ...<Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.surface2,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_sessionModeLabel(session.mode, session.skillKey)),
                  SizedBox(height: tokens.space1),
                  Text(
                    'التقدم: ${session.answeredCount} من ${session.totalQuestions}',
                  ),
                  SizedBox(height: tokens.space1),
                  Text(
                    'آخر تحديث: ${_formatDateTimeLabel(session.updatedAt)}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: tokens.muted),
                  ),
                  SizedBox(height: tokens.space1),
                  OutlinedButton(
                    onPressed: () => _resume(session.sessionId),
                    child: const Text('استئناف'),
                  ),
                ],
              ),
            ),
            SizedBox(height: tokens.space2),
          ],
        ],
      ),
    );
  }

  Widget _sessionStatusCard(BuildContext context, BankExamSessionLite session) {
    final tokens = context.tokens;
    final pct = session.totalQuestions <= 0
        ? 0
        : ((session.answeredCount / session.totalQuestions) * 100).round();
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('حالة الجلسة', style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: tokens.space2),
          Text(
            'نوع الاختبار: ${_sessionModeLabel(session.mode, session.skillKey)}',
          ),
          Text('التقدم: ${session.answeredCount} من ${session.totalQuestions}'),
          SizedBox(height: tokens.space2),
          AppProgressBar(value: pct),
          SizedBox(height: tokens.space2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton(
                onPressed: _pauseCurrent,
                child: const Text('حفظ وخروج'),
              ),
              FilledButton.tonal(
                onPressed: _completeCurrent,
                child: const Text('إنهاء الآن'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _questionCard(
    BuildContext context,
    BankExamSessionLite session,
    BankExamQuestionLite question,
  ) {
    final tokens = context.tokens;
    final progress = session.currentIndex + 1;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'السؤال $progress من ${session.totalQuestions}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: tokens.space2),
          Text(
            'المهارة: ${_skillLabel(question.skillKey)} • صعوبة: ${question.difficultyLevel}/5',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.muted),
          ),
          SizedBox(height: tokens.space2),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(tokens.space2),
            decoration: BoxDecoration(
              color: tokens.surface2,
              borderRadius: BorderRadius.circular(tokens.radiusMd),
              border: Border.all(color: tokens.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tokens.radiusMd),
              child: Image.asset(
                question.imageAssetPath,
                height: 220,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    color: tokens.surface2,
                    child: const Text('تعذر عرض صورة السؤال.'),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: tokens.space3),
          Column(
            children: <Widget>[
              for (var i = 0; i < question.choices.length; i++) ...<Widget>[
                AppAnswerOption(
                  label: ArabicMathText(
                    question.choices[i],
                    textAlign: TextAlign.center,
                  ),
                  selected: _selectedChoice == i,
                  onTap: () {
                    setState(() {
                      _selectedChoice = i;
                    });
                  },
                ),
                if (i != question.choices.length - 1)
                  SizedBox(height: tokens.space2),
              ],
            ],
          ),
          SizedBox(height: tokens.space3),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _selectedChoice == null ? null : _submitAnswer,
              child: const Text('تأكيد الإجابة'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportCard(BuildContext context, BankExamReportLite report) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'التقرير النهائي',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: tokens.space2),
          Text('نوع الاختبار: ${report.skillLabel}'),
          Text('عدد الأسئلة: ${report.totalQuestions}'),
          Text('تمت الإجابة على: ${report.answeredQuestions}'),
          Text('إجابات صحيحة: ${report.correctAnswers}'),
          Text('نسبة الأداء: ${report.accuracyPct}%'),
          Text('مستوى الطالب في البنك: ${report.bankLevel}'),
          Text('نسبة التقدم: ${report.progressPct}%'),
          Text('إتقان البنك العام: ${report.masteryScore}%'),
          SizedBox(height: tokens.space2),
          AppProgressBar(value: report.accuracyPct),
          SizedBox(height: tokens.space2),
          _statusLine(
            context,
            title: 'مهارات متقنة',
            keys: report.masteredSkills,
            bg: tokens.stateCorrectBg,
            fg: tokens.stateCorrectFg,
          ),
          _statusLine(
            context,
            title: 'مهارات تحتاج تقوية',
            keys: report.hardSkills,
            bg: tokens.primarySoft,
            fg: tokens.primaryStrong,
          ),
          _statusLine(
            context,
            title: 'مهارات ضعيفة',
            keys: report.weakSkills,
            bg: tokens.stateWrongBg,
            fg: tokens.stateWrongFg,
          ),
          _statusLine(
            context,
            title: 'مهارات بياناتها غير كافية',
            keys: report.insufficientSkills,
            bg: tokens.surface2,
            fg: tokens.muted,
          ),
          SizedBox(height: tokens.space2),
          Text('أداء المهارات', style: Theme.of(context).textTheme.titleSmall),
          SizedBox(height: tokens.space1),
          for (final row in report.skillBreakdown) ...<Widget>[
            Text(
              '${row['skill_label']}: ${row['correct']}/${row['attempts']} (${row['accuracy_pct']}%)',
            ),
          ],
          SizedBox(height: tokens.space2),
          Text('الأداء حسب الصعوبة', style: Theme.of(context).textTheme.titleSmall),
          SizedBox(height: tokens.space1),
          for (final row in report.difficultyBreakdown) ...<Widget>[
            Text(
              'صعوبة ${row['difficulty_level']}: ${row['correct']}/${row['attempts']} (${row['accuracy_pct']}%)',
            ),
          ],
          SizedBox(height: tokens.space2),
          Text(
            _nextActionLine(report),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.primaryStrong),
          ),
        ],
      ),
    );
  }

  Widget _statusLine(
    BuildContext context, {
    required String title,
    required List<String> keys,
    required Color bg,
    required Color fg,
  }) {
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('$title: ${keys.length}'),
          SizedBox(height: tokens.space1),
          if (keys.isEmpty)
            Text(
              'لا توجد مهارات ضمن هذه الحالة.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
          if (keys.isNotEmpty)
            Wrap(
              spacing: tokens.space1,
              runSpacing: tokens.space1,
              children: <Widget>[
                for (final key in keys)
                  Chip(
                    label: Text(_skillLabel(key)),
                    backgroundColor: bg,
                    side: BorderSide(color: Colors.transparent),
                    labelStyle: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: fg),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  String _sessionModeLabel(String mode, String? skillKey) {
    switch (mode) {
      case BankExamModes.skillsAll:
        return 'اختبار شامل للمهارات';
      case BankExamModes.skillSingle:
        return 'اختبار مهارة: ${_skillLabel(skillKey)}';
      case BankExamModes.leaks:
        return 'اختبار التسريبات';
      default:
        return 'اختبار بنك';
    }
  }

  String _skillLabel(String? key) {
    for (final skill in kBankSkills) {
      if (skill.key == key) return skill.labelAr;
    }
    return 'غير محددة';
  }

  String _startButtonLabel() {
    if (_selectedMode == BankExamModes.skillSingle) {
      return 'ابدأ اختبار ${_skillLabel(_selectedSkillKey)}';
    }
    if (_selectedMode == BankExamModes.leaks) return 'ابدأ اختبار التسريبات';
    return 'ابدأ الاختبار الشامل';
  }

  String _nextActionLine(BankExamReportLite report) {
    if (report.weakSkills.isNotEmpty) {
      return 'ماذا أفعل الآن؟ ابدأ أولًا بالمهارات الضعيفة لأنها أولوية التحسين.';
    }
    if (report.hardSkills.isNotEmpty) {
      return 'ماذا أفعل الآن؟ درّب المهارات التي تحتاج تقوية ثم أعد الاختبار.';
    }
    if (report.insufficientSkills.isNotEmpty) {
      return 'ماذا أفعل الآن؟ أكمِل محاولات إضافية حتى تصبح البيانات كافية للحكم.';
    }
    return 'ماذا أفعل الآن؟ مستواك جيد، حافظ عليه بمراجعة قصيرة منتظمة.';
  }

  String _formatDateTimeLabel(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }
}
