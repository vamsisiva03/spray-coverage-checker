import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spray_coverage_checker/l10n/app_localizations.dart';
import 'package:spray_coverage_checker/l10n/localized_messages.dart';
import 'package:spray_coverage_checker/l10n/supported_locales.dart';
import 'package:spray_coverage_checker/main.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/models/history_entry.dart';
import 'package:spray_coverage_checker/models/warning_record.dart';
import 'package:spray_coverage_checker/screens/history_screen.dart';
import 'package:spray_coverage_checker/screens/home_screen.dart';
import 'package:spray_coverage_checker/screens/how_to_use_screen.dart';
import 'package:spray_coverage_checker/screens/result_screen.dart';
import 'package:spray_coverage_checker/services/fake_coverage_analyzer.dart';
import 'package:spray_coverage_checker/services/opencv_coverage_analyzer.dart';

import 'fakes/test_doubles.dart';

Set<String> _extractPlaceholders(String value) {
  final re = RegExp(r'\{([a-zA-Z0-9_]+)\}');
  return re.allMatches(value).map((m) => m.group(1)!).toSet();
}

Map<String, String> _readArbMessages(File file) {
  final map = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return <String, String>{
    for (final entry in map.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value as String,
  };
}

Widget _wrapAtScale(Widget child, Locale locale, double textScale) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 640),
      textScaler: TextScaler.linear(textScale),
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

void main() {
  test('All ARB files (en, ta, te, hi) have identical keys and placeholders', () {
    final l10nDir = Directory('${Directory.current.path}/lib/l10n');
    final enMsgs = _readArbMessages(File('${l10nDir.path}/app_en.arb'));

    for (final code in <String>['ta', 'te', 'hi']) {
      final msgs = _readArbMessages(File('${l10nDir.path}/app_$code.arb'));
      final missing = enMsgs.keys.toSet().difference(msgs.keys.toSet());
      final extra = msgs.keys.toSet().difference(enMsgs.keys.toSet());
      expect(missing, isEmpty, reason: 'app_$code.arb missing keys: $missing');
      expect(extra, isEmpty, reason: 'app_$code.arb extra keys: $extra');

      for (final key in enMsgs.keys) {
        final enPh = _extractPlaceholders(enMsgs[key]!);
        final locPh = _extractPlaceholders(msgs[key]!);
        expect(
          locPh,
          enPh,
          reason: 'Placeholder mismatch in app_$code.arb for "$key": $locPh != $enPh',
        );
      }
    }
  });

  test('Warning parser matches EXACT strings produced by live OpenCvCoverageAnalyzer', () async {
    final samplePath =
        '${Directory.current.parent.path}/outputs/synthetic_samples/medium_25pct_tilted.png';
    const normalAnalyzer = OpenCvCoverageAnalyzer(saveOverlay: false);
    final normalRes = await normalAnalyzer.analyze(samplePath);
    expect(normalRes.warnings, isNotEmpty);

    // Every live analyzer warning must map to a structured code (never legacy_raw).
    final normalCodes = normalRes.warnings
        .map((raw) => WarningRecord.fromLegacyText(raw).code)
        .toList();
    expect(normalCodes, contains(WarningRecord.codeNoReferenceCard));
    expect(normalCodes, contains(WarningRecord.codePaperLongSideLow));
    expect(normalCodes, isNot(contains(WarningRecord.codeLegacyRaw)));

    // Also test live full-frame mode warning string.
    const fullFrameAnalyzer = OpenCvCoverageAnalyzer(fullFrame: true, saveOverlay: false);
    final ffRes = await fullFrameAnalyzer.analyze(samplePath);
    final ffCodes = ffRes.warnings
        .map((raw) => WarningRecord.fromLegacyText(raw).code)
        .toList();
    expect(ffCodes, contains(WarningRecord.codeFullFrameMode));
    expect(ffCodes, isNot(contains(WarningRecord.codeLegacyRaw)));
  });

  testWidgets('First-launch language picker has working speaker buttons and persists choice',
      (tester) async {
    final localeService = InMemoryLocaleService(savedLocale: null);
    final speechService = FakeSpeechService();

    await tester.pumpWidget(
      SprayCoverageApp(
        imageSelector: FakeImageSelectionService(),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: localeService,
        speechService: speechService,
      ),
    );
    await tester.pumpAndSettle();

    // All 4 languages shown in their own scripts.
    expect(find.text('English'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('తెలుగు'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);

    // Stage 2: one working speaker button per language, no auto-play.
    expect(find.byIcon(Icons.volume_up), findsNWidgets(4));
    expect(speechService.attemptedCalls, isEmpty);

    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Continue'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(localeService.saveCalls, 1);
    expect(localeService.savedLocale?.languageCode, 'hi');
    // Home screen is now in Hindi.
    expect(find.text('फोटो लें'), findsOneWidget);

    // Simulated restart with saved locale skips picker and stays in Hindi.
    await tester.pumpWidget(
      SprayCoverageApp(
        key: UniqueKey(),
        imageSelector: FakeImageSelectionService(),
        analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
        historyRepository: InMemoryHistoryRepository(),
        localeService: localeService,
        speechService: speechService,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('फोटो लें'), findsOneWidget);
    expect(find.text('भाषा'), findsOneWidget);
  });

  testWidgets('Old history entry translates warnings & labelCode, never custom user label',
      (tester) async {
    final presetEntry = HistoryEntry.fromJson(<String, Object?>{
      'id': 'preset1',
      'createdAt': DateTime(2026, 12, 20, 9, 0).toUtc().toIso8601String(),
      'appVersion': '1.0.1+2',
      'coveragePercent': 22.5,
      'stainedPixels': 2250,
      'totalPaperPixels': 10000,
      'blurScore': 200.0,
      'globalBrightness': 150.0,
      'paperBrightness': 180.0,
      'paperAreaPx': 10000.0,
      'paperMinSidePx': 100.0,
      'paperMaxSidePx': 710.0,
      'detectionMethod': 'edges',
      'originalImageRelPath': 'images/preset1_orig.jpg',
      'warnings': <String>[WarningRecord.exactNoReferenceCard],
      'labelCode': LeafLabelCode.topLeaf,
    });
    final customEntry = HistoryEntry.fromJson(<String, Object?>{
      'id': 'custom1',
      'createdAt': DateTime(2026, 12, 21, 9, 0).toUtc().toIso8601String(),
      'appVersion': '1.0.0+1',
      'coveragePercent': 11.0,
      'stainedPixels': 1100,
      'totalPaperPixels': 10000,
      'blurScore': 200.0,
      'globalBrightness': 150.0,
      'paperBrightness': 180.0,
      'paperAreaPx': 10000.0,
      'paperMinSidePx': 100.0,
      'paperMaxSidePx': 710.0,
      'detectionMethod': 'edges',
      'originalImageRelPath': 'images/custom1_orig.jpg',
      'warnings': <String>[WarningRecord.exactNoReferenceCard],
      // User-typed English label (no labelCode) must NEVER be translated.
      'label': 'Top leaf',
    });

    final repo = InMemoryHistoryRepository(initial: <HistoryEntry>[presetEntry, customEntry]);
    await tester.pumpWidget(
      _wrapAtScale(
        HistoryScreen(
          historyRepository: repo,
          speechService: FakeSpeechService(),
        ),
        const Locale('ta'),
        1.0,
      ),
    );
    await tester.pumpAndSettle();

    // Preset code translated into Tamil; user-typed custom label kept verbatim!
    expect(find.text('மேல் இலை'), findsOneWidget);
    expect(find.text('Top leaf'), findsOneWidget);

    // Opening preset entry displays its legacy warning translated into Tamil.
    await tester.tap(find.text('மேல் இலை'));
    await tester.pumpAndSettle();
    final taWarningFinder =
        find.text('நடுநிலை நிற அட்டை வழங்கப்படவில்லை; அதிக மஞ்சள் அல்லது நீல வெளிச்சம் மதிப்பீட்டை மாற்றக்கூடும்.');
    await tester.scrollUntilVisible(
      taWarningFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(taWarningFinder, findsOneWidget);
  });

  testWidgets('No overflow on 360x640 screen with 1.8x text across all 4 languages',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sampleResult = AnalysisResult(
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
      warnings: <String>[WarningRecord.exactNoReferenceCard],
    );

    for (final lang in kSupportedAppLanguages) {
      final speech = FakeSpeechService();
      await tester.pumpWidget(
        _wrapAtScale(
          HomeScreen(
            imageSelector: FakeImageSelectionService(),
            analyzer: const FakeCoverageAnalyzer(simulatedDelay: Duration.zero),
            historyRepository: InMemoryHistoryRepository(),
            speechService: speech,
            currentLocale: lang.locale,
            onLocaleChanged: (_) async {},
          ),
          lang.locale,
          1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Home overflow in ${lang.code}');

      await tester.pumpWidget(
        _wrapAtScale(HowToUseScreen(speechService: speech), lang.locale, 1.8),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'HowToUse overflow in ${lang.code}');

      await tester.pumpWidget(
        _wrapAtScale(
          ResultScreen(
            result: sampleResult,
            originalImagePath: '/nonexistent/a.png',
            speechService: speech,
          ),
          lang.locale,
          1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Result overflow in ${lang.code}');
    }
  });
}
