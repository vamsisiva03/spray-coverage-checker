import 'analysis_result.dart';
import 'warning_record.dart';

/// Current app version stored with each saved history entry (matches pubspec.yaml).
const String kAppVersion = '1.2.0+4';

/// Immutable record stored in `history.json`.
///
/// Image paths are stored **relative** to the history folder (for example,
/// `images/<id>_orig.jpg` and `images/<id>_overlay.png`), never absolute paths.
/// Warning codes/params are stored in [warningRecords] so history displays in
/// the active language, while [warnings] stays readable for older entries.
/// Preset leaf positions use [labelCode]; user-typed text uses [label] and is
/// never translated.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.createdAt,
    required this.appVersion,
    required this.coveragePercent,
    required this.stainedPixels,
    required this.totalPaperPixels,
    required this.blurScore,
    required this.globalBrightness,
    required this.paperBrightness,
    required this.paperAreaPx,
    required this.paperMinSidePx,
    required this.paperMaxSidePx,
    required this.detectionMethod,
    required this.originalImageRelPath,
    this.overlayImageRelPath,
    this.warpedWidth,
    this.warpedHeight,
    this.paperBlurScore,
    this.whiteBalanceApplied = false,
    this.warnings = const <String>[],
    this.warningRecords = const <WarningRecord>[],
    this.label,
    this.labelCode,
  });

  final String id;
  final DateTime createdAt;
  final String appVersion;
  final double coveragePercent;
  final int stainedPixels;
  final int totalPaperPixels;
  final double blurScore;
  final double globalBrightness;
  final double paperBrightness;
  final double paperAreaPx;
  final double paperMinSidePx;
  final double paperMaxSidePx;
  final String detectionMethod;
  final String originalImageRelPath;
  final String? overlayImageRelPath;
  final int? warpedWidth;
  final int? warpedHeight;
  final double? paperBlurScore;
  final bool whiteBalanceApplied;
  final List<String> warnings;
  final List<WarningRecord> warningRecords;
  final String? label;
  final String? labelCode;

  /// Returns structured records, deriving them from legacy [warnings] if absent.
  List<WarningRecord> get effectiveWarningRecords {
    if (warningRecords.isNotEmpty) {
      return warningRecords;
    }
    return warnings.map(WarningRecord.fromLegacyText).toList(growable: false);
  }

  HistoryEntry copyWith({
    String? label,
    bool clearLabel = false,
    String? labelCode,
    bool clearLabelCode = false,
  }) {
    return HistoryEntry(
      id: id,
      createdAt: createdAt,
      appVersion: appVersion,
      coveragePercent: coveragePercent,
      stainedPixels: stainedPixels,
      totalPaperPixels: totalPaperPixels,
      blurScore: blurScore,
      globalBrightness: globalBrightness,
      paperBrightness: paperBrightness,
      paperAreaPx: paperAreaPx,
      paperMinSidePx: paperMinSidePx,
      paperMaxSidePx: paperMaxSidePx,
      detectionMethod: detectionMethod,
      originalImageRelPath: originalImageRelPath,
      overlayImageRelPath: overlayImageRelPath,
      warpedWidth: warpedWidth,
      warpedHeight: warpedHeight,
      paperBlurScore: paperBlurScore,
      whiteBalanceApplied: whiteBalanceApplied,
      warnings: warnings,
      warningRecords: warningRecords,
      label: clearLabel ? null : (label ?? this.label),
      labelCode: clearLabelCode ? null : (labelCode ?? this.labelCode),
    );
  }

  /// Rebuild an [AnalysisResult] with resolved absolute image paths for display.
  AnalysisResult toAnalysisResult({String? resolvedOverlayPath}) {
    return AnalysisResult(
      coveragePercent: coveragePercent,
      stainedPixels: stainedPixels,
      totalPaperPixels: totalPaperPixels,
      blurScore: blurScore,
      globalBrightness: globalBrightness,
      paperBrightness: paperBrightness,
      paperAreaPx: paperAreaPx,
      paperMinSidePx: paperMinSidePx,
      paperMaxSidePx: paperMaxSidePx,
      paperCorners: const <CornerPoint>[],
      warpedWidth: warpedWidth,
      warpedHeight: warpedHeight,
      overlayImagePath: resolvedOverlayPath,
      detectionMethod: detectionMethod,
      paperBlurScore: paperBlurScore,
      whiteBalanceApplied: whiteBalanceApplied,
      warnings: warnings,
      isDemoData: false,
    );
  }

  factory HistoryEntry.fromResult({
    required String id,
    required DateTime createdAt,
    required String appVersion,
    required AnalysisResult result,
    required String originalImageRelPath,
    String? overlayImageRelPath,
    String? label,
    String? labelCode,
  }) {
    final records = result.warnings
        .map(WarningRecord.fromLegacyText)
        .toList(growable: false);
    return HistoryEntry(
      id: id,
      createdAt: createdAt,
      appVersion: appVersion,
      coveragePercent: result.coveragePercent,
      stainedPixels: result.stainedPixels,
      totalPaperPixels: result.totalPaperPixels,
      blurScore: result.blurScore,
      globalBrightness: result.globalBrightness,
      paperBrightness: result.paperBrightness,
      paperAreaPx: result.paperAreaPx,
      paperMinSidePx: result.paperMinSidePx,
      paperMaxSidePx: result.paperMaxSidePx,
      detectionMethod: result.detectionMethod,
      originalImageRelPath: originalImageRelPath,
      overlayImageRelPath: overlayImageRelPath,
      warpedWidth: result.warpedWidth,
      warpedHeight: result.warpedHeight,
      paperBlurScore: result.paperBlurScore,
      whiteBalanceApplied: result.whiteBalanceApplied,
      warnings: List<String>.unmodifiable(result.warnings),
      warningRecords: List<WarningRecord>.unmodifiable(records),
      label: labelCode != null ? null : label,
      labelCode: labelCode,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'appVersion': appVersion,
      'coveragePercent': coveragePercent,
      'stainedPixels': stainedPixels,
      'totalPaperPixels': totalPaperPixels,
      'blurScore': blurScore,
      'globalBrightness': globalBrightness,
      'paperBrightness': paperBrightness,
      'paperAreaPx': paperAreaPx,
      'paperMinSidePx': paperMinSidePx,
      'paperMaxSidePx': paperMaxSidePx,
      'detectionMethod': detectionMethod,
      'originalImageRelPath': originalImageRelPath,
      'overlayImageRelPath': overlayImageRelPath,
      'warpedWidth': warpedWidth,
      'warpedHeight': warpedHeight,
      'paperBlurScore': paperBlurScore,
      'whiteBalanceApplied': whiteBalanceApplied,
      'warnings': warnings,
      'warningRecords': warningRecords.map((r) => r.toJson()).toList(growable: false),
      'label': label,
      'labelCode': labelCode,
    };
  }

  factory HistoryEntry.fromJson(Map<String, Object?> json) {
    final rawWarnings = json['warnings'];
    final warnings = rawWarnings is List
        ? rawWarnings.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    final rawRecords = json['warningRecords'];
    final warningRecords = rawRecords is List
        ? rawRecords
            .map((e) => WarningRecord.fromJson(Map<String, Object?>.from(e as Map)))
            .toList(growable: false)
        : warnings.map(WarningRecord.fromLegacyText).toList(growable: false);

    return HistoryEntry(
      id: json['id']! as String,
      createdAt: DateTime.parse(json['createdAt']! as String).toLocal(),
      appVersion: (json['appVersion'] as String?) ?? 'unknown',
      coveragePercent: (json['coveragePercent']! as num).toDouble(),
      stainedPixels: (json['stainedPixels']! as num).toInt(),
      totalPaperPixels: (json['totalPaperPixels']! as num).toInt(),
      blurScore: (json['blurScore']! as num).toDouble(),
      globalBrightness: (json['globalBrightness']! as num).toDouble(),
      paperBrightness: (json['paperBrightness']! as num).toDouble(),
      paperAreaPx: (json['paperAreaPx']! as num).toDouble(),
      paperMinSidePx: (json['paperMinSidePx']! as num).toDouble(),
      paperMaxSidePx: (json['paperMaxSidePx']! as num).toDouble(),
      detectionMethod: json['detectionMethod']! as String,
      originalImageRelPath: json['originalImageRelPath']! as String,
      overlayImageRelPath: json['overlayImageRelPath'] as String?,
      warpedWidth: (json['warpedWidth'] as num?)?.toInt(),
      warpedHeight: (json['warpedHeight'] as num?)?.toInt(),
      paperBlurScore: (json['paperBlurScore'] as num?)?.toDouble(),
      whiteBalanceApplied: (json['whiteBalanceApplied'] as bool?) ?? false,
      warnings: warnings,
      warningRecords: warningRecords,
      label: json['label'] as String?,
      labelCode: json['labelCode'] as String?,
    );
  }
}
