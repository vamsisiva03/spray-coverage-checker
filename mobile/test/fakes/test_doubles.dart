import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/models/history_entry.dart';
import 'package:spray_coverage_checker/services/coverage_analyzer.dart';
import 'package:spray_coverage_checker/services/history_repository.dart';
import 'package:spray_coverage_checker/services/image_selection_service.dart';
import 'package:spray_coverage_checker/services/locale_service.dart';
import 'package:spray_coverage_checker/services/speech_service.dart';

/// Controllable fake image selector for widget tests.
class FakeImageSelectionService implements ImageSelectionService {
  FakeImageSelectionService({
    this.cameraPath,
    this.galleryPath,
    this.lostImagePath,
    this.errorToThrow,
  });

  String? cameraPath;
  String? galleryPath;
  String? lostImagePath;
  AnalysisException? errorToThrow;
  int cameraCalls = 0;

  @override
  Future<String?> pickFromCamera() async {
    cameraCalls += 1;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return cameraPath;
  }

  @override
  Future<String?> pickFromGallery() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return galleryPath;
  }

  @override
  Future<String?> retrieveLostImage() async {
    return lostImagePath;
  }
}

/// Analyzer that fails a configurable number of times before succeeding.
class FlakyFakeAnalyzer implements CoverageAnalyzer {
  FlakyFakeAnalyzer({
    required this.failCount,
    required this.delegate,
    this.errorMessage = 'Temporary failure while checking photo.',
  });

  final int failCount;
  final CoverageAnalyzer delegate;
  final String errorMessage;
  int calls = 0;

  @override
  Future<AnalysisResult> analyze(String imagePath) async {
    calls += 1;
    if (calls <= failCount) {
      throw AnalysisException(AppErrorKind.analysisFailed, errorMessage);
    }
    return delegate.analyze(imagePath);
  }
}

/// Simple in-memory HistoryRepository for fast widget tests.
class InMemoryHistoryRepository implements HistoryRepository {
  InMemoryHistoryRepository({List<HistoryEntry>? initial, this.failOnSave = false})
      : _entries = List<HistoryEntry>.from(initial ?? const <HistoryEntry>[]);

  final List<HistoryEntry> _entries;
  bool failOnSave;
  int saveCalls = 0;

  @override
  Future<List<HistoryEntry>> listEntries() async {
    final copy = List<HistoryEntry>.from(_entries)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  @override
  Future<HistoryEntry> saveResult({
    required String entryId,
    required AnalysisResult result,
    required String originalImagePath,
    String? label,
    String? labelCode,
    DateTime? createdAt,
  }) async {
    saveCalls += 1;
    if (failOnSave) {
      throw const FileSystemException('Simulated low storage');
    }
    for (final existing in _entries) {
      if (existing.id == entryId) {
        return existing;
      }
    }
    final entry = HistoryEntry.fromResult(
      id: entryId,
      createdAt: createdAt ?? DateTime.now(),
      appVersion: kAppVersion,
      result: result,
      originalImageRelPath: 'images/${entryId}_orig.png',
      overlayImageRelPath: result.overlayImagePath == null ? null : 'images/${entryId}_overlay.png',
      label: labelCode != null ? null : label,
      labelCode: labelCode,
    );
    _entries.insert(0, entry);
    return entry;
  }

  @override
  Future<HistoryEntry> updateLabel(
    String entryId, {
    String? label,
    String? labelCode,
  }) async {
    final index = _entries.indexWhere((e) => e.id == entryId);
    if (index < 0) {
      throw StateError('Not found: $entryId');
    }
    final cleanCode =
        (labelCode == null || labelCode.trim().isEmpty) ? null : labelCode.trim();
    final cleanLabel =
        cleanCode != null ? null : ((label == null || label.trim().isEmpty) ? null : label.trim());
    final updated = _entries[index].copyWith(
      label: cleanLabel,
      clearLabel: cleanLabel == null,
      labelCode: cleanCode,
      clearLabelCode: cleanCode == null,
    );
    _entries[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    _entries.removeWhere((e) => e.id == entryId);
  }

  @override
  Future<void> deleteAll() async {
    _entries.clear();
  }

  @override
  Future<String?> resolveImagePath(String? relPath) async => relPath;
}

/// In-memory LocaleService for fast widget tests.
class InMemoryLocaleService implements LocaleService {
  InMemoryLocaleService({this.savedLocale = const Locale('en')});

  Locale? savedLocale;
  int saveCalls = 0;

  @override
  Future<Locale?> loadSavedLocale() async => savedLocale;

  @override
  Future<void> saveLocale(Locale locale) async {
    saveCalls += 1;
    savedLocale = locale;
  }
}

/// Recorded call to [FakeSpeechService.speak].
class RecordedSpeechCall {
  const RecordedSpeechCall({
    required this.text,
    required this.locale,
    required this.slowSpeech,
  });

  final String text;
  final Locale locale;
  final bool slowSpeech;
}

/// Controllable fake SpeechService for offline voice guide widget tests.
class FakeSpeechService implements SpeechService {
  FakeSpeechService({
    Set<String>? availableLanguageCodes,
    bool initialSlowSpeech = false,
    this.failAll = false,
  })  : availableLanguageCodes =
            availableLanguageCodes ?? <String>{'en', 'ta', 'te', 'hi'},
        _slowSpeech = ValueNotifier<bool>(initialSlowSpeech);

  final Set<String> availableLanguageCodes;
  bool failAll;
  final ValueNotifier<bool> _slowSpeech;
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);

  int initCalls = 0;
  int stopCalls = 0;
  final List<RecordedSpeechCall> speakCalls = <RecordedSpeechCall>[];
  final List<RecordedSpeechCall> attemptedCalls = <RecordedSpeechCall>[];

  @override
  ValueListenable<bool> get slowSpeechListenable => _slowSpeech;

  @override
  bool get slowSpeech => _slowSpeech.value;

  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  @override
  Future<void> init() async {
    initCalls += 1;
  }

  @override
  Future<void> setSlowSpeech(bool enabled) async {
    _slowSpeech.value = enabled;
  }

  @override
  Future<bool> isOfflineVoiceAvailable(Locale locale) async {
    return availableLanguageCodes.contains(locale.languageCode);
  }

  @override
  Future<SpeakResult> speak(String text, Locale locale) async {
    attemptedCalls.add(
      RecordedSpeechCall(text: text, locale: locale, slowSpeech: _slowSpeech.value),
    );
    if (failAll) {
      _isSpeaking.value = false;
      return const SpeakResult(SpeakResultStatus.failed);
    }
    if (!availableLanguageCodes.contains(locale.languageCode)) {
      _isSpeaking.value = false;
      return const SpeakResult(SpeakResultStatus.voiceUnavailable);
    }
    speakCalls.add(
      RecordedSpeechCall(text: text, locale: locale, slowSpeech: _slowSpeech.value),
    );
    _isSpeaking.value = true;
    return const SpeakResult(SpeakResultStatus.started);
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
    _isSpeaking.value = false;
  }
}
