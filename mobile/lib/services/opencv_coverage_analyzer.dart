import 'dart:io';
import 'dart:isolate';

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../models/analysis_exception.dart';
import '../models/analysis_result.dart';
import 'coverage_analyzer.dart';
import 'cv_config.dart';
import 'cv_coverage.dart';
import 'cv_lighting.dart';
import 'cv_paper_detector.dart';
import 'cv_quality.dart';
import 'cv_segmentation.dart';
import 'cv_visualize.dart';

/// Plain-data request passed into the background isolate (no native Mat pointers).
class _AnalyzeRequest {
  const _AnalyzeRequest({
    required this.imagePath,
    required this.overlayOutputPath,
    required this.fullFrame,
    required this.saveOverlay,
    this.referenceCardBbox,
    this.config = CvAppConfig.defaultConfig,
  });

  final String imagePath;
  final String overlayOutputPath;
  final bool fullFrame;
  final bool saveOverlay;
  final (int, int, int, int)? referenceCardBbox;
  final CvAppConfig config;
}

/// Top-level isolate entry point so all OpenCV work stays off the UI thread.
AnalysisResult _runPipelineInIsolate(_AnalyzeRequest req) {
  final file = File(req.imagePath);
  if (!file.existsSync()) {
    throw AnalysisException(
      AppErrorKind.unreadableFile,
      'Image file not found: ${req.imagePath}',
    );
  }
  if (!FileSystemEntity.isFileSync(req.imagePath)) {
    throw AnalysisException(
      AppErrorKind.unreadableFile,
      'Path is not a file: ${req.imagePath}',
    );
  }

  final raw = cv.imread(req.imagePath, flags: cv.IMREAD_COLOR);
  if (raw.isEmpty) {
    raw.dispose();
    throw AnalysisException(
      AppErrorKind.unreadableFile,
      'Failed to decode image file: ${req.imagePath}',
    );
  }

  final warnings = <String>[];
  bool whiteBalanceApplied = false;
  cv.Mat working = raw;
  cv.Mat? wbMat;
  DetectedPaper? detected;
  cv.Mat? normalized;
  cv.Mat? stainMask;
  cv.Mat? overlay;

  try {
    if (req.referenceCardBbox != null) {
      wbMat = applyReferenceWhiteBalance(
        working,
        req.referenceCardBbox!,
        targetValue: req.config.lighting.referenceCardTarget,
      );
      working = wbMat;
      whiteBalanceApplied = true;
    } else {
      warnings.add(
        'No neutral reference card provided; strong warm/cool lighting casts can shift coverage.',
      );
    }

    final (globalBrightness, blurScore) = checkGlobalQuality(working, req.config.quality);

    if (req.fullFrame) {
      final h = working.rows;
      final w = working.cols;
      detected = DetectedPaper(
        corners: <CornerPoint>[
          const CornerPoint(0, 0),
          CornerPoint((w - 1).toDouble(), 0),
          CornerPoint((w - 1).toDouble(), (h - 1).toDouble()),
          CornerPoint(0, (h - 1).toDouble()),
        ],
        areaPx: (h * w).toDouble(),
        minSidePx: (h < w ? h : w).toDouble(),
        maxSidePx: (h > w ? h : w).toDouble(),
        warpedBgr: working.clone(),
        method: 'full_frame',
        score: 1.0,
      );
      warnings.add(
        'Full-frame mode: paper detection and perspective correction were skipped; '
        'the entire image is assumed to be water-sensitive paper.',
      );
    } else {
      detected = detectPaper(working, req.config.paper);
    }

    if (detected.maxSidePx < req.config.paper.minRecommendedLongSidePx) {
      warnings.add(
        'Detected paper long side is ${detected.maxSidePx.toStringAsFixed(0)} px '
        '(< ${req.config.paper.minRecommendedLongSidePx.toStringAsFixed(0)} px recommended); '
        'very small droplets may be under-detected. Move closer or use a higher-resolution photo.',
      );
    }

    final (paperBrightness, paperBlurScore) = checkPaperQuality(
      detected.warpedBgr,
      req.config.quality,
    );

    normalized = normalizeLighting(detected.warpedBgr, req.config.lighting);
    stainMask = segmentBlueStains(normalized, req.config.segmentation);
    final (stainedPixels, totalPixels, coveragePercent) = calculateCoverage(stainMask);

    String? savedOverlayPath;
    if (req.saveOverlay) {
      final subtitle =
          'Left: flat paper (${detected.method})   |   Right: detected stains   |   '
          "WB: ${whiteBalanceApplied ? 'ref-card' : 'none'}";
      overlay = buildOverlayImage(
        detected.warpedBgr,
        stainMask,
        coveragePercent,
        stainedPixels,
        totalPixels,
        req.config.visualization,
        subtitle: subtitle,
      );
      final outFile = File(req.overlayOutputPath);
      outFile.parent.createSync(recursive: true);
      final ok = cv.imwrite(req.overlayOutputPath, overlay);
      if (!ok) {
        throw AnalysisException(
          AppErrorKind.analysisFailed,
          'Failed to save output image to: ${req.overlayOutputPath}',
        );
      }
      savedOverlayPath = req.overlayOutputPath;
    }

    return AnalysisResult(
      coveragePercent: coveragePercent,
      stainedPixels: stainedPixels,
      totalPaperPixels: totalPixels,
      blurScore: blurScore,
      globalBrightness: globalBrightness,
      paperBrightness: paperBrightness,
      paperAreaPx: detected.areaPx,
      paperMinSidePx: detected.minSidePx,
      paperMaxSidePx: detected.maxSidePx,
      paperCorners: detected.corners,
      warpedWidth: detected.warpedBgr.cols,
      warpedHeight: detected.warpedBgr.rows,
      overlayImagePath: savedOverlayPath,
      outputPath: savedOverlayPath,
      detectionMethod: detected.method,
      paperBlurScore: paperBlurScore,
      whiteBalanceApplied: whiteBalanceApplied,
      warnings: warnings,
      isDemoData: false,
    );
  } finally {
    overlay?.dispose();
    stainMask?.dispose();
    normalized?.dispose();
    detected?.warpedBgr.dispose();
    wbMat?.dispose();
    raw.dispose();
  }
}

/// Real offline analyzer running OpenCV inside a background Dart isolate.
class OpenCvCoverageAnalyzer implements CoverageAnalyzer {
  const OpenCvCoverageAnalyzer({
    this.config = CvAppConfig.defaultConfig,
    this.fullFrame = false,
    this.saveOverlay = true,
    this.referenceCardBbox,
    this.overlayOutputPathOverride,
  });

  final CvAppConfig config;
  final bool fullFrame;
  final bool saveOverlay;
  final (int, int, int, int)? referenceCardBbox;
  final String? overlayOutputPathOverride;

  @override
  Future<AnalysisResult> analyze(String imagePath) async {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final outPath = overlayOutputPathOverride ??
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
            'spray_coverage_overlay_$timestamp.png';

    final request = _AnalyzeRequest(
      imagePath: imagePath,
      overlayOutputPath: outPath,
      fullFrame: fullFrame,
      saveOverlay: saveOverlay,
      referenceCardBbox: referenceCardBbox,
      config: config,
    );

    return Isolate.run(() => _runPipelineInIsolate(request));
  }
}
