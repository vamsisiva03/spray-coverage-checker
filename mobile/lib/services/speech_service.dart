import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Outcome of attempting to speak text in a requested locale.
enum SpeakResultStatus {
  started,
  voiceUnavailable,
  failed,
}

class SpeakResult {
  const SpeakResult(this.status);

  final SpeakResultStatus status;

  bool get ok => status == SpeakResultStatus.started;
}

/// Offline text-to-speech abstraction (easy to mock in widget tests).
abstract class SpeechService {
  /// Whether the user prefers slow speech (persisted across restarts).
  ValueListenable<bool> get slowSpeechListenable;
  bool get slowSpeech;

  /// Whether speech is currently playing.
  ValueListenable<bool> get isSpeakingListenable;

  /// Load persisted preferences (e.g., slow speech toggle).
  Future<void> init();

  /// Toggle slow speech and persist the choice.
  Future<void> setSlowSpeech(bool enabled);

  /// Returns `true` only if an offline voice matching [locale] is installed.
  Future<bool> isOfflineVoiceAvailable(Locale locale);

  /// Speaks [text] strictly in [locale]. Never falls back to another language.
  Future<SpeakResult> speak(String text, Locale locale);

  /// Immediately stops any active speech.
  Future<void> stop();
}

/// Android implementation backed by `flutter_tts` using installed system voices.
class AndroidTtsService implements SpeechService {
  AndroidTtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  final ValueNotifier<bool> _slowSpeech = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);

  static const String _slowSpeechPrefKey = 'voice_slow_speech_enabled';
  static const double _normalRate = 0.45;
  static const double _slowRate = 0.30;

  bool _initialized = false;

  @override
  ValueListenable<bool> get slowSpeechListenable => _slowSpeech;

  @override
  bool get slowSpeech => _slowSpeech.value;

  @override
  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;

  @override
  Future<void> init() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _slowSpeech.value = prefs.getBool(_slowSpeechPrefKey) ?? false;
    } on Object {
      _slowSpeech.value = false;
    }

    if (kIsWeb || !Platform.isAndroid) {
      return;
    }

    try {
      _tts.setStartHandler(() => _isSpeaking.value = true);
      _tts.setCompletionHandler(() => _isSpeaking.value = false);
      _tts.setCancelHandler(() => _isSpeaking.value = false);
      _tts.setErrorHandler((_) => _isSpeaking.value = false);
      await _tts.awaitSpeakCompletion(false);
    } on Object {
      // Ignore handler init issues; speak() handles errors cleanly.
    }
  }

  @override
  Future<void> setSlowSpeech(bool enabled) async {
    _slowSpeech.value = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_slowSpeechPrefKey, enabled);
    } on Object {
      // Keep runtime setting even if persistence fails.
    }
  }

  List<String> _candidateTags(Locale locale) {
    switch (locale.languageCode) {
      case 'ta':
        return const <String>['ta-IN', 'ta'];
      case 'te':
        return const <String>['te-IN', 'te'];
      case 'hi':
        return const <String>['hi-IN', 'hi'];
      case 'en':
      default:
        return const <String>['en-IN', 'en-US', 'en-GB', 'en'];
    }
  }

  Future<String?> _findInstalledVoiceTag(Locale locale) async {
    if (kIsWeb || !Platform.isAndroid) {
      return null;
    }
    final candidates = _candidateTags(locale);
    try {
      for (final tag in candidates) {
        final dynamic available = await _tts.isLanguageAvailable(tag);
        final dynamic installed = await _tts.isLanguageInstalled(tag);
        if (available == true && installed == true) {
          return tag;
        }
      }
      // Some Android TTS engines return false/null on isLanguageInstalled even
      // for preinstalled voices; cross-check getVoices locale prefixes safely.
      final dynamic rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        for (final tag in candidates) {
          final lowerTag = tag.toLowerCase();
          for (final v in rawVoices) {
            if (v is Map) {
              final vLocale = (v['locale'] ?? '').toString().replaceAll('_', '-').toLowerCase();
              final networkRequired = (v['network_required'] ?? v['networkRequired']) == true ||
                  v['network_required']?.toString() == '1';
              final features = (v['features'] ?? '').toString().toLowerCase();
              final notInstalled = features.contains('notinstalled');
              if (!networkRequired &&
                  !notInstalled &&
                  (vLocale == lowerTag || vLocale.startsWith('${locale.languageCode}-'))) {
                return vLocale;
              }
            }
          }
        }
      }
    } on Object {
      return null;
    }
    return null;
  }

  @override
  Future<bool> isOfflineVoiceAvailable(Locale locale) async {
    await init();
    final tag = await _findInstalledVoiceTag(locale);
    return tag != null;
  }

  @override
  Future<SpeakResult> speak(String text, Locale locale) async {
    await init();
    if (text.trim().isEmpty) {
      return const SpeakResult(SpeakResultStatus.failed);
    }

    // Never silently fall back to another language if the offline voice is missing.
    final tag = await _findInstalledVoiceTag(locale);
    if (tag == null) {
      _isSpeaking.value = false;
      return const SpeakResult(SpeakResultStatus.voiceUnavailable);
    }

    try {
      await _tts.stop();
      final setRes = await _tts.setLanguage(tag);
      if (setRes == 0) {
        _isSpeaking.value = false;
        return const SpeakResult(SpeakResultStatus.voiceUnavailable);
      }
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(_slowSpeech.value ? _slowRate : _normalRate);
      final speakRes = await _tts.speak(text);
      if (speakRes == 1) {
        _isSpeaking.value = true;
        return const SpeakResult(SpeakResultStatus.started);
      }
      _isSpeaking.value = false;
      return const SpeakResult(SpeakResultStatus.failed);
    } on Object {
      _isSpeaking.value = false;
      return const SpeakResult(SpeakResultStatus.failed);
    }
  }

  @override
  Future<void> stop() async {
    _isSpeaking.value = false;
    if (kIsWeb || !Platform.isAndroid) {
      return;
    }
    try {
      await _tts.stop();
    } on Object {
      // Ignore stop failures cleanly.
    }
  }
}
