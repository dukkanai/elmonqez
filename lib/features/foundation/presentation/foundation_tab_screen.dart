import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/app_providers.dart';
import '../../../app/theme/elmonqez_tokens.dart';
import '../../../app/ui/app_primitives.dart';
import '../domain/foundation_registry.dart';
import 'foundation_session_screen.dart';

class FoundationTabScreen extends ConsumerStatefulWidget {
  const FoundationTabScreen({super.key});

  @override
  ConsumerState<FoundationTabScreen> createState() =>
      _FoundationTabScreenState();
}

class _FoundationTabScreenState extends ConsumerState<FoundationTabScreen> {
  bool _loading = true;
  String? _error;
  late final List<FoundationEngineMeta> _engines;
  late String _engineId;
  String? _axisId;
  int _mastery = 0;
  int _axesMastered = 0;
  int _axesTotal = 0;

  @override
  void initState() {
    super.initState();
    _engines = getAllFoundationEngines();
    _engineId = _engines.first.engineId;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = ref.read(appDatabaseProvider);
      if (!db.isOpen) {
        await db.open();
      }
      final service = ref.read(foundationServiceProvider);
      await service.ensureSeedFoundation();
      final state = await service.getEngineState(_engineId);
      if (!mounted) return;
      setState(() {
        _mastery = state?.masteryScore ?? 0;
        _axesMastered = state?.axesMastered ?? 0;
        _axesTotal = state?.axesTotal ?? 0;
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

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const AppGradientHero(
          title: 'التأسيس الكمي',
          subtitle: 'جلسات تأسيس موجّهة بحسب المحرك والمحور.',
          assetPath: 'assets/illustrations/home_hero.png',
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
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _engineId,
                        items: _engines
                            .map(
                              (engine) => DropdownMenuItem<String>(
                                value: engine.engineId,
                                child: Text(engine.titleAr),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value == null || value == _engineId) return;
                          setState(() {
                            _engineId = value;
                            _axisId = null;
                          });
                          _load();
                        },
                        decoration: const InputDecoration(labelText: 'المحرك'),
                      ),
                      SizedBox(height: tokens.space3),
                      DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: _axisId,
                        items: <DropdownMenuItem<String?>>[
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('تلقائي حسب policy'),
                          ),
                          ...getFoundationAxes(_engineId).map(
                            (axis) => DropdownMenuItem<String?>(
                              value: axis.axisId,
                              child: Text(axis.titleAr),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _axisId = value;
                          });
                        },
                        decoration: const InputDecoration(labelText: 'المحور'),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'الإتقان العام: $_mastery%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.space2),
                      AppProgressBar(value: _mastery),
                      SizedBox(height: tokens.space2),
                      Text('المحاور المتقنة: $_axesMastered / $_axesTotal'),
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
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => FoundationSessionScreen(
                                engineId: _engineId,
                                axisId: _axisId,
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
                                engineId: _engineId,
                                axisId: _axisId,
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
                                engineId: _engineId,
                                axisId: _axisId,
                                policy: 'hard',
                              ),
                            ),
                          );
                        },
                        child: const Text('جلسة تركيز الصعب'),
                      ),
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('تحديث الحالة'),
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
}
