import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../../../core/text/arabic_math_text.dart';
import '../diagram/foundation_diagram_extract.dart';
import '../domain/foundation_engine_adapter.dart';
import '../domain/foundation_registry.dart';
import 'widgets/parallel_diagram_view.dart';

class FoundationSessionScreen extends ConsumerStatefulWidget {
  const FoundationSessionScreen({
    super.key,
    this.engineId = kPrimaryFoundationEngineId,
    this.axisId,
    this.policy = 'new',
  });

  final String engineId;
  final String? axisId;
  final String policy;

  @override
  ConsumerState<FoundationSessionScreen> createState() =>
      _FoundationSessionScreenState();
}

class _FoundationSessionScreenState
    extends ConsumerState<FoundationSessionScreen> {
  String? _sessionId;
  FoundationGeneratedItem? _item;
  String? _error;
  bool _busy = true;
  int _completed = 0;
  int _target = 0;
  int _attempts = 0;
  int _correct = 0;
  int _accuracy = 0;
  DateTime _itemShownAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      if (!db.isOpen) {
        await db.open();
      }
      final service = ref.read(foundationServiceProvider);
      await service.ensureSeedFoundation();
      final session = widget.axisId != null
          ? await service.startSession(
              engineId: widget.engineId,
              axisId: widget.axisId!,
              targetQuestions: 5,
            )
          : await service.startSessionForPolicy(
              engineId: widget.engineId,
              policy: widget.policy,
              targetQuestions: 5,
            );
      final item = await service.getOrCreateCurrentItem(session.sessionId);
      final progress = await service.getSessionProgress(session.sessionId);
      final summary = await service.getSessionSummary(session.sessionId);

      if (!mounted) return;
      setState(() {
        _sessionId = session.sessionId;
        _item = item;
        _completed = progress.completedQuestions;
        _target = progress.targetQuestions;
        _attempts = summary.attempts;
        _correct = summary.correct;
        _accuracy = summary.accuracyPct;
        _itemShownAt = DateTime.now();
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _busy = false;
      });
    }
  }

  Future<void> _answer(int chosenIndex) async {
    final sessionId = _sessionId;
    if (sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final service = ref.read(foundationServiceProvider);
      final previous = _item;
      final wasCorrect =
          previous != null && chosenIndex == previous.correctIndex;
      final elapsed = DateTime.now().difference(_itemShownAt).inMilliseconds;
      final timeMs = elapsed < 800 ? 800 : elapsed;
      await service.recordAttemptForCurrentItem(
        sessionId: sessionId,
        chosenIndex: chosenIndex,
        timeMs: timeMs,
      );
      final progress = await service.getSessionProgress(sessionId);
      final summary = await service.getSessionSummary(sessionId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(wasCorrect ? 'إجابة صحيحة' : 'إجابة غير صحيحة'),
          duration: const Duration(milliseconds: 900),
        ),
      );
      if (progress.isCompleted) {
        setState(() {
          _completed = progress.completedQuestions;
          _target = progress.targetQuestions;
          _attempts = summary.attempts;
          _correct = summary.correct;
          _accuracy = summary.accuracyPct;
          _item = null;
          _busy = false;
        });
        return;
      }

      final next = await service.getOrCreateCurrentItem(sessionId);
      if (!mounted) return;
      setState(() {
        _completed = progress.completedQuestions;
        _target = progress.targetQuestions;
        _attempts = summary.attempts;
        _correct = summary.correct;
        _accuracy = summary.accuracyPct;
        _item = next;
        _itemShownAt = DateTime.now();
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final diagram = extractFoundationDiagram(item?.params);
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(title: const Text('جلسة تأسيس')),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                tokens.space4,
                tokens.space4,
                tokens.space4,
                tokens.space4,
              ),
              children: <Widget>[
                AppPageContent(
                  maxWidth: 920,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AppSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'التقدم: $_completed / $_target',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            SizedBox(height: tokens.space2),
                            AppProgressBar(
                              value: _target == 0
                                  ? 0
                                  : ((_completed / _target) * 100).round(),
                            ),
                            SizedBox(height: tokens.space2),
                            Text(
                              'المحاولات: $_attempts • الصحيح: $_correct • الدقة: $_accuracy%',
                            ),
                          ],
                        ),
                      ),
                      if (_error != null) ...<Widget>[
                        SizedBox(height: tokens.space3),
                        AppSurfaceCard(
                          backgroundColor: tokens.stateWrongBg,
                          borderColor: tokens.stateWrongFg.withValues(
                            alpha: 0.35,
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(color: tokens.stateWrongFg),
                          ),
                        ),
                      ],
                      SizedBox(height: tokens.space3),
                      if (item == null)
                        AppSurfaceCard(
                          child: Text(
                            'اكتملت الجلسة بنجاح.',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        )
                      else ...<Widget>[
                        AppSurfaceCard(
                          child: ArabicMathText(
                            item.promptAr,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        if (diagram != null) ...<Widget>[
                          SizedBox(height: tokens.space3),
                          AppSurfaceCard(
                            padding: EdgeInsets.all(tokens.space2),
                            child: ParallelDiagramView(
                              spec: diagram.spec,
                              altAr: diagram.altAr ?? 'رسم هندسي',
                            ),
                          ),
                        ],
                        SizedBox(height: tokens.space3),
                        for (var i = 0; i < item.choicesAr.length; i++) ...<
                          Widget
                        >[
                          AppAnswerOption(
                            label: ArabicMathText(
                              item.choicesAr[i],
                              textAlign: TextAlign.center,
                            ),
                            selected: false,
                            onTap: () => _answer(i),
                          ),
                          if (i != item.choicesAr.length - 1)
                            SizedBox(height: tokens.space2),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
