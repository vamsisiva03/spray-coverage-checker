import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import 'cv_config.dart';

/// Mirrors Python `src/spray_coverage/lighting.py`.
cv.Mat applyReferenceWhiteBalance(
  cv.Mat imageBgr,
  (int, int, int, int) referenceBbox, {
  double targetValue = 200.0,
}) {
  final (x, y, w, h) = referenceBbox;
  final x0 = math.max(0, x);
  final y0 = math.max(0, y);
  final x1 = math.min(imageBgr.cols, x + w);
  final y1 = math.min(imageBgr.rows, y + h);
  if (x1 <= x0 || y1 <= y0) {
    throw ArgumentError(
      'Invalid referenceBbox $referenceBbox for image size ${imageBgr.cols}x${imageBgr.rows}.',
    );
  }

  final roi = imageBgr.region(cv.Rect(x0, y0, x1 - x0, y1 - y0));
  final (mean, _) = cv.meanStdDev(roi);
  roi.dispose();

  final gainB = targetValue / math.max(mean.val1, 1.0);
  final gainG = targetValue / math.max(mean.val2, 1.0);
  final gainR = targetValue / math.max(mean.val3, 1.0);

  final channels = cv.split(imageBgr);
  try {
    final bOut = channels[0].convertTo(cv.MatType.CV_8UC1, alpha: gainB);
    final gOut = channels[1].convertTo(cv.MatType.CV_8UC1, alpha: gainG);
    final rOut = channels[2].convertTo(cv.MatType.CV_8UC1, alpha: gainR);
    final mergedVec = cv.VecMat.fromList(<cv.Mat>[bOut, gOut, rOut]);
    final out = cv.merge(mergedVec);
    mergedVec.dispose();
    bOut.dispose();
    gOut.dispose();
    rOut.dispose();
    return out;
  } finally {
    channels.dispose();
  }
}

cv.Mat normalizeLighting(cv.Mat imageBgr, LightingConfig cfg) {
  if (!cfg.enableShadowNormalization && !cfg.enableClahe) {
    return imageBgr.clone();
  }

  final lab = cv.cvtColor(imageBgr, cv.COLOR_BGR2Lab);
  final channels = cv.split(lab);
  lab.dispose();

  var lCh = channels[0];
  final aCh = channels[1];
  final bCh = channels[2];

  try {
    if (cfg.enableShadowNormalization) {
      final h = lCh.rows;
      final w = lCh.cols;
      final longSide = math.max(h, w);
      final sigma = math.max(15.0, longSide * cfg.illuminationSigmaRatio);

      final lFloat = lCh.convertTo(cv.MatType.CV_32FC1);
      final cv.Mat illumRaw;
      if (cfg.illuminationBlurMaxDim > 0 && longSide > cfg.illuminationBlurMaxDim) {
        final scale = cfg.illuminationBlurMaxDim / longSide.toDouble();
        final smallW = math.max(1, (w * scale).round());
        final smallH = math.max(1, (h * scale).round());
        final smallSigma = math.max(1.0, sigma * scale);
        final smallL = cv.resize(
          lFloat,
          (smallW, smallH),
          interpolation: cv.INTER_AREA,
        );
        final smallIllum = cv.gaussianBlur(smallL, (0, 0), smallSigma, sigmaY: smallSigma);
        illumRaw = cv.resize(smallIllum, (w, h), interpolation: cv.INTER_LINEAR);
        smallIllum.dispose();
        smallL.dispose();
      } else {
        illumRaw = cv.gaussianBlur(lFloat, (0, 0), sigma, sigmaY: sigma);
      }
      final ones = cv.Mat.ones(h, w, cv.MatType.CV_32FC1);
      final illum = cv.max(illumRaw, ones);
      final corrected = cv.divide(lFloat, illum, scale: cfg.targetLightness);
      final newL = corrected.convertTo(cv.MatType.CV_8UC1);

      corrected.dispose();
      illum.dispose();
      ones.dispose();
      illumRaw.dispose();
      lFloat.dispose();
      lCh = newL;
    }

    cv.Mat finalL = lCh;
    cv.Mat? claheL;
    if (cfg.enableClahe) {
      final clahe = cv.CLAHE.create(cfg.claheClipLimit, cfg.claheGridSize);
      claheL = clahe.apply(lCh);
      clahe.dispose();
      finalL = claheL;
    }

    final mergedVec = cv.VecMat.fromList(<cv.Mat>[finalL, aCh, bCh]);
    final mergedLab = cv.merge(mergedVec);
    final out = cv.cvtColor(mergedLab, cv.COLOR_Lab2BGR);

    mergedLab.dispose();
    mergedVec.dispose();
    claheL?.dispose();
    if (!identical(lCh, channels[0])) {
      lCh.dispose();
    }
    return out;
  } finally {
    channels.dispose();
  }
}
