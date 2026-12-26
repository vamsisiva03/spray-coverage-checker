/// Structured warning stored in history and rendered in the active language.
///
/// Keeping warning codes and numeric parameters separate from translated text
/// lets saved tests re-render in any language without modifying the OpenCV
/// analyzer code.
class WarningRecord {
  const WarningRecord({
    required this.code,
    this.params = const <String, String>{},
  });

  final String code;
  final Map<String, String> params;

  static const String codeNoReferenceCard = 'no_reference_card';
  static const String codeFullFrameMode = 'full_frame_mode';
  static const String codePaperLongSideLow = 'paper_long_side_low';
  static const String codeHistorySaveFailed = 'history_save_failed';
  static const String codeHistoryCorrupt = 'history_corrupt';
  static const String codeLegacyRaw = 'legacy_raw';

  // Exact strings produced by `OpenCvCoverageAnalyzer` (tested against live output).
  static const String exactNoReferenceCard =
      'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.';
  static const String exactFullFrameMode =
      'Full-frame mode: paper detection and perspective correction were skipped; '
      'the entire image is assumed to be water-sensitive paper.';
  static final RegExp _paperLongSideLowPattern = RegExp(
    r'^Detected paper long side is (\d+(?:\.\d+)?) px '
    r'\(< (\d+(?:\.\d+)?) px recommended\); '
    r'very small droplets may be under-detected\. Move closer or use a higher-resolution photo\.$',
  );
  static final RegExp _historyCorruptPattern = RegExp(
    r'^Saved history file could not be read\. A backup copy was kept at (.+)\.$',
  );

  /// Convert a raw warning string (from analyzer or legacy history.json) into
  /// a structured [WarningRecord]. Unknown strings keep their original text.
  factory WarningRecord.fromLegacyText(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed == exactNoReferenceCard) {
      return const WarningRecord(code: codeNoReferenceCard);
    }
    if (trimmed == exactFullFrameMode) {
      return const WarningRecord(code: codeFullFrameMode);
    }
    final lowMatch = _paperLongSideLowPattern.firstMatch(trimmed);
    if (lowMatch != null) {
      return WarningRecord(
        code: codePaperLongSideLow,
        params: <String, String>{
          'longSide': lowMatch.group(1)!,
          'recommended': lowMatch.group(2)!,
        },
      );
    }
    final corruptMatch = _historyCorruptPattern.firstMatch(trimmed);
    if (corruptMatch != null) {
      return WarningRecord(
        code: codeHistoryCorrupt,
        params: <String, String>{'backupPath': corruptMatch.group(1)!},
      );
    }
    return WarningRecord(
      code: codeLegacyRaw,
      params: <String, String>{'text': rawText},
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'code': code,
        'params': params,
      };

  factory WarningRecord.fromJson(Map<String, Object?> json) {
    final rawParams = json['params'];
    final params = <String, String>{};
    if (rawParams is Map) {
      for (final entry in rawParams.entries) {
        params[entry.key.toString()] = entry.value.toString();
      }
    }
    return WarningRecord(
      code: json['code']! as String,
      params: params,
    );
  }
}
