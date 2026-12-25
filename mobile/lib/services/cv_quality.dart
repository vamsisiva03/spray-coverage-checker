import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../models/analysis_exception.dart';
import 'cv_config.dart';

/// Mirrors Python `src/spray_coverage/quality.py`.
double computeMeanBrightness(cv.Mat imageBgr) {
  final gray = cv.cvtColor(imageBgr, cv.COLOR_BGR2GRAY);
  try {
    final (mean, stddev) = cv.meanStdDev(gray);
    // Avoid unused warning while keeping explicit Scalar values clean.
    assert(stddev.val1 >= 0);
    return mean.val1;
  } finally {
    gray.dispose();
  }
}

double computeBlurScore(cv.Mat imageBgr, {int maxDim = 800}) {
  final h = imageBgr.rows;
  final w = imageBgr.cols;
  final scale = math.min(1.0, maxDim / math.max(h, w).toDouble());

  cv.Mat? resized;
  final cv.Mat target = scale < 1.0
      ? (resized = cv.resize(
          imageBgr,
          (math.max(1, (w * scale).round()), math.max(1, (h * scale).round())),
          interpolation: cv.INTER_AREA,
        ))
      : imageBgr;

  final gray = cv.cvtColor(target, cv.COLOR_BGR2GRAY);
  final lap = cv.laplacian(gray, cv.MatType.CV_64FC1.value);
  try {
    final (_, stddev) = cv.meanStdDev(lap);
    return stddev.val1 * stddev.val1;
  } finally {
    lap.dispose();
    gray.dispose();
    resized?.dispose();
  }
}

(double, double) checkGlobalQuality(cv.Mat imageBgr, QualityConfig cfg) {
  final brightness = computeMeanBrightness(imageBgr);
  if (brightness < cfg.minGlobalBrightness) {
    throw AnalysisException(
      AppErrorKind.tooDark,
      'Image is too dark (mean brightness ${brightness.toStringAsFixed(1)} < '
      '${cfg.minGlobalBrightness.toStringAsFixed(1)}). '
      'Retake the photo in brighter, even light.',
      metricValue: brightness,
      threshold: cfg.minGlobalBrightness,
    );
  }

  final blurScore = computeBlurScore(imageBgr, maxDim: cfg.blurEvalMaxDim);
  if (blurScore < cfg.minBlurScore) {
    throw AnalysisException(
      AppErrorKind.tooBlurry,
      'Image is too blurry (sharpness score ${blurScore.toStringAsFixed(1)} < '
      '${cfg.minBlurScore.toStringAsFixed(1)}). '
      'Hold the camera steady and tap to focus on the paper.',
      metricValue: blurScore,
      threshold: cfg.minBlurScore,
    );
  }

  return (brightness, blurScore);
}

(double, double?) checkPaperQuality(cv.Mat warpedBgr, QualityConfig cfg) {
  final gray = cv.cvtColor(warpedBgr, cv.COLOR_BGR2GRAY);
  try {
    final (mean, stddev) = cv.meanStdDev(gray);
    final paperBrightness = mean.val1;
    if (paperBrightness < cfg.minPaperBrightness) {
      throw AnalysisException(
        AppErrorKind.paperTooDark,
        'Detected paper is too dark (mean brightness ${paperBrightness.toStringAsFixed(1)} < '
        '${cfg.minPaperBrightness.toStringAsFixed(1)}). Move to brighter, even light.',
        metricValue: paperBrightness,
        threshold: cfg.minPaperBrightness,
      );
    }

    final interiorStd = stddev.val1;
    if (interiorStd < cfg.minPaperTextureStd) {
      // Uniform clean card (e.g., 0% coverage) has minimal internal edges.
      return (paperBrightness, null);
    }

    final interiorVar = interiorStd * interiorStd;
    final lap = cv.laplacian(gray, cv.MatType.CV_64FC1.value);
    final double lapVar;
    try {
      final (_, lapStd) = cv.meanStdDev(lap);
      lapVar = lapStd.val1 * lapStd.val1;
    } finally {
      lap.dispose();
    }

    final paperBlurRatio = lapVar / math.max(interiorVar, 1.0);
    if (paperBlurRatio < cfg.minPaperBlurRatio) {
      throw AnalysisException(
        AppErrorKind.paperTooBlurry,
        'Detected paper is too blurry (normalized paper sharpness '
        '${paperBlurRatio.toStringAsFixed(4)} < '
        '${cfg.minPaperBlurRatio.toStringAsFixed(4)}), even though the scene '
        'background may look sharp. Tap directly on the paper to focus and retake the photo.',
        metricValue: paperBlurRatio,
        threshold: cfg.minPaperBlurRatio,
      );
    }
    return (paperBrightness, paperBlurRatio);
  } finally {
    gray.dispose();
  }
}
