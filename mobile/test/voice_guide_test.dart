import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spray_coverage_checker/l10n/app_localizations.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_en.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_hi.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_ta.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_te.dart';
import 'package:spray_coverage_checker/l10n/speech_formatter.dart';
import 'package:spray_coverage_checker/l10n/supported_locales.dart';
import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/screens/home_screen.dart';
import 'package:spray_coverage_checker/screens/how_to_use_screen.dart';
import 'package:spray_coverage_checker/screens/language_picker_screen.dart';
import 'package:spray_coverage_checker/screens/preview_screen.dart';
import 'package:spray_coverage_checker/screens/result_screen.dart';
import 'package:spray_coverage_checker/services/fake_coverage_analyzer.dart';
import 'package:spray_coverage_checker/widgets/error_state_view.dart';

import 'fakes/test_doubles.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('en'),
  Size size = const Size(412, 915),
  double textScale = 1.0,
  bool accessibleNavigation = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
      accessibleNavigation: accessibleNavigation,
    ),
    child: MaterialApp(
      locale: locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    ),
  );
}

const AnalysisResult _sampleResult = AnalysisResult(
  coveragePercent: 25.34,
  stainedPixels: 72243,
  totalPaperPixels: 285076,
  blurScore: 321.3,
  globalBrightness: 134.6,
  paperBrightness: 171.4,
  paperAreaPx: 276649.0,
  paperMinSidePx: 428.8,
  paperMaxSidePx: 710.1,
  paperCorners: <CornerPoint>[],
  detectionMethod: 'edges',
  isDemoData: false,
  warnings: <String>[
    'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.',
  ],
);

void main() {
  final en = AppLocalizationsEn();
  final ta = AppLocalizationsTa();
  final te = AppLocalizationsTe();
  final hi = AppLocalizationsHi();

  test('Natural percentage & decimal formatting in all 4 languages', () {
    expect(SpeechFormatter.formatPercentForSpeech(en, 25.0), '25 percent');
    expect(SpeechFormatter.formatPercentForSpeech(en, 25.34), '25 point 3 percent');

    expect(SpeechFormatter.formatPercentForSpeech(ta, 12.0), '12 சதவீதம்');
    expect(SpeechFormatter.formatPercentForSpeech(ta, 12.7), '12 புள்ளி 7 சதவீதம்');

    expect(SpeechFormatter.formatPercentForSpeech(te, 8.0), '8 శాతం');
    expect(SpeechFormatter.formatPercentForSpeech(te, 8.4), '8 పాయింట్ 4 శాతం');

    expect(SpeechFormatter.formatPercentForSpeech(hi, 40.0), '40 प्रतिशत');
    expect(SpeechFormatter.formatPercentForSpeech(hi, 40.6), '40 दशमलव 6 प्रतिशत');
  });

  test('Result and Error speech templates include required details', () {
    final resultSpeech = SpeechFormatter.buildResultSpeech(
      en,
      coveragePercent: 25.34,
      isDemoData: false,
      displayWarnings: <String>['Strong lighting cast may shift coverage.'],
    );
    expect(resultSpeech, contains('25 point 3 percent'));
    expect(resultSpeech.toLowerCase(), contains('test estimate'));
    expect(resultSpeech, contains(en.speechResultWarningsIntro));
    expect(resultSpeech, contains('Strong lighting cast may shift coverage.'));
    expect(resultSpeech, contains(en.speechResultNextAction));
    expect(resultSpeech, isNot(contains(en.speechResultDemoNote)));

    final demoSpeech = SpeechFormatter.buildResultSpeech(
      en,
      coveragePercent: 24.5,
      isDemoData: true,
      displayWarnings: const <String>[],
    );
    expect(demoSpeech, contains(en.speechResultDemoNote));
    expect(demoSpeech, contains('24 point 5 percent'));

    final errSpeech = SpeechFormatter.buildErrorSpeech(
      en,
      const AnalysisException(AppErrorKind.analysisFailed, 'Failed'),
    );
    expect(errSpeech, contains(en.speechErrorPrefix));
    expect(errSpeech, contains(en.errorAnalysisFailed));
    expect(errSpeech, contains(en.speechErrorNextAction));
  });

  testWidgets('Never auto-plays on any screen', (tester) async {
    final speech = FakeSpeechService();

    await tester.pumpWidget(
      _wrap(
        HomeScreen(
          imageSelector: FakeImageSelectionService(),
          analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
          historyRepository: InMemoryHistoryRepository(),
          speechService: speech,
          currentLocale: const Locale('en'),
          onLocaleChanged: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls, isEmpty);

    await tester.pumpWidget(_wrap(HowToUseScreen(speechService: speech)));
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls, isEmpty);

    await tester.pumpWidget(
      _wrap(
        PreviewScreen(
          imagePath: '/nonexistent/a.png',
          analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
          imageSelector: FakeImageSelectionService(),
          historyRepository: InMemoryHistoryRepository(),
          speechService: speech,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls, isEmpty);

    await tester.pumpWidget(
      _wrap(
        ResultScreen(
          result: _sampleResult,
          originalImagePath: '/nonexistent/a.png',
          speechService: speech,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls, isEmpty);

    await tester.pumpWidget(
      _wrap(
        LanguagePickerScreen(
          onLocaleSelected: (_) async {},
          speechService: speech,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls, isEmpty);
  });

  testWidgets('Listen, Stop, Repeat and Slow voice work on ResultScreen', (tester) async {
    final speech = FakeSpeechService();

    await tester.pumpWidget(
      _wrap(
        ResultScreen(
          result: _sampleResult,
          originalImagePath: '/nonexistent/a.png',
          speechService: speech,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Listen.
    await tester.tap(find.text(en.listen));
    await tester.pumpAndSettle();
    expect(speech.speakCalls.length, 1);
    expect(speech.speakCalls.first.locale.languageCode, 'en');
    expect(speech.speakCalls.first.slowSpeech, isFalse);
    expect(speech.speakCalls.first.text, contains('25 point 3 percent'));

    // Tap Stop.
    await tester.tap(find.text(en.stopListening));
    await tester.pumpAndSettle();
    expect(speech.stopCalls, greaterThanOrEqualTo(1));

    // Enable Slow voice and tap Repeat.
    await tester.tap(find.text(en.slowSpeech));
    await tester.pumpAndSettle();
    expect(speech.slowSpeech, isTrue);

    await tester.tap(find.text(en.repeatAudio));
    await tester.pumpAndSettle();
    expect(speech.speakCalls.length, 2);
    expect(speech.speakCalls.last.slowSpeech, isTrue);
  });

  testWidgets('Missing offline voice shows warning and never falls back to another language',
      (tester) async {
    final speech = FakeSpeechService(availableLanguageCodes: <String>{'en'});

    await tester.pumpWidget(
      _wrap(
        HomeScreen(
          imageSelector: FakeImageSelectionService(),
          analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
          historyRepository: InMemoryHistoryRepository(),
          speechService: speech,
          currentLocale: const Locale('ta'),
          onLocaleChanged: (_) async {},
        ),
        locale: const Locale('ta'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(ta.listen));
    await tester.pumpAndSettle();

    // Attempted strictly in Tamil; never spoke in English or any other locale.
    expect(speech.attemptedCalls.length, 1);
    expect(speech.attemptedCalls.first.locale.languageCode, 'ta');
    expect(speech.speakCalls, isEmpty);

    // Clear on-screen warning shown.
    expect(find.text(ta.voiceUnavailableTitle), findsOneWidget);
    expect(find.text(ta.voiceUnavailableMessage('தமிழ்')), findsOneWidget);
  });

  testWidgets('LanguagePicker speaker buttons speak each tile language and report missing voice',
      (tester) async {
    final speech = FakeSpeechService(availableLanguageCodes: <String>{'en', 'hi'});

    await tester.pumpWidget(
      _wrap(
        LanguagePickerScreen(
          onLocaleSelected: (_) async {},
          speechService: speech,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Hindi speaker (installed).
    await tester.tap(find.byTooltip(en.playLanguageSample('हिन्दी')));
    await tester.pumpAndSettle();
    expect(speech.speakCalls.length, 1);
    expect(speech.speakCalls.last.locale.languageCode, 'hi');
    expect(speech.speakCalls.last.text, hi.speechLanguageSample);

    // Tap Telugu speaker (missing).
    await tester.tap(find.byTooltip(en.playLanguageSample('తెలుగు')));
    await tester.pumpAndSettle();
    expect(speech.attemptedCalls.last.locale.languageCode, 'te');
    expect(speech.speakCalls.length, 1);
    expect(find.text(en.voiceUnavailableTitle), findsOneWidget);
    expect(find.text(en.voiceUnavailableMessage('తెలుగు')), findsOneWidget);
  });

  testWidgets('Stops audio on backgrounding and when leaving screen', (tester) async {
    final speech = FakeSpeechService();

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => HowToUseScreen(speechService: speech),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final initialStops = speech.stopCalls;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(speech.stopCalls, greaterThan(initialStops));

    // Resume lifecycle so Navigator pop animation can complete and dispose the screen.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    final beforePopStops = speech.stopCalls;
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(speech.stopCalls, greaterThan(beforePopStops));
  });

  testWidgets('TalkBack mode shows note and avoids auto-play; ErrorStateView speaks error',
      (tester) async {
    final speech = FakeSpeechService();

    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: ErrorStateView(
            message: en.errorAnalysisFailed,
            speechService: speech,
            onRetry: () {},
          ),
        ),
        accessibleNavigation: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(en.talkBackActiveNote), findsOneWidget);
    expect(speech.attemptedCalls, isEmpty);

    await tester.tap(find.text(en.listen));
    await tester.pumpAndSettle();
    expect(speech.speakCalls.length, 1);
    expect(speech.speakCalls.first.text, contains(en.errorAnalysisFailed));
    expect(speech.speakCalls.first.text, contains(en.speechErrorNextAction));
  });

  testWidgets('No overflow on 360x640 at 1.8x text for LanguagePicker and Preview across 4 languages',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final lang in kSupportedAppLanguages) {
      final speech = FakeSpeechService();
      await tester.pumpWidget(
        _wrap(
          LanguagePickerScreen(
            onLocaleSelected: (_) async {},
            speechService: speech,
          ),
          locale: lang.locale,
          size: const Size(360, 640),
          textScale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'LanguagePicker overflow in ${lang.code}');

      await tester.pumpWidget(
        _wrap(
          PreviewScreen(
            imagePath: '/nonexistent/a.png',
            analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
            imageSelector: FakeImageSelectionService(),
            historyRepository: InMemoryHistoryRepository(),
            speechService: speech,
          ),
          locale: lang.locale,
          size: const Size(360, 640),
          textScale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Preview overflow in ${lang.code}');
    }
  });
}
