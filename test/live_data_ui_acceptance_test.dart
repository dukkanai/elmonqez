import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:flutter_app/app/bootstrap/app_providers.dart';
import 'package:flutter_app/app/theme/app_theme.dart';
import 'package:flutter_app/app/ui/app_primitives.dart';
import 'package:flutter_app/data/local/app_database.dart';
import 'package:flutter_app/data/local/dao/axis_eval_dao.dart';
import 'package:flutter_app/data/local/dao/bank_attempts_dao.dart';
import 'package:flutter_app/data/local/dao/bank_exam_dao.dart';
import 'package:flutter_app/data/local/dao/bank_progress_dao.dart';
import 'package:flutter_app/data/local/dao/bank_questions_dao.dart';
import 'package:flutter_app/data/local/dao/foundation_dao.dart';
import 'package:flutter_app/data/local/dao/questions_dao.dart';
import 'package:flutter_app/data/local/mock_query_support.dart';
import 'package:flutter_app/features/bank/application/bank_exam_service.dart';
import 'package:flutter_app/features/bank/application/bank_progress_service.dart';
import 'package:flutter_app/features/bank/domain/bank_exam_models.dart';
import 'package:flutter_app/features/bank/presentation/bank_tab_screen.dart';
import 'package:flutter_app/features/exam/application/qayemni_service.dart';
import 'package:flutter_app/features/exam/domain/qayemni_models.dart';
import 'package:flutter_app/features/exam/presentation/qayemni_tab_screen.dart';
import 'package:flutter_app/features/foundation/application/foundation_service.dart';
import 'package:flutter_app/features/foundation/domain/foundation_engine_adapter.dart';
import 'package:flutter_app/features/foundation/domain/foundation_models.dart';
import 'package:flutter_app/features/foundation/domain/foundation_registry.dart';
import 'package:flutter_app/features/foundation/presentation/foundation_session_screen.dart';

void main() {
  testWidgets('bank tab stays stable with dense active content', (
    WidgetTester tester,
  ) async {
    final fakeBank = _FakeBankExamService();

    await _pumpHarness(
      tester,
      child: ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => _NoopAppDatabase()),
          bankExamServiceProvider.overrideWith((ref) => fakeBank),
        ],
        child: _buildTestApp(const Scaffold(body: BankTabScreen())),
      ),
    );

    expect(find.text('البنك'), findsOneWidget);
    expect(find.byType(AppAnswerOption), findsNWidgets(4));
    expect(find.text('تأكيد الإجابة'), findsOneWidget);
    expect(find.text('حالة الجلسة'), findsOneWidget);
    expect(find.textContaining('جلسات محفوظة'), findsOneWidget);
    _expectNoUiException(tester);

    final option = find.byType(AppAnswerOption).at(1);
    await tester.ensureVisible(option);
    await _pumpUi(tester, frames: 6);
    await tester.tap(option);
    await _pumpUi(tester, frames: 6);
    final submit = find.text('تأكيد الإجابة');
    await tester.ensureVisible(submit);
    await _pumpUi(tester, frames: 6);
    await tester.tap(submit);
    await _pumpUi(tester, frames: 18);
    _expectNoUiException(tester);
  });

  testWidgets('qayemni tab stays stable with dense completed report', (
    WidgetTester tester,
  ) async {
    final fakeQayemni = _FakeQayemniService();

    await _pumpHarness(
      tester,
      child: ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => _NoopAppDatabase()),
          qayemniServiceProvider.overrideWith((ref) => fakeQayemni),
        ],
        child: _buildTestApp(const Scaffold(body: QayemniTabScreen())),
      ),
    );

    expect(find.text('قيمني'), findsOneWidget);
    expect(find.text('التقرير النهائي (مبسط وواضح)'), findsOneWidget);
    expect(find.textContaining('محاور متقنة'), findsOneWidget);
    expect(find.textContaining('محاور تحتاج تقوية'), findsOneWidget);
    expect(find.textContaining('محاور ضعيفة'), findsOneWidget);
    expect(find.textContaining('بيانات غير كافية'), findsWidgets);
    _expectNoUiException(tester);
  });

  testWidgets('foundation session stays stable with generated diagram', (
    WidgetTester tester,
  ) async {
    final fakeFoundation = _FakeFoundationService();

    await _pumpHarness(
      tester,
      child: ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => _NoopAppDatabase()),
          foundationServiceProvider.overrideWith((ref) => fakeFoundation),
        ],
        child: _buildTestApp(
          const FoundationSessionScreen(
            engineId: kRectangleEngineId,
            axisId: 'rect_area_perimeter',
          ),
        ),
      ),
      pumpFrames: 60,
    );

    expect(find.text('جلسة تأسيس'), findsOneWidget);
    expect(find.byType(AppAnswerOption), findsNWidgets(4));
    expect(find.byType(CustomPaint), findsWidgets);
    _expectNoUiException(tester);

    await tester.tap(find.byType(AppAnswerOption).first);
    await _pumpUi(tester, frames: 18);
    _expectNoUiException(tester);
  });
}

Future<void> _pumpHarness(
  WidgetTester tester, {
  required Widget child,
  int pumpFrames = 40,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(child);
  await _pumpUi(tester, frames: pumpFrames);
}

Widget _buildTestApp(Widget home) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const <Locale>[Locale('ar')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: ThemeMode.dark,
    home: Directionality(textDirection: TextDirection.rtl, child: home),
  );
}

Future<void> _pumpUi(WidgetTester tester, {int frames = 20}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void _expectNoUiException(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

class _FakeBankExamService extends BankExamService {
  _FakeBankExamService()
    : super(
        bankExamDao: BankExamDao(_NoopAppDatabase()),
        bankQuestionsDao: BankQuestionsDao(_NoopAppDatabase()),
        bankAttemptsDao: BankAttemptsDao(_NoopAppDatabase()),
        bankProgressService: BankProgressService(
          BankProgressDao(_NoopAppDatabase()),
        ),
      );

  BankExamSessionLite _session = BankExamSessionLite(
    sessionId: 'bank-live-session',
    mode: BankExamModes.skillsAll,
    skillKey: null,
    status: 'active',
    questionIds: const <String>['bank-q-1', 'bank-q-2', 'bank-q-3', 'bank-q-4'],
    answers: const <BankExamAnswerLite>[],
    currentIndex: 0,
    startedAt: '2026-03-03T10:00:00.000Z',
    updatedAt: '2026-03-03T10:00:00.000Z',
    completedAt: null,
    summaryJson: '{}',
  );

  int _questionIndex = 0;

  static final List<BankExamQuestionLite> _questions = <BankExamQuestionLite>[
    BankExamQuestionLite(
      questionId: 'bank-q-1',
      imageAssetPath: 'assets/bank/questions/placeholder.png',
      choices: <String>['١٦√٣ + ١٦ ط', '١٦√٣ + ٨ ط', '٨√٣ + ١٦ ط', '٣٢ + ١٦ ط'],
      correctIndex: 0,
      skillKey: 'geometry',
      difficultyLevel: 4,
      isLeak: false,
    ),
    BankExamQuestionLite(
      questionId: 'bank-q-2',
      imageAssetPath: 'assets/bank/questions/placeholder.png',
      choices: <String>['٢√٥', '٣√٥', '٤√٥', '٥√٥'],
      correctIndex: 2,
      skillKey: 'algebra',
      difficultyLevel: 3,
      isLeak: false,
    ),
  ];

  static final BankExamReportLite _report = BankExamReportLite(
    sessionId: 'bank-report-1',
    mode: BankExamModes.skillsAll,
    skillLabel: 'جميع المهارات',
    totalQuestions: 20,
    answeredQuestions: 20,
    correctAnswers: 14,
    accuracyPct: 70,
    masteredSkills: const <String>['arith'],
    hardSkills: const <String>['algebra'],
    weakSkills: const <String>['geometry'],
    insufficientSkills: const <String>['stats_prob'],
    skillBreakdown: const <Map<String, Object?>>[
      <String, Object?>{
        'skill_key': 'arith',
        'skill_label': 'الحساب',
        'attempts': 5,
        'correct': 5,
        'accuracy_pct': 100,
        'label': 'mastered',
      },
      <String, Object?>{
        'skill_key': 'geometry',
        'skill_label': 'الهندسة',
        'attempts': 5,
        'correct': 1,
        'accuracy_pct': 20,
        'label': 'weak',
      },
    ],
    difficultyBreakdown: const <Map<String, Object?>>[
      <String, Object?>{
        'difficulty_level': 3,
        'attempts': 8,
        'correct': 6,
        'accuracy_pct': 75,
      },
      <String, Object?>{
        'difficulty_level': 4,
        'attempts': 12,
        'correct': 8,
        'accuracy_pct': 67,
      },
    ],
    bankLevel: 'متوسط',
    progressPct: 68,
    masteryScore: 72,
    summaryJson: '{"total_questions":20,"accuracy_pct":70}',
  );

  @override
  Future<BankExamSessionLite?> getActiveSession() async => _session;

  @override
  Future<BankExamQuestionLite?> getCurrentQuestion(String sessionId) async {
    if (_questionIndex >= _questions.length) return null;
    return _questions[_questionIndex];
  }

  @override
  Future<List<BankExamSessionLite>> listPausedSessions() async {
    return <BankExamSessionLite>[
      BankExamSessionLite(
        sessionId: 'bank-paused-1',
        mode: BankExamModes.skillSingle,
        skillKey: 'geometry',
        status: 'paused',
        questionIds: const <String>['bank-q-8', 'bank-q-9', 'bank-q-10'],
        answers: <BankExamAnswerLite>[
          BankExamAnswerLite(
            questionId: 'bank-q-8',
            chosenIndex: 2,
            isCorrect: true,
            answeredAt: '2026-03-02T15:10:00.000Z',
          ),
        ],
        currentIndex: 1,
        startedAt: '2026-03-02T15:00:00.000Z',
        updatedAt: '2026-03-02T15:12:00.000Z',
        completedAt: null,
        summaryJson: '{}',
      ),
    ];
  }

  @override
  Future<BankExamReportLite?> getLatestCompletedReport() async => _report;

  @override
  Future<BankExamReportLite?> getReport(String sessionId) async => _report;

  @override
  Future<BankExamSessionLite> submitAnswer({
    required String sessionId,
    required int chosenIndex,
    DateTime? now,
  }) async {
    final question = _questions[_questionIndex];
    final answers = <BankExamAnswerLite>[
      ..._session.answers,
      BankExamAnswerLite(
        questionId: question.questionId,
        chosenIndex: chosenIndex,
        isCorrect: chosenIndex == question.correctIndex,
        answeredAt: '2026-03-03T10:01:00.000Z',
      ),
    ];
    _questionIndex = (_questionIndex + 1).clamp(0, _questions.length);
    _session = BankExamSessionLite(
      sessionId: _session.sessionId,
      mode: _session.mode,
      skillKey: _session.skillKey,
      status: 'active',
      questionIds: _session.questionIds,
      answers: answers,
      currentIndex: answers.length,
      startedAt: _session.startedAt,
      updatedAt: '2026-03-03T10:01:00.000Z',
      completedAt: null,
      summaryJson: _session.summaryJson,
    );
    return _session;
  }
}

class _FakeQayemniService extends QayemniService {
  _FakeQayemniService()
    : super(
        axisEvalDao: AxisEvalDao(_NoopAppDatabase()),
        questionsDao: QuestionsDao(_NoopAppDatabase()),
        querySupport: MockQuerySupport(_NoopAppDatabase()),
      );

  static final QayemniSessionLite _session = QayemniSessionLite(
    sessionId: 'qay-report-session',
    status: 'completed',
    roundIndex: 2,
    currentItemIndex: 14,
    totalItemsPlanned: 14,
    mode: 'followup',
    plannedItems: const <QayemniPlannedItem>[],
  );

  static final QayemniReportLite _report = QayemniReportLite(
    reportId: 'qay-report-1',
    sessionId: 'qay-report-session',
    weakAxes: const <String>[
      '$kRootsRadicalsEngineId::addSubtractRoots',
      '$kRootsRadicalsEngineId::multiplyDivideRoots',
    ],
    hardAxes: const <String>[
      '$kRootsRadicalsEngineId::approximationRange',
      '$kRootsRadicalsEngineId::simplifyRoots',
    ],
    masteredAxes: const <String>[
      '$kRootsRadicalsEngineId::rootMeaningIndex',
      '$kRootsRadicalsEngineId::famousRoots',
    ],
    insufficientAxes: const <String>[
      '$kRootsRadicalsEngineId::rationalizeConjugate',
      '$kRootsRadicalsEngineId::decimalRoots',
    ],
    summaryJson:
        '{"total_axes":8,"total_attempts":12,"accuracy_pct":58,"decisive_axes":6,"insufficient_axes":2,"min_attempts_for_classification":2}',
  );

  @override
  Future<Map<String, String>>
  getAxisDisplayNames() async => const <String, String>{
    '$kRootsRadicalsEngineId::rootMeaningIndex': 'الجذور - معنى الجذر',
    '$kRootsRadicalsEngineId::famousRoots': 'الجذور - الجذور المشهورة',
    '$kRootsRadicalsEngineId::approximationRange': 'الجذور - التقريب',
    '$kRootsRadicalsEngineId::simplifyRoots': 'الجذور - تبسيط الجذور',
    '$kRootsRadicalsEngineId::addSubtractRoots': 'الجذور - جمع وطرح الجذور',
    '$kRootsRadicalsEngineId::multiplyDivideRoots': 'الجذور - ضرب وقسمة الجذور',
    '$kRootsRadicalsEngineId::rationalizeConjugate': 'الجذور - إنطاق المقام',
    '$kRootsRadicalsEngineId::decimalRoots': 'الجذور - الجذور العشرية',
  };

  @override
  Future<QayemniSessionLite?> getActiveSession() async => null;

  @override
  Future<QayemniSessionLite?> getLatestCompletedSession() async => _session;

  @override
  Future<QayemniReportLite?> getReport(String sessionId) async => _report;

  @override
  Future<QayemniReportLite?> getLatestReport() async => _report;
}

class _FakeFoundationService extends FoundationService {
  _FakeFoundationService() : super(FoundationDao(_NoopAppDatabase()));

  int _step = 0;
  int _attempts = 0;
  int _correct = 0;

  static final List<FoundationGeneratedItem> _items = <FoundationGeneratedItem>[
    FoundationGeneratedItem(
      itemId: 'f-item-1',
      engineId: kRectangleEngineId,
      axisId: 'rect_area_perimeter',
      templateId: 'foundation:test:rect',
      promptAr: 'في الشكل، إذا كان الطول ١٢ والعرض ٨، فما مساحة المستطيل؟',
      choicesAr: const <String>['٩٦', '٤٠', '٢٠', '١٢٠'],
      correctIndex: 0,
      explanationAr: 'المساحة = الطول × العرض.',
      difficulty: 4,
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'kind': 'rect_basic',
          'width': 320,
          'height': 220,
          'length_ar': '١٢',
          'width_ar': '٨',
          'labels_ar': <String>['أ', 'ب', 'ج', 'د'],
        },
        'diagram_alt_ar': 'مستطيل طوله ١٢ وعرضه ٨',
      },
    ),
    FoundationGeneratedItem(
      itemId: 'f-item-2',
      engineId: kRectangleEngineId,
      axisId: 'rect_area_perimeter',
      templateId: 'foundation:test:rect:2',
      promptAr: 'محيط مستطيل طوله ٧ وعرضه ٥ يساوي:',
      choicesAr: const <String>['٢٤', '٣٥', '١٢', '١٤'],
      correctIndex: 0,
      explanationAr: 'المحيط = ٢ × (الطول + العرض).',
      difficulty: 4,
      params: <String, Object?>{
        'diagram_spec': <String, Object?>{
          'kind': 'rect_basic',
          'width': 320,
          'height': 220,
          'length_ar': '٧',
          'width_ar': '٥',
          'labels_ar': <String>['أ', 'ب', 'ج', 'د'],
        },
        'diagram_alt_ar': 'مستطيل طوله ٧ وعرضه ٥',
      },
    ),
  ];

  @override
  Future<void> ensureSeedFoundation() async {}

  @override
  Future<FoundationSessionLite> startSession({
    required String engineId,
    required String axisId,
    int targetQuestions = 10,
    int? seed,
    DateTime? now,
  }) async {
    _step = 0;
    _attempts = 0;
    _correct = 0;
    return FoundationSessionLite(
      sessionId: 'foundation-live-session',
      engineId: engineId,
      axisId: axisId,
      stepIndex: 0,
      status: 'active',
    );
  }

  @override
  Future<FoundationGeneratedItem> getOrCreateCurrentItem(
    String sessionId,
  ) async {
    return _items[_step.clamp(0, _items.length - 1)];
  }

  @override
  Future<FoundationSessionProgressLite> getSessionProgress(
    String sessionId,
  ) async {
    return FoundationSessionProgressLite(
      sessionId: sessionId,
      status: _step >= _items.length ? 'completed' : 'active',
      completedQuestions: _step,
      targetQuestions: _items.length,
    );
  }

  @override
  Future<FoundationSessionSummaryLite> getSessionSummary(
    String sessionId,
  ) async {
    final accuracy = _attempts == 0
        ? 0
        : ((_correct / _attempts) * 100).round();
    return FoundationSessionSummaryLite(
      sessionId: sessionId,
      attempts: _attempts,
      correct: _correct,
      accuracyPct: accuracy,
    );
  }

  @override
  Future<FoundationAxisStateLite> recordAttemptForCurrentItem({
    required String sessionId,
    required int chosenIndex,
    required int timeMs,
    DateTime? now,
  }) async {
    final item = _items[_step.clamp(0, _items.length - 1)];
    _attempts++;
    if (chosenIndex == item.correctIndex) {
      _correct++;
    }
    _step++;
    return FoundationAxisStateLite(
      engineId: item.engineId,
      axisId: item.axisId,
      masteryScore: _attempts == 0 ? 0 : ((_correct / _attempts) * 100).round(),
      totalAttempts: _attempts,
      correctAttempts: _correct,
      isMastered: _correct == _attempts && _attempts > 0,
    );
  }
}

class _NoopAppDatabase extends AppDatabase {
  _NoopAppDatabase() : super(factory: databaseFactoryFfi, inMemory: true);

  @override
  bool get isOpen => true;

  @override
  Future<void> open() async {}
}
