import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../../../core/config/app_constants.dart';
import '../../foundation/domain/foundation_registry.dart';
import '../../foundation/presentation/foundation_session_screen.dart';
import '../application/home_controller.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.onOpenPlannerTab});

  final VoidCallback? onOpenPlannerTab;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _taskActionLoading = false;

  Future<void> _runTodayTaskAction(HomeDashboardState data) async {
    final blockId = data.todayPrimaryTaskBlockId;
    final statusCode = data.todayPrimaryTaskStatusCode;
    if (blockId == null || statusCode == null) return;

    setState(() {
      _taskActionLoading = true;
    });

    var message = 'تعذر تنفيذ مهمة اليوم.';
    try {
      final planner = ref.read(plannerServiceProvider);
      if (statusCode == 'planned') {
        await planner.startBlock(blockId);
        message = 'تم بدء مهمة اليوم.';
      } else if (statusCode == 'in_progress') {
        await planner.completeBlock(blockId);
        message = 'تم إنهاء مهمة اليوم.';
      } else {
        message = 'مهمة اليوم مكتملة بالفعل.';
      }
    } catch (_) {
      // Keep UI stable and show a short user-facing message only.
    }

    await ref.read(homeDashboardProvider.notifier).reload();
    if (!mounted) return;
    setState(() {
      _taskActionLoading = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _todayActionLabel(HomeDashboardState data) {
    final status = data.todayPrimaryTaskStatusCode;
    if (status == 'planned') return 'ابدأ مهمة اليوم';
    if (status == 'in_progress') return 'إنهاء مهمة اليوم';
    if (status == 'done') return 'مهمة اليوم مكتملة';
    return 'لا توجد مهمة اليوم';
  }

  bool _canRunTodayAction(HomeDashboardState data) {
    if (_taskActionLoading) return false;
    if (data.activePlan == null) return false;
    if (_isPlanCompleted(data)) return false;
    if (data.todayPrimaryTaskBlockId == null) return false;
    return data.todayPrimaryTaskStatusCode != 'done';
  }

  String _todayTaskSummary(HomeDashboardState data) {
    final label = (data.todayPrimaryTaskLabel ?? '').trim();
    if (label.isEmpty) return 'لا توجد مهمة محددة اليوم.';
    return label;
  }

  String _todayTaskStatusSummary(HomeDashboardState data) {
    final status = (data.todayPrimaryTaskStatus ?? '').trim();
    if (status.isEmpty) return 'غير متاحة';
    return status;
  }

  Color _todayTaskStatusColor(HomeDashboardState data, ElmonqezTokens tokens) {
    final code = data.todayPrimaryTaskStatusCode;
    if (code == 'in_progress') return tokens.primaryStrong;
    if (code == 'done') return tokens.stateCorrectFg;
    if (code == 'planned') return tokens.text;
    return tokens.muted;
  }

  String _updateStatusSummary(HomeDashboardState data) {
    final meta = data.updatesMeta;
    final decision = data.updateDecision;
    if (!meta.enabled) return 'متوقفة';
    if ((meta.lastDataError ?? '').trim().isNotEmpty) return 'تعذر آخر فحص';
    if (decision.allowed) return 'جاهز للفحص';
    switch (decision.reason) {
      case 'interval_72h':
      case 'already_latest':
        return 'لا يلزم الآن';
      case 'backoff':
        return 'مؤجل مؤقتًا';
      default:
        return 'لا يلزم الآن';
    }
  }

  bool _isPlanCompleted(HomeDashboardState data) {
    final completion = data.planCompletion;
    return completion != null && completion.isCompleted;
  }

  String _planCompletionSummary(HomeDashboardState data) {
    final completion = data.planCompletion;
    if (completion == null) return 'غير متاحة';
    return '${completion.doneBlocks}/${completion.totalBlocks} مهمة مكتملة';
  }

  String _nextPlanCtaLabel(HomeDashboardState data) {
    if (data.lastCompletedPlan != null) return 'ابدأ خطة جديدة';
    return 'أنشئ خطتي الآن';
  }

  List<String> _weeklyPerformanceLines(HomeDashboardState data) {
    final progress = data.planProgress;
    final insights = data.weeklyInsights;
    final goal = data.weeklyGoal;
    if (progress == null && insights == null && goal == null) {
      return const [
        'لا توجد بيانات أداء بعد.',
        'ابدأ تنفيذ خطة يومية ليظهر التقدم الأسبوعي بوضوح.',
      ];
    }
    return [
      'المحاولات هذا الأسبوع: ${progress?.attempts ?? 0}',
      'الدقة: ${progress?.accuracyPct ?? 0}% | الالتزام: ${insights?.compliancePct ?? 0}%',
      'هدف الأسبوع: ${goal?.progressPct ?? 0}%',
    ];
  }

  List<String> _foundationLines(HomeDashboardState data) {
    final foundation = data.foundationState;
    if (foundation == null) {
      return [
        'المحرك: ${data.foundationEngineTitle ?? data.foundationEngineId ?? '-'}',
        'لا توجد بيانات تأسيس بعد.',
        'ابدأ جلسة تأسيس لعرض نسبة الإتقان والمحاور المتقنة.',
      ];
    }
    return [
      'المحرك: ${data.foundationEngineTitle ?? data.foundationEngineId ?? '-'}',
      'الإتقان: ${foundation.masteryScore}%',
      'المحاور المتقنة: ${foundation.axesMastered}/${foundation.axesTotal}',
      'مكتمل: ${foundation.isMastered ? 'نعم' : 'لا'}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final dashboard = ref.watch(homeDashboardProvider);
    final fallbackEngineId = _defaultFoundationEngineId();

    return Scaffold(
      body: dashboard.when(
        data: (data) {
          final tokens = context.tokens;
          return RefreshIndicator(
            onRefresh: () async {
              ref.read(homeDashboardProvider.notifier).reload();
            },
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                AppGradientHero(
                  title: AppConstants.appNameAr,
                  subtitle:
                      'لوحة متابعة يومية مبسطة للمخطط، الأداء الأسبوعي، والتأسيس.',
                  assetPath: 'assets/illustrations/home_hero.png',
                  trailing: IconButton(
                    onPressed: () {
                      ref.read(homeDashboardProvider.notifier).reload();
                    },
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    tooltip: 'تحديث',
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, -tokens.firstCardLift),
                  child: AppPageContent(
                    padding: EdgeInsets.symmetric(horizontal: tokens.space4),
                    child: Column(
                      children: [
                        _InfoCard(
                          title: 'الخطة النشطة',
                          lines: [
                            if (data.activePlan == null) 'لا توجد خطة نشطة',
                            if (data.activePlan == null &&
                                data.lastCompletedPlan != null)
                              'آخر خطة مكتملة: ${data.lastCompletedPlan!.title}',
                            if (data.activePlan != null)
                              'الخطة: ${data.activePlan!.title}',
                            if (data.activePlan != null) ...[
                              'النوع: ${_planModeLabel(data.activePlan!.planMode)} | الحالة: ${_planStateLabel(data.activePlan!.state)}',
                              'مهام اليوم: ${data.todayBlocksCount}',
                              if (_isPlanCompleted(data))
                                'حالة الخطة: مكتملة بالكامل (${_planCompletionSummary(data)})',
                            ],
                            'حالة التحديث: ${_updateStatusSummary(data)}',
                          ],
                          footer: data.activePlan == null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      data.lastCompletedPlan != null
                                          ? 'أنهيت خطتك السابقة بنجاح. ابدأ خطة جديدة للاستمرار.'
                                          : 'ابدأ بقيّمني ثم أنشئ الخطة تلقائيًا، أو أنشئها الآن يدويًا.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: tokens.muted),
                                    ),
                                    SizedBox(height: tokens.space2),
                                    FilledButton(
                                      onPressed: widget.onOpenPlannerTab,
                                      child: Text(_nextPlanCtaLabel(data)),
                                    ),
                                  ],
                                )
                              : _isPlanCompleted(data)
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: tokens.stateCorrectBg,
                                        borderRadius: BorderRadius.circular(
                                          tokens.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: tokens.stateCorrectFg
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Text(
                                        'اكتملت خطتك الحالية. أحسنت! يمكنك بدء خطة جديدة الآن.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: tokens.stateCorrectFg,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    SizedBox(height: tokens.space2),
                                    FilledButton(
                                      onPressed: widget.onOpenPlannerTab,
                                      child: const Text('ابدأ خطة جديدة'),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: tokens.surface2,
                                        borderRadius: BorderRadius.circular(
                                          tokens.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: tokens.border,
                                        ),
                                      ),
                                      child: Text(
                                        'ما الذي أفعله الآن؟ ${_todayTaskSummary(data)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    SizedBox(height: tokens.space2),
                                    Text(
                                      'حالة المهمة: ${_todayTaskStatusSummary(data)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: _todayTaskStatusColor(
                                              data,
                                              tokens,
                                            ),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    SizedBox(height: tokens.space2),
                                    FilledButton(
                                      onPressed: _canRunTodayAction(data)
                                          ? () => _runTodayTaskAction(data)
                                          : null,
                                      child: Text(_todayActionLabel(data)),
                                    ),
                                  ],
                                ),
                        ),
                        SizedBox(height: tokens.space3),
                        _InfoCard(
                          title: 'الأداء الأسبوعي',
                          lines: _weeklyPerformanceLines(data),
                          progressValue: data.weeklyGoal?.progressPct ?? 0,
                        ),
                        SizedBox(height: tokens.space3),
                        _InfoCard(
                          title: 'التأسيس',
                          lines: _foundationLines(data),
                          progressValue: data.foundationState?.masteryScore,
                        ),
                        SizedBox(height: tokens.space3),
                        AppSurfaceCard(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => FoundationSessionScreen(
                                        engineId:
                                            data.foundationEngineId ??
                                            fallbackEngineId,
                                        policy: 'new',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('جلسة تأسيس جديدة'),
                              ),
                              FilledButton.tonal(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => FoundationSessionScreen(
                                        engineId:
                                            data.foundationEngineId ??
                                            fallbackEngineId,
                                        policy: 'review',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('جلسة مراجعة'),
                              ),
                              FilledButton.tonal(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => FoundationSessionScreen(
                                        engineId:
                                            data.foundationEngineId ??
                                            fallbackEngineId,
                                        policy: 'hard',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('جلسة تركيز الصعب'),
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
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('تعذّر تحميل لوحة البداية'),
                const SizedBox(height: 8),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    ref.read(homeDashboardProvider.notifier).reload();
                  },
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _defaultFoundationEngineId() {
  final engines = getAllFoundationEngines();
  if (engines.isNotEmpty) return engines.first.engineId;
  return kPrimaryFoundationEngineId;
}

String _planModeLabel(String mode) {
  switch (mode) {
    case 'axis_learning':
      return 'تعلم المحاور';
    case 'bank_training':
      return 'تدريب بنكي';
    default:
      return mode;
  }
}

String _planStateLabel(String state) {
  switch (state) {
    case 'active':
      return 'نشطة';
    case 'archived':
      return 'مؤرشفة';
    default:
      return 'غير محددة';
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.lines,
    this.progressValue,
    this.footer,
  });

  final String title;
  final List<String> lines;
  final int? progressValue;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: tokens.space2),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line, style: Theme.of(context).textTheme.bodyMedium),
            ),
          if (progressValue != null) ...[
            SizedBox(height: tokens.space2),
            AppProgressBar(value: progressValue!),
            const SizedBox(height: 6),
            Text(
              'التقدم: ${progressValue!.clamp(0, 100)}%',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
          ],
          if (footer != null) ...[SizedBox(height: tokens.space2), footer!],
        ],
      ),
    );
  }
}
