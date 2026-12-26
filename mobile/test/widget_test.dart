import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spray_coverage_checker/l10n/app_localizations.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_en.dart';
import 'package:spray_coverage_checker/l10n/supported_locales.dart';
import 'package:spray_coverage_checker/main.dart';
import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/models/history_entry.dart';
import 'package:spray_coverage_checker/screens/result_screen.dart';
import 'package:spray_coverage_checker/services/fake_coverage_analyzer.dart';
import 'package:spray_coverage_checker/widgets/big_action_button.dart';

import 'fakes/test_doubles.dart';

final AppLocalizationsEn _en = AppLocalizationsEn();

Widget _wrapLocalized(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: kSupportedLocales,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: child,
  );
}

void main() {
  testWidgets('Home shows main buttons with >= 48 dp touch targets', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_en.appTagline), findsOneWidget);
    expect(find.text('${_en.appVersionLabel}: $kAppVersion'), findsOneWidget);
    for (final label in <String>[
      _en.takePhoto,
      _en.chooseFromGallery,
      _en.history,
      _en.howToUse,
      _en.language,
    ]) {
      final buttonFinder = find.text(label);
      expect(buttonFinder, findsOneWidget);
      final size = tester.getSize(
        find.ancestor(of: buttonFinder, matching: find.byType(BigActionButton)),
      );
      expect(size.height, greaterThanOrEqualTo(48.0));
    }
  });

  testWidgets('Navigates to How to Use and History screens', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(_en.howToUse));
    await tester.tap(find.text(_en.howToUse));
    await tester.pumpAndSettle();

    expect(find.text(_en.howToUseIntro), findsOneWidget);
    for (final step in <String>[
      _en.howToUseStep1,
      _en.howToUseStep2,
      _en.howToUseStep3,
      _en.howToUseStep4,
      _en.howToUseStep5,
    ]) {
      await tester.scrollUntilVisible(
        find.text(step),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(step), findsOneWidget);
    }

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(_en.history));
    await tester.tap(find.text(_en.history));
    await tester.pumpAndSettle();

    expect(find.text(_en.historyEmptyTitle), findsOneWidget);
    expect(find.text(_en.historyEmptyMessage), findsOneWidget);
  });

  testWidgets('Take Photo -> Preview -> Analyze -> Demo Result -> New Test', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(cameraPath: '/nonexistent/demo.png'),
        analyzer: const FakeCoverageAnalyzer(
          simulatedDelay: Duration(milliseconds: 50),
        ),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_en.takePhoto));
    await tester.pumpAndSettle();

    expect(find.text(_en.previewTitle), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.text(_en.analyze));
    await tester.pump();
    expect(find.text(_en.analyzingTitle), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text(_en.resultTitle), findsOneWidget);
    expect(find.text(_en.demoBannerTitle), findsOneWidget);
    expect(find.text('24.5%'), findsOneWidget);

    final warningsFinder = find.text(_en.warningsTitle);
    await tester.scrollUntilVisible(
      warningsFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(warningsFinder, findsOneWidget);

    final newTestFinder = find.text(_en.newTest);
    await tester.scrollUntilVisible(
      newTestFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(newTestFinder);
    await tester.pumpAndSettle();

    expect(find.text(_en.appTagline), findsOneWidget);
    expect(find.text('${_en.appVersionLabel}: $kAppVersion'), findsOneWidget);
  });

  testWidgets('Analysis error shows message and Retry succeeds', (tester) async {
    final analyzer = FlakyFakeAnalyzer(
      failCount: 1,
      delegate: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
      errorMessage: 'Simulated analysis failure.',
    );

    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(galleryPath: '/nonexistent/demo.png'),
        analyzer: analyzer,
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_en.chooseFromGallery));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_en.analyze));
    await tester.pumpAndSettle();

    expect(find.text(_en.previewTitle), findsOneWidget);
    expect(find.text(_en.errorAnalysisFailed), findsOneWidget);
    final retryFinder = find.text(_en.retry);
    await tester.ensureVisible(retryFinder);
    await tester.pumpAndSettle();
    expect(retryFinder, findsOneWidget);

    await tester.tap(retryFinder);
    await tester.pumpAndSettle();

    expect(find.text(_en.resultTitle), findsOneWidget);
    expect(find.text(_en.demoBannerTitle), findsOneWidget);
    expect(analyzer.calls, 2);
  });

  testWidgets('Denied permission error is displayed on Home with Retry', (tester) async {
    final selector = FakeImageSelectionService(
      errorToThrow: const AnalysisException(
        AppErrorKind.permissionDenied,
        'Permission denied',
      ),
    );

    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: selector,
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_en.takePhoto));
    await tester.pumpAndSettle();

    expect(find.text(_en.errorPermissionDenied), findsOneWidget);
    expect(find.text(_en.retry), findsOneWidget);
  });

  testWidgets('Cancelled selection stays quietly on Home with no error', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(cameraPath: null),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_en.takePhoto));
    await tester.pumpAndSettle();

    expect(find.text(_en.appTagline), findsOneWidget);
    expect(find.text('${_en.appVersionLabel}: $kAppVersion'), findsOneWidget);
    expect(find.text(_en.errorTitle), findsNothing);
  });

  testWidgets('Recovered lost camera image opens Preview screen', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(lostImagePath: '/nonexistent/recovered.png'),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: InMemoryLocaleService(),
        speechService: FakeSpeechService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_en.previewTitle), findsOneWidget);
    expect(find.text(_en.lostDataRecoveredNote), findsOneWidget);
  });

  testWidgets('Real ResultScreen hides demo banner and shows Stained pixels label', (tester) async {
    const realResult = AnalysisResult(
      coveragePercent: 25.34,
      stainedPixels: 72243,
      totalPaperPixels: 285076,
      blurScore: 321.3,
      globalBrightness: 134.6,
      paperBrightness: 171.4,
      paperAreaPx: 276649.0,
      paperMinSidePx: 428.8,
      paperMaxSidePx: 710.1,
      paperCorners: <CornerPoint>[
        CornerPoint(0, 0),
        CornerPoint(500, 0),
        CornerPoint(500, 400),
        CornerPoint(0, 400),
      ],
      warpedWidth: 500,
      warpedHeight: 400,
      detectionMethod: 'edges',
      paperBlurScore: 0.0873,
      isDemoData: false,
      warnings: <String>[
        'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.',
      ],
    );

    await tester.pumpWidget(
      _wrapLocalized(
        ResultScreen(
          result: realResult,
          originalImagePath: '/nonexistent/real.png',
          speechService: FakeSpeechService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_en.demoBannerTitle), findsNothing);
    expect(find.text('25.34%'), findsOneWidget);
    expect(find.text('${_en.pixelsSummaryLabel}: 72,243 / 285,076'), findsOneWidget);
    expect(find.textContaining(_en.demoPixelsSummaryLabel), findsNothing);
  });
}
