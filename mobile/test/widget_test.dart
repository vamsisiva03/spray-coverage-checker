import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spray_coverage_checker/l10n/app_strings.dart';
import 'package:spray_coverage_checker/main.dart';
import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/models/history_entry.dart';
import 'package:spray_coverage_checker/screens/result_screen.dart';
import 'package:spray_coverage_checker/services/fake_coverage_analyzer.dart';
import 'package:spray_coverage_checker/widgets/big_action_button.dart';

import 'fakes/test_doubles.dart';

void main() {
  testWidgets('Home shows main buttons with >= 48 dp touch targets', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
      ),
    );

    expect(find.text(AppStrings.appTagline), findsOneWidget);
    expect(find.text('${AppStrings.appVersionLabel}: $kAppVersion'), findsOneWidget);
    for (final label in <String>[
      AppStrings.takePhoto,
      AppStrings.chooseFromGallery,
      AppStrings.history,
      AppStrings.howToUse,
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
      ),
    );

    await tester.ensureVisible(find.text(AppStrings.howToUse));
    await tester.tap(find.text(AppStrings.howToUse));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.howToUseIntro), findsOneWidget);
    for (final step in AppStrings.howToUseSteps) {
      expect(find.text(step), findsOneWidget);
    }

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.history));
    await tester.tap(find.text(AppStrings.history));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.historyEmptyTitle), findsOneWidget);
    expect(find.text(AppStrings.historyEmptyMessage), findsOneWidget);
  });

  testWidgets('Take Photo -> Preview -> Analyze -> Demo Result -> New Test', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(cameraPath: '/nonexistent/demo.png'),
        analyzer: const FakeCoverageAnalyzer(
          simulatedDelay: Duration(milliseconds: 50),
        ),
        historyRepository: InMemoryHistoryRepository(),
      ),
    );

    await tester.tap(find.text(AppStrings.takePhoto));
    await tester.pumpAndSettle();

    // Preview screen is open with pinch-to-zoom InteractiveViewer.
    expect(find.text(AppStrings.previewTitle), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.text(AppStrings.analyze));
    await tester.pump();

    // Loading overlay appears while fake analysis is running.
    expect(find.text(AppStrings.analyzingTitle), findsOneWidget);

    await tester.pumpAndSettle();

    // Result screen shows demo banner, big coverage %, warnings, and New Test.
    expect(find.text(AppStrings.resultTitle), findsOneWidget);
    expect(find.text(AppStrings.demoBannerTitle), findsOneWidget);
    expect(find.text('24.5%'), findsOneWidget);

    final warningsFinder = find.text(AppStrings.warningsTitle);
    await tester.scrollUntilVisible(
      warningsFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(warningsFinder, findsOneWidget);

    final newTestFinder = find.text(AppStrings.newTest);
    await tester.scrollUntilVisible(
      newTestFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(newTestFinder);
    await tester.pumpAndSettle();

    // Back at Home.
    expect(find.text(AppStrings.appTagline), findsOneWidget);
    expect(find.text('${AppStrings.appVersionLabel}: $kAppVersion'), findsOneWidget);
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
      ),
    );

    await tester.tap(find.text(AppStrings.chooseFromGallery));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.analyze));
    await tester.pumpAndSettle();

    // Stays on Preview and shows friendly error card with Retry.
    expect(find.text(AppStrings.previewTitle), findsOneWidget);
    expect(find.text('Simulated analysis failure.'), findsOneWidget);
    expect(find.text(AppStrings.retry), findsOneWidget);

    // Retry succeeds and navigates to Result screen.
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.resultTitle), findsOneWidget);
    expect(find.text(AppStrings.demoBannerTitle), findsOneWidget);
    expect(analyzer.calls, 2);
  });

  testWidgets('Denied permission error is displayed on Home with Retry', (tester) async {
    final selector = FakeImageSelectionService(
      errorToThrow: const AnalysisException(
        AppErrorKind.permissionDenied,
        AppStrings.errorPermissionDenied,
      ),
    );

    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: selector,
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
      ),
    );

    await tester.tap(find.text(AppStrings.takePhoto));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorPermissionDenied), findsOneWidget);
    expect(find.text(AppStrings.retry), findsOneWidget);
  });

  testWidgets('Cancelled selection stays quietly on Home with no error', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(cameraPath: null),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
      ),
    );

    await tester.tap(find.text(AppStrings.takePhoto));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appTagline), findsOneWidget);
    expect(find.text('${AppStrings.appVersionLabel}: $kAppVersion'), findsOneWidget);
    expect(find.text(AppStrings.errorTitle), findsNothing);
  });

  testWidgets('Recovered lost camera image opens Preview screen', (tester) async {
    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(lostImagePath: '/nonexistent/recovered.png'),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.previewTitle), findsOneWidget);
    expect(find.text(AppStrings.lostDataRecoveredNote), findsOneWidget);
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
      const MaterialApp(
        home: ResultScreen(
          result: realResult,
          originalImagePath: '/nonexistent/real.png',
        ),
      ),
    );

    expect(find.text(AppStrings.demoBannerTitle), findsNothing);
    expect(find.text('25.34%'), findsOneWidget);
    expect(find.text('${AppStrings.pixelsSummaryLabel}: 72243 / 285076'), findsOneWidget);
    expect(find.textContaining(AppStrings.demoPixelsSummaryLabel), findsNothing);
  });
}
