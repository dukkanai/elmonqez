import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../core/text/arabic_math_text.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../domain/qayemni_models.dart';

class QayemniTabScreen extends ConsumerStatefulWidget {
  const QayemniTabScreen({super.key});

  @override
  ConsumerState<QayemniTabScreen> createState() => _QayemniTabScreenState();
}

class _QayemniTabScreenState extends ConsumerState<QayemniTabScreen> {
  bool _loading = true;
  String? _error;
  QayemniSessionLite? _session;
  QayemniQuestionLite? _currentQuestion;
  QayemniReportLite? _report;
  Map<String, String> _axisLabelsByKey = const <String, String>{};
  int? _selectedChoice;
  DateTime? _questionShownAt;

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
      final service = ref.read(qayemniServiceProvider);
      final axisLabelsByKey = await service.getAxisDisplayNames();
      final activeSession = await service.getActiveSession();
      QayemniSessionLite? session = activeSession;
      QayemniQuestionLite? question;
      QayemniReportLite? report;
      if (session != null) {
        question = await service.getCurrentQuestion(session.sessionId);
      } else {
        session = await service.getLatestCompletedSession();
        if (session != null) {
          report = await service.getReport(session.sessionId);
        }
        report ??= await service.getLatestReport();
      }
      if (!mounted) return;
      setState(() {
        _session = session;
        _currentQuestion = question;
        _report = report;
        _axisLabelsByKey = axisLabelsByKey;
        _selectedChoice = null;
        _questionShownAt = question == null ? null : DateTime.now();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _startQayemni() async {
    setState(() {
      _loading = true;
      _report = null;
      _error = null;
    });
    try {
      final service = ref.read(qayemniServiceProvider);
      final session = await service.startSession();
      final question = await service.getCurrentQuestion(session.sessionId);
      final axisLabelsByKey = await service.getAxisDisplayNames();
      if (!mounted) return;
      setState(() {
        _session = session;
        _currentQuestion = question;
        _axisLabelsByKey = axisLabelsByKey;
        _selectedChoice = null;
        _questionShownAt = question == null ? null : DateTime.now();
        _loading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم بدء جلسة قيمني')));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _submitCurrentAnswer() async {
    final session = _session;
    final question = _currentQuestion;
    final selected = _selectedChoice;
    if (session == null || question == null || selected == null) return;
    final shownAt = _questionShownAt ?? DateTime.now();
    final elapsedMs = DateTime.now().difference(shownAt).inMilliseconds;
    final safeElapsedMs = elapsedMs.clamp(250, 120000).toInt();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(qayemniServiceProvider);
      final result = await service.recordAnswer(
        sessionId: session.sessionId,
        chosenIndex: selected,
        timeMs: safeElapsedMs,
      );
      final nextQuestion = result.finished
          ? null
          : await service.getCurrentQuestion(session.sessionId);
      QayemniReportLite? report = _report;
      if (result.finished) {
        report =
            await service.getReport(session.sessionId) ??
            await service.buildReport(session.sessionId);
      }
      if (!mounted) return;
      setState(() {
        _session = result.session;
        _currentQuestion = nextQuestion;
        _report = report;
        _selectedChoice = null;
        _questionShownAt = nextQuestion == null ? null : DateTime.now();
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.finished
                ? 'اكتملت جلسة قيمني وتم بناء التقرير'
                : 'تم تسجيل الإجابة والانتقال للسؤال التالي',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  bool _hasActiveQuestionSession() {
    return _session != null &&
        _session!.status == 'active' &&
        _currentQuestion != null;
  }

  String _primaryActionLabel() {
    if (_hasActiveQuestionSession()) return 'استئناف الجلسة';
    if (_session?.status == 'completed' || _report != null) {
      return 'ابدأ جلسة جديدة';
    }
    return 'ابدأ قيّمني';
  }

  Future<void> _runPrimaryAction() async {
    if (_hasActiveQuestionSession()) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم استئناف الجلسة الحالية.')),
      );
      return;
    }
    await _startQayemni();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final tokens = context.tokens;
    final progressText = _progressText(_session);
    final progressPct = _progressPct(_session);
    final reportTotal = _reportTotal(_report);
    final reportSummary = _reportSummary(_report);
    final minAttemptsForClassification =
        reportSummary['min_attempts_for_classification'] ?? 2;

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const AppGradientHero(
          title: 'قيمني',
          subtitle: 'تقييم تكيّفي للمحاور بدون زمن وبدون تقسيم أقسام.',
          assetPath: 'assets/illustrations/qayemni_hero.png',
          height: 165,
        ),
        Transform.translate(
          offset: Offset(0, -tokens.firstCardLift),
          child: AppPageContent(
            padding: EdgeInsets.symmetric(horizontal: tokens.space4),
            child: Column(
              children: <Widget>[
                if (_error != null) ...<Widget>[
                  AppSurfaceCard(
                    backgroundColor: tokens.stateWrongBg,
                    borderColor: tokens.stateWrongFg.withValues(alpha: 0.35),
                    child: Text(
                      _error!,
                      style: TextStyle(color: tokens.stateWrongFg),
                    ),
                  ),
                  SizedBox(height: tokens.space3),
                ],
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'حالة جلسة قيمني',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      Text('حالة الجلسة: ${_sessionStatusLabel(_session)}'),
                      Text('التقدم: $progressText'),
                      Text('نوع الجلسة: ${_sessionModeLabel(_session)}'),
                      SizedBox(height: tokens.space2),
                      AppProgressBar(value: progressPct),
                      const SizedBox(height: 6),
                      Text(
                        'نسبة إنجاز الجلسة: $progressPct%',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton(
                        onPressed: _runPrimaryAction,
                        child: Text(_primaryActionLabel()),
                      ),
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('تحديث'),
                      ),
                    ],
                  ),
                ),
                if (_currentQuestion != null) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'المحور: ${_prettyAxis(_currentQuestion!.engineId, _currentQuestion!.axisId)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SizedBox(height: tokens.space2),
                        ArabicMathText(_currentQuestion!.prompt),
                        SizedBox(height: tokens.space3),
                        Column(
                          children: <Widget>[
                            for (
                              var i = 0;
                              i < _currentQuestion!.choices.length;
                              i++
                            ) ...<Widget>[
                              AppAnswerOption(
                                label: ArabicMathText(
                                  _currentQuestion!.choices[i],
                                  textAlign: TextAlign.center,
                                ),
                                selected: _selectedChoice == i,
                                onTap: () {
                                  setState(() {
                                    _selectedChoice = i;
                                  });
                                },
                              ),
                              if (i != _currentQuestion!.choices.length - 1)
                                SizedBox(height: tokens.space2),
                            ],
                          ],
                        ),
                        SizedBox(height: tokens.space3),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _selectedChoice == null
                                ? null
                                : _submitCurrentAnswer,
                            child: const Text('تأكيد الإجابة'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_report != null) ...<Widget>[
                  SizedBox(height: tokens.space3),
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'التقرير النهائي (مبسط وواضح)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SizedBox(height: tokens.space2),
                        ..._reportOverviewWidgets(context, _report!),
                        SizedBox(height: tokens.space2),
                        _reportRow(
                          context,
                          title: 'محاور متقنة (نقطة قوة)',
                          count: _report!.masteredAxes.length,
                          total: reportTotal,
                        ),
                        _statusActionCard(
                          context,
                          title: 'تفسير الحالة',
                          explanation:
                              'هذه المحاور أداءك فيها مستقر وجيد في هذه الجلسة.',
                          action:
                              'حافظ عليها بمراجعة قصيرة حتى لا تنخفض مستواك فيها.',
                          backgroundColor: tokens.stateCorrectBg,
                          actionColor: tokens.stateCorrectFg,
                        ),
                        _axisChipList(
                          context,
                          axes: _report!.masteredAxes,
                          emptyText: 'لا توجد محاور متقنة في هذه الجلسة.',
                          backgroundColor: tokens.stateCorrectBg,
                          textColor: tokens.stateCorrectFg,
                        ),
                        _reportRow(
                          context,
                          title: 'محاور تحتاج تقوية',
                          count: _report!.hardAxes.length,
                          total: reportTotal,
                        ),
                        _statusActionCard(
                          context,
                          title: 'تفسير الحالة',
                          explanation:
                              'أنت قريب من الإتقان هنا، لكن تحتاج تثبيت المهارة أكثر.',
                          action:
                              'نفّذ تدريبًا متدرجًا قصيرًا ثم أعد قيّمني للتأكد من التحسن.',
                          backgroundColor: tokens.primarySoft,
                          actionColor: tokens.primaryStrong,
                        ),
                        _axisChipList(
                          context,
                          axes: _report!.hardAxes,
                          emptyText: 'لا توجد محاور صعبة في هذه الجلسة.',
                          backgroundColor: tokens.primarySoft,
                          textColor: tokens.primaryStrong,
                        ),
                        _reportRow(
                          context,
                          title: 'محاور ضعيفة (أولوية عاجلة)',
                          count: _report!.weakAxes.length,
                          total: reportTotal,
                        ),
                        _statusActionCard(
                          context,
                          title: 'تفسير الحالة',
                          explanation:
                              'هذه المحاور هي الأضعف الآن وتؤثر مباشرة على نتيجتك.',
                          action:
                              'ابدأ بها أولًا في الخطة القادمة قبل أي محور آخر.',
                          backgroundColor: tokens.stateWrongBg,
                          actionColor: tokens.stateWrongFg,
                        ),
                        _axisChipList(
                          context,
                          axes: _report!.weakAxes,
                          emptyText: 'لا توجد محاور ضعيفة في هذه الجلسة.',
                          backgroundColor: tokens.stateWrongBg,
                          textColor: tokens.stateWrongFg,
                        ),
                        _reportRow(
                          context,
                          title: 'محاور بياناتها غير كافية للحكم',
                          count: _report!.insufficientAxes.length,
                          total: reportTotal,
                        ),
                        _statusActionCard(
                          context,
                          title: 'تفسير الحالة',
                          explanation:
                              'هذه المحاور ليست ضعيفة بالضرورة؛ البيانات الحالية قليلة للحكم.',
                          action:
                              'أضف محاولات أكثر حتى يصل كل محور إلى $minAttemptsForClassification محاولات على الأقل.',
                          backgroundColor: tokens.surface2,
                          actionColor: tokens.muted,
                        ),
                        _axisChipList(
                          context,
                          axes: _report!.insufficientAxes,
                          emptyText: 'لا توجد محاور ضمن بيانات غير كافية.',
                          backgroundColor: tokens.surface2,
                          textColor: tokens.muted,
                          labelPrefix: 'بيانات غير كافية',
                        ),
                        SizedBox(height: tokens.space2),
                        Text(
                          'محاور الحكم الواضح: ${reportSummary['decisive_axes'] ?? 0}',
                        ),
                        Text(
                          'محاور بيانات غير كافية: ${reportSummary['insufficient_axes'] ?? _report!.insufficientAxes.length}',
                        ),
                        Text(
                          'عدد الإجابات المسجّلة: ${reportSummary['total_attempts'] ?? 0}',
                        ),
                        Text(
                          'نسبة الإجابات الصحيحة: ${reportSummary['accuracy_pct'] ?? 0}%',
                        ),
                        Text(
                          'عدد المحاور التي تم تقييمها: ${reportSummary['total_axes'] ?? reportTotal}',
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: tokens.space4),
      ],
    );
  }

  Widget _reportRow(
    BuildContext context, {
    required String title,
    required int count,
    required int total,
  }) {
    final pct = total <= 0 ? 0 : ((count / total) * 100).round();
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('$title: $count'),
          const SizedBox(height: 4),
          AppProgressBar(value: pct),
        ],
      ),
    );
  }

  Widget _axisChipList(
    BuildContext context, {
    required List<String> axes,
    required String emptyText,
    required Color backgroundColor,
    required Color textColor,
    String? labelPrefix,
  }) {
    final tokens = context.tokens;
    if (axes.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: tokens.space2),
        child: Text(
          emptyText,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.muted),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.space2),
      child: Wrap(
        spacing: tokens.space1,
        runSpacing: tokens.space1,
        children: <Widget>[
          for (final axisKey in axes)
            Chip(
              label: Text(
                labelPrefix == null
                    ? _prettyAxisKey(axisKey)
                    : '$labelPrefix: ${_prettyAxisKey(axisKey)}',
              ),
              backgroundColor: backgroundColor,
              side: BorderSide(color: Colors.transparent),
              labelStyle: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: textColor),
            ),
        ],
      ),
    );
  }

  Widget _statusActionCard(
    BuildContext context, {
    required String title,
    required String explanation,
    required String action,
    required Color backgroundColor,
    required Color actionColor,
  }) {
    final tokens = context.tokens;
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: tokens.space2),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          SizedBox(height: tokens.space1),
          Text(explanation),
          SizedBox(height: tokens.space1),
          Text(
            'ماذا أفعل الآن؟ $action',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: actionColor),
          ),
        ],
      ),
    );
  }

  int _reportTotal(QayemniReportLite? report) {
    if (report == null) return 0;
    return report.masteredAxes.length +
        report.hardAxes.length +
        report.weakAxes.length +
        report.insufficientAxes.length;
  }

  String _prettyAxis(String engineId, String axisId) {
    final key = '$engineId::$axisId';
    final label = _axisLabelsByKey[key];
    if (label != null && label.trim().isNotEmpty) {
      return label;
    }
    return '$engineId / $axisId';
  }

  String _prettyAxisKey(String key) {
    final parts = key.split('::');
    if (parts.length != 2) return key;
    return _prettyAxis(parts[0], parts[1]);
  }

  String _progressText(QayemniSessionLite? session) {
    if (session == null) return 'لم تبدأ الجلسة بعد';
    final total = session.totalItemsPlanned;
    if (total <= 0) return 'لا توجد أسئلة مخططة';
    final current = (session.currentItemIndex + 1).clamp(1, total);
    return 'السؤال $current من $total';
  }

  int _progressPct(QayemniSessionLite? session) {
    if (session == null || session.totalItemsPlanned <= 0) return 0;
    final total = session.totalItemsPlanned;
    final current = (session.currentItemIndex + 1).clamp(1, total);
    return ((current / total) * 100).round().clamp(0, 100).toInt();
  }

  Map<String, int> _reportSummary(QayemniReportLite? report) {
    if (report == null) return const <String, int>{};
    try {
      final parsed = jsonDecode(report.summaryJson);
      if (parsed is! Map<String, dynamic>) return const <String, int>{};
      return <String, int>{
        'total_axes': _asInt(parsed['total_axes']),
        'total_attempts': _asInt(parsed['total_attempts']),
        'accuracy_pct': _asInt(parsed['accuracy_pct']),
        'decisive_axes': _asInt(parsed['decisive_axes']),
        'insufficient_axes': _asInt(parsed['insufficient_axes']),
        'min_attempts_for_classification': _asInt(
          parsed['min_attempts_for_classification'],
        ),
      };
    } catch (_) {
      return const <String, int>{};
    }
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  String _sessionStatusLabel(QayemniSessionLite? session) {
    if (session == null) return 'لا توجد جلسة حالية';
    switch (session.status) {
      case 'active':
        return 'جارية';
      case 'completed':
        return 'مكتملة';
      default:
        return 'غير معروفة';
    }
  }

  String _sessionModeLabel(QayemniSessionLite? session) {
    if (session == null) return 'غير محدد';
    switch (session.mode) {
      case 'initial':
        return 'تقييم أولي';
      case 'followup':
        return 'متابعة وتأكيد';
      default:
        return 'غير محدد';
    }
  }

  List<Widget> _reportOverviewWidgets(
    BuildContext context,
    QayemniReportLite report,
  ) {
    final tokens = context.tokens;
    final strength = report.masteredAxes.isEmpty
        ? 'لا توجد نقاط قوة واضحة بعد في هذه الجلسة.'
        : 'نقطة القوة الأوضح لديك: ${_prettyAxisKey(report.masteredAxes.first)}.';
    final priorityAxis = report.weakAxes.isNotEmpty
        ? _prettyAxisKey(report.weakAxes.first)
        : report.hardAxes.isNotEmpty
        ? _prettyAxisKey(report.hardAxes.first)
        : null;
    final priority = priorityAxis == null
        ? 'لا توجد أولوية عاجلة الآن، استمر على نفس المستوى.'
        : 'أول أولوية للتحسين الآن: $priorityAxis.';
    final attemptsMore = report.insufficientAxes.length;
    final summary = _reportSummary(report);
    final minAttempts = summary['min_attempts_for_classification'] ?? 2;
    final insufficientLine = attemptsMore == 0
        ? 'كل المحاور لديها بيانات كافية للحكم.'
        : 'هناك $attemptsMore محور لا نعتبره ضعيفًا بعد؛ يحتاج $minAttempts محاولات على الأقل للحكم.';

    return <Widget>[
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
            Text(strength),
            SizedBox(height: tokens.space1),
            Text(priority),
            SizedBox(height: tokens.space1),
            Text(insufficientLine),
            SizedBox(height: tokens.space1),
            Text(
              'توضيح سريع: "ضعيف" يعني حاجة واضحة للتقوية الآن، أما "بيانات غير كافية" فتعني أننا نحتاج محاولات أكثر قبل أي حكم.',
            ),
          ],
        ),
      ),
    ];
  }
}
