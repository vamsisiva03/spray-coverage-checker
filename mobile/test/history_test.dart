import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spray_coverage_checker/l10n/app_localizations.dart';
import 'package:spray_coverage_checker/l10n/app_localizations_en.dart';
import 'package:spray_coverage_checker/l10n/supported_locales.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/models/history_entry.dart';
import 'package:spray_coverage_checker/screens/history_screen.dart';
import 'package:spray_coverage_checker/screens/preview_screen.dart';
import 'package:spray_coverage_checker/services/coverage_analyzer.dart';
import 'package:spray_coverage_checker/services/history_repository.dart';

import 'fakes/test_doubles.dart';

final AppLocalizationsEn _en = AppLocalizationsEn();

Widget _wrapLocalized(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: kSupportedLocales,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: child,
  );
}

AnalysisResult _makeRealResult({
  double coverage = 25.34,
  String? overlayPath,
  List<String> warnings = const <String>[
    'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.',
  ],
}) {
  return AnalysisResult(
    coveragePercent: coverage,
    stainedPixels: 2534,
    totalPaperPixels: 10000,
    blurScore: 220.0,
    globalBrightness: 160.0,
    paperBrightness: 185.0,
    paperAreaPx: 10000.0,
    paperMinSidePx: 100.0,
    paperMaxSidePx: 100.0,
    paperCorners: const <CornerPoint>[],
    warpedWidth: 100,
    warpedHeight: 100,
    overlayImagePath: overlayPath,
    detectionMethod: 'edges',
    paperBlurScore: 0.12,
    warnings: warnings,
    isDemoData: false,
  );
}

class _StaticAnalyzer implements CoverageAnalyzer {
  const _StaticAnalyzer(this.result);
  final AnalysisResult result;

  @override
  Future<AnalysisResult> analyze(String imagePath) async => result;
}

void main() {
  late Directory tempDir;
  late Directory historyDir;
  late File srcOrig;
  late File srcOverlay;
  late FileHistoryRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('wsp_history_test_');
    historyDir = Directory('${tempDir.path}${Platform.pathSeparator}spray_history');
    srcOrig = File('${tempDir.path}${Platform.pathSeparator}orig.jpg')
      ..writeAsBytesSync(<int>[1, 2, 3, 4]);
    srcOverlay = File('${tempDir.path}${Platform.pathSeparator}overlay.png')
      ..writeAsBytesSync(<int>[5, 6, 7, 8]);
    repo = FileHistoryRepository(baseDirProvider: () async => historyDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('FileHistoryRepository', () {
    test('stores relative image paths, appVersion, warningRecords, and sorts newest first',
        () async {
      await repo.saveResult(
        entryId: 'older',
        result: _makeRealResult(coverage: 10.0, overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
        createdAt: DateTime(2026, 12, 20, 9, 0),
      );
      await repo.saveResult(
        entryId: 'newer',
        result: _makeRealResult(coverage: 30.5, overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
        createdAt: DateTime(2026, 12, 25, 14, 30),
        labelCode: 'top_leaf',
      );

      final entries = await repo.listEntries();
      expect(entries.length, 2);
      expect(entries[0].id, 'newer');
      expect(entries[1].id, 'older');
      expect(entries[0].appVersion, kAppVersion);
      expect(entries[0].labelCode, 'top_leaf');
      expect(entries[0].label, isNull);
      expect(entries[0].warningRecords.single.code, 'no_reference_card');

      final rawJson =
          await File('${historyDir.path}${Platform.pathSeparator}history.json').readAsString();
      expect(rawJson.contains(tempDir.path.replaceAll('\\', '\\\\')), isFalse);
      expect(rawJson.contains(tempDir.path), isFalse);
      expect(entries[0].originalImageRelPath, 'images/newer_orig.jpg');
      expect(entries[0].overlayImageRelPath, 'images/newer_overlay.png');
    });

    test('saveResult is idempotent and updateLabel edits in place', () async {
      final res = _makeRealResult(coverage: 18.2, overlayPath: srcOverlay.path);
      await repo.saveResult(entryId: 'dup1', result: res, originalImagePath: srcOrig.path);
      await repo.saveResult(entryId: 'dup1', result: res, originalImagePath: srcOrig.path);
      await repo.updateLabel('dup1', label: 'Row 4 east');

      var entries = await repo.listEntries();
      expect(entries.length, 1);
      expect(entries.single.label, 'Row 4 east');
      expect(entries.single.labelCode, isNull);

      await repo.updateLabel('dup1', labelCode: 'bottom_leaf');
      entries = await repo.listEntries();
      expect(entries.length, 1);
      expect(entries.single.labelCode, 'bottom_leaf');
      expect(entries.single.label, isNull);
    });

    test('concurrent saves and deletes do not lose entries', () async {
      final res = _makeRealResult(overlayPath: srcOverlay.path);
      await Future.wait<HistoryEntry>(<Future<HistoryEntry>>[
        for (int i = 0; i < 6; i++)
          repo.saveResult(
            entryId: 'c_$i',
            result: res,
            originalImagePath: srcOrig.path,
            createdAt: DateTime(2026, 12, 25, 10, i),
          ),
      ]);
      expect((await repo.listEntries()).length, 6);

      await Future.wait<void>(<Future<void>>[
        repo.deleteEntry('c_0'),
        repo.deleteEntry('c_2'),
      ]);
      final remaining = await repo.listEntries();
      expect(remaining.length, 4);
      expect(remaining.map((e) => e.id).toSet(), <String>{'c_1', 'c_3', 'c_4', 'c_5'});
    });

    test('corrupt history.json is backed up instead of silently overwritten', () async {
      await historyDir.create(recursive: true);
      final indexFile = File('${historyDir.path}${Platform.pathSeparator}history.json');
      const corruptContent = '{ not valid json ]]]';
      await indexFile.writeAsString(corruptContent);

      HistoryCorruptException? caught;
      try {
        await repo.listEntries();
      } on HistoryCorruptException catch (exc) {
        caught = exc;
      }

      expect(caught, isNotNull);
      final backupFile = File(caught!.backupPath);
      expect(await backupFile.exists(), isTrue);
      expect(await backupFile.readAsString(), corruptContent);

      await repo.saveResult(
        entryId: 'after_backup',
        result: _makeRealResult(overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
      );
      expect(await backupFile.readAsString(), corruptContent);
      final freshEntries = await repo.listEntries();
      expect(freshEntries.map((e) => e.id).toList(), <String>['after_backup']);
    });

    test('deleteEntry removes copied files and handles missing files', () async {
      final entry = await repo.saveResult(
        entryId: 'del1',
        result: _makeRealResult(overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
      );
      final origPath = (await repo.resolveImagePath(entry.originalImageRelPath))!;
      final ovPath = (await repo.resolveImagePath(entry.overlayImageRelPath))!;
      await File(origPath).delete();
      await repo.deleteEntry('del1');

      expect(await repo.listEntries(), isEmpty);
      expect(File(ovPath).existsSync(), isFalse);
    });

    test('deleteAll clears json and removes all image files', () async {
      await repo.saveResult(
        entryId: 'a1',
        result: _makeRealResult(overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
      );
      await repo.saveResult(
        entryId: 'a2',
        result: _makeRealResult(overlayPath: srcOverlay.path),
        originalImagePath: srcOrig.path,
      );

      await repo.deleteAll();
      expect(await repo.listEntries(), isEmpty);
      final imagesDir = Directory('${historyDir.path}${Platform.pathSeparator}images');
      expect(await imagesDir.list().toList(), isEmpty);
    });

    test('JSON round-trip preserves all fields including legacy entries', () {
      final legacyJson = <String, Object?>{
        'id': 'legacy1',
        'createdAt': DateTime(2026, 12, 20, 10, 0).toUtc().toIso8601String(),
        'appVersion': '1.0.0+1',
        'coveragePercent': 42.75,
        'stainedPixels': 4275,
        'totalPaperPixels': 10000,
        'blurScore': 200.0,
        'globalBrightness': 150.0,
        'paperBrightness': 180.0,
        'paperAreaPx': 10000.0,
        'paperMinSidePx': 100.0,
        'paperMaxSidePx': 720.0,
        'detectionMethod': 'edges',
        'originalImageRelPath': 'images/legacy1_orig.jpg',
        'warnings': <String>[
          'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.',
          'Detected paper long side is 720 px (< 1500 px recommended); very small droplets may be under-detected. Move closer or use a higher-resolution photo.',
        ],
        'label': 'Top leaf',
      };
      final decoded = HistoryEntry.fromJson(
        Map<String, Object?>.from(jsonDecode(jsonEncode(legacyJson)) as Map),
      );
      expect(decoded.appVersion, '1.0.0+1');
      expect(decoded.label, 'Top leaf');
      expect(decoded.labelCode, isNull);
      expect(decoded.effectiveWarningRecords.length, 2);
      expect(decoded.effectiveWarningRecords[0].code, 'no_reference_card');
      expect(decoded.effectiveWarningRecords[1].code, 'paper_long_side_low');
      expect(decoded.effectiveWarningRecords[1].params['longSide'], '720');
    });
  });

  group('History UI widgets', () {
    testWidgets('History lists newest first, opens full Result, edits label, deletes',
        (tester) async {
      final memRepo = InMemoryHistoryRepository(
        initial: <HistoryEntry>[
          HistoryEntry.fromResult(
            id: 'h1',
            createdAt: DateTime(2026, 12, 20, 8, 0),
            appVersion: kAppVersion,
            result: _makeRealResult(coverage: 12.34),
            originalImageRelPath: 'missing_1.jpg',
          ),
          HistoryEntry.fromResult(
            id: 'h2',
            createdAt: DateTime(2026, 12, 26, 9, 30),
            appVersion: kAppVersion,
            result: _makeRealResult(coverage: 44.50),
            originalImageRelPath: 'missing_2.jpg',
            labelCode: 'bottom_leaf',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapLocalized(
          HistoryScreen(
            historyRepository: memRepo,
            speechService: FakeSpeechService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final newestY = tester.getTopLeft(find.text('44.50%')).dy;
      final olderY = tester.getTopLeft(find.text('12.34%')).dy;
      expect(newestY, lessThan(olderY));
      expect(find.text(_en.quickLabelBottomLeaf), findsOneWidget);

      await tester.tap(find.text('44.50%'));
      await tester.pumpAndSettle();
      expect(find.text(_en.demoBannerTitle), findsNothing);
      expect(find.text('${_en.appVersionLabel}: $kAppVersion'), findsOneWidget);

      await tester.tap(find.text(_en.editLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_en.quickLabelTopLeaf));
      await tester.pump();
      await tester.tap(find.text(_en.saveLabel));
      await tester.pumpAndSettle();
      expect(find.text(_en.quickLabelTopLeaf), findsOneWidget);
      final updated = (await memRepo.listEntries()).firstWhere((e) => e.id == 'h2');
      expect(updated.labelCode, 'top_leaf');
      expect((await memRepo.listEntries()).length, 2);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(_en.quickLabelTopLeaf), findsOneWidget);

      await tester.tap(find.byTooltip(_en.delete).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_en.delete));
      await tester.pumpAndSettle();
      expect(find.text('44.50%'), findsNothing);
      expect(find.text('12.34%'), findsOneWidget);

      await tester.tap(find.byTooltip(_en.deleteAll));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_en.deleteAll));
      await tester.pumpAndSettle();
      expect(find.text(_en.historyEmptyTitle), findsOneWidget);
    });

    testWidgets('Save failure (low storage) still shows real Result with warning',
        (tester) async {
      final failingRepo = InMemoryHistoryRepository(failOnSave: true);
      final validPngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      );
      final validFile = File('${tempDir.path}${Platform.pathSeparator}one_px.png')
        ..writeAsBytesSync(validPngBytes);

      await tester.pumpWidget(
        _wrapLocalized(
          PreviewScreen(
            imagePath: validFile.path,
            analyzer: _StaticAnalyzer(_makeRealResult(coverage: 31.25)),
            imageSelector: FakeImageSelectionService(),
            historyRepository: failingRepo,
            speechService: FakeSpeechService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(_en.analyze));
      await tester.pumpAndSettle();

      expect(failingRepo.saveCalls, 1);
      expect(find.text('31.25%'), findsOneWidget);
      final warningFinder = find.text(_en.historySaveFailedWarning);
      await tester.scrollUntilVisible(
        warningFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(warningFinder, findsOneWidget);
    });
  });
}
