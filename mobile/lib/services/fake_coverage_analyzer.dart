import '../models/analysis_result.dart';
import 'coverage_analyzer.dart';

/// Temporary demo implementation returning fixed placeholder values.
///
/// Always sets [AnalysisResult.isDemoData] to `true` so the Result screen
/// prominently warns the user that the number is NOT a real measurement.
class FakeCoverageAnalyzer implements CoverageAnalyzer {
  const FakeCoverageAnalyzer({
    this.simulatedDelay = const Duration(milliseconds: 900),
  });

  final Duration simulatedDelay;

  @override
  Future<AnalysisResult> analyze(String imagePath) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    const totalPaperPixels = 360000;
    const stainedPixels = 88200;

    return AnalysisResult(
      coveragePercent: (stainedPixels / totalPaperPixels) * 100.0,
      stainedPixels: stainedPixels,
      totalPaperPixels: totalPaperPixels,
      blurScore: 280.4,
      globalBrightness: 148.2,
      paperBrightness: 176.5,
      paperAreaPx: 360000.0,
      paperMinSidePx: 500.0,
      paperMaxSidePx: 720.0,
      paperCorners: const <CornerPoint>[
        CornerPoint(100, 120),
        CornerPoint(820, 120),
        CornerPoint(820, 620),
        CornerPoint(100, 620),
      ],
      warpedImagePath: imagePath,
      normalizedImagePath: null,
      stainMaskPath: null,
      overlayImagePath: null,
      warpedWidth: 720,
      warpedHeight: 500,
      detectionMethod: 'demo_placeholder',
      paperBlurScore: 0.142,
      whiteBalanceApplied: false,
      warnings: const <String>[
        'DEMO DATA: This result is a placeholder, not a real spray measurement.',
        'Detected paper long side is 720 px (< 1500 px recommended); very small droplets may be missed.',
        'No neutral reference card detected; strong warm or cool light can shift coverage.',
      ],
      outputPath: null,
      isDemoData: true,
    );
  }
}
