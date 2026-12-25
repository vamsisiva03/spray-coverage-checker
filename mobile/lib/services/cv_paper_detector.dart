import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../models/analysis_exception.dart';
import '../models/analysis_result.dart';
import 'cv_config.dart';

/// Mirrors Python `src/spray_coverage/paper_detector.py`.
class DetectedPaper {
  const DetectedPaper({
    required this.corners,
    required this.areaPx,
    required this.minSidePx,
    required this.maxSidePx,
    required this.warpedBgr,
    required this.method,
    required this.score,
  });

  final List<CornerPoint> corners; // Ordered TL, TR, BR, BL
  final double areaPx;
  final double minSidePx;
  final double maxSidePx;
  final cv.Mat warpedBgr;
  final String method;
  final double score;
}

List<CornerPoint> orderCorners(List<CornerPoint> pts) {
  assert(pts.length == 4);
  CornerPoint tl = pts[0];
  CornerPoint br = pts[0];
  CornerPoint tr = pts[0];
  CornerPoint bl = pts[0];

  double minSum = double.infinity;
  double maxSum = -double.infinity;
  double minDiff = double.infinity;
  double maxDiff = -double.infinity;

  for (final p in pts) {
    final s = p.x + p.y;
    if (s < minSum) {
      minSum = s;
      tl = p;
    }
    if (s > maxSum) {
      maxSum = s;
      br = p;
    }
    // Python np.diff([x, y]) = y - x.
    final diff = p.y - p.x;
    if (diff < minDiff) {
      minDiff = diff;
      tr = p;
    }
    if (diff > maxDiff) {
      maxDiff = diff;
      bl = p;
    }
  }
  return <CornerPoint>[tl, tr, br, bl];
}

double _dist(CornerPoint a, CornerPoint b) {
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  return math.sqrt(dx * dx + dy * dy);
}

List<double> _sideLengths(List<CornerPoint> corners) {
  final tl = corners[0];
  final tr = corners[1];
  final br = corners[2];
  final bl = corners[3];
  return <double>[_dist(tr, tl), _dist(br, tr), _dist(br, bl), _dist(bl, tl)];
}

cv.Mat _cleanMask(cv.Mat mask, PaperDetectionConfig cfg) {
  var current = mask.clone();
  if (cfg.maskCloseKernel > 1) {
    final kClose = cv.getStructuringElement(
      cv.MORPH_RECT,
      (cfg.maskCloseKernel, cfg.maskCloseKernel),
    );
    final closed = cv.morphologyEx(current, cv.MORPH_CLOSE, kClose);
    kClose.dispose();
    current.dispose();
    current = closed;
  }
  if (cfg.maskOpenKernel > 1) {
    final kOpen = cv.getStructuringElement(
      cv.MORPH_RECT,
      (cfg.maskOpenKernel, cfg.maskOpenKernel),
    );
    final opened = cv.morphologyEx(current, cv.MORPH_OPEN, kOpen);
    kOpen.dispose();
    current.dispose();
    current = opened;
  }
  return current;
}

cv.Mat _edgeProposalMask(cv.Mat imageBgr, PaperDetectionConfig cfg) {
  final lab = cv.cvtColor(imageBgr, cv.COLOR_BGR2Lab);
  final channels = cv.split(lab);
  lab.dispose();

  var edges = cv.Mat.zeros(imageBgr.rows, imageBgr.cols, cv.MatType.CV_8UC1);
  try {
    for (int i = 0; i < 3; i++) {
      final blurred = cv.gaussianBlur(channels[i], (5, 5), 0);
      final chEdges = cv.canny(blurred, cfg.cannyLow.toDouble(), cfg.cannyHigh.toDouble());
      final combined = cv.bitwiseOR(edges, chEdges);
      blurred.dispose();
      chEdges.dispose();
      edges.dispose();
      edges = combined;
    }
  } finally {
    channels.dispose();
  }

  if (cfg.edgeDilateKernel > 1) {
    final kDil = cv.getStructuringElement(
      cv.MORPH_RECT,
      (cfg.edgeDilateKernel, cfg.edgeDilateKernel),
    );
    final dilated = cv.dilate(edges, kDil);
    kDil.dispose();
    edges.dispose();
    edges = dilated;
  }
  if (cfg.edgeCloseKernel > 1) {
    final kClose = cv.getStructuringElement(
      cv.MORPH_RECT,
      (cfg.edgeCloseKernel, cfg.edgeCloseKernel),
    );
    final closed = cv.morphologyEx(edges, cv.MORPH_CLOSE, kClose);
    kClose.dispose();
    edges.dispose();
    edges = closed;
  }
  return edges;
}

List<CornerPoint>? _approxQuad(cv.VecPoint contour, double epsilonRatio) {
  final hullMat = cv.convexHull(contour);
  final hull = cv.VecPoint.fromMat(hullMat);
  hullMat.dispose();
  try {
    for (final base in <cv.VecPoint>[contour, hull]) {
      final peri = cv.arcLength(base, true);
      if (peri <= 0) {
        continue;
      }
      for (final factor in <double>[epsilonRatio, 0.02, 0.04, 0.05]) {
        final approx = cv.approxPolyDP(base, factor * peri, true);
        try {
          if (approx.length == 4 && cv.isContourConvex(approx)) {
            return List<CornerPoint>.generate(
              4,
              (i) => CornerPoint(approx[i].x.toDouble(), approx[i].y.toDouble()),
            );
          }
        } finally {
          approx.dispose();
        }
      }
    }
    return null;
  } finally {
    hull.dispose();
  }
}

List<cv.Point> _toRoundedPoints(List<CornerPoint> corners) {
  return corners.map((p) => cv.Point(p.x.round(), p.y.round())).toList();
}

cv.VecPoint _toRoundedVecPoint(List<CornerPoint> corners) {
  return cv.VecPoint.fromList(_toRoundedPoints(corners));
}

double _borderContrast(cv.Mat labImg, List<CornerPoint> corners) {
  final h = labImg.rows;
  final w = labImg.cols;
  final mask = cv.Mat.zeros(h, w, cv.MatType.CV_8UC1);
  final polys = cv.VecVecPoint.fromList(<List<cv.Point>>[_toRoundedPoints(corners)]);
  cv.fillPoly(mask, polys, cv.Scalar.all(255));
  polys.dispose();

  final band = math.max(5, math.min(14, (math.min(h, w) * 0.02).round()));
  final k = band * 2 + 1;
  final kernel = cv.getStructuringElement(cv.MORPH_RECT, (k, k));
  final eroded = cv.erode(mask, kernel);
  final dilated = cv.dilate(mask, kernel);
  final inner = cv.subtract(mask, eroded);
  final outer = cv.subtract(dilated, mask);

  try {
    if (cv.countNonZero(inner) == 0 || cv.countNonZero(outer) == 0) {
      return 0.0;
    }
    final (innerMean, _) = cv.meanStdDev(labImg, mask: inner);
    final (outerMean, _) = cv.meanStdDev(labImg, mask: outer);
    final d0 = innerMean.val1 - outerMean.val1;
    final d1 = innerMean.val2 - outerMean.val2;
    final d2 = innerMean.val3 - outerMean.val3;
    return math.sqrt(d0 * d0 + d1 * d1 + d2 * d2);
  } finally {
    outer.dispose();
    inner.dispose();
    dilated.dispose();
    eroded.dispose();
    kernel.dispose();
    mask.dispose();
  }
}

cv.Mat _perspectiveWarp(
  cv.Mat imageBgr,
  List<CornerPoint> corners,
  PaperDetectionConfig cfg,
) {
  final sides = _sideLengths(corners);
  final estW = math.max(sides[0], sides[2]);
  final estH = math.max(sides[1], sides[3]);
  if (estW <= 0 || estH <= 0) {
    throw const AnalysisException(
      AppErrorKind.paperNotFound,
      'Detected paper quadrilateral has zero width or height.',
    );
  }

  final scale = cfg.preserveSourceResolution
      ? 1.0
      : cfg.warpMaxSidePx / math.max(estW, estH);
  final dstW = math.max(20, (estW * scale).round());
  final dstH = math.max(20, (estH * scale).round());

  final srcVec = cv.VecPoint2f.fromList(
    corners.map((p) => cv.Point2f(p.x, p.y)).toList(),
  );
  final dstVec = cv.VecPoint2f.fromList(<cv.Point2f>[
    cv.Point2f(0, 0),
    cv.Point2f((dstW - 1).toDouble(), 0),
    cv.Point2f((dstW - 1).toDouble(), (dstH - 1).toDouble()),
    cv.Point2f(0, (dstH - 1).toDouble()),
  ]);

  final matrix = cv.getPerspectiveTransform2f(srcVec, dstVec);
  final warped = cv.warpPerspective(
    imageBgr,
    matrix,
    (dstW, dstH),
    flags: cv.INTER_LINEAR,
  );
  matrix.dispose();
  dstVec.dispose();
  srcVec.dispose();

  final mx = (dstW * cfg.borderMarginRatio).round();
  final my = (dstH * cfg.borderMarginRatio).round();
  if (mx > 0 && my > 0 && (dstW - 2 * mx) >= 16 && (dstH - 2 * my) >= 16) {
    final roi = warped.region(cv.Rect(mx, my, dstW - 2 * mx, dstH - 2 * my));
    final cropped = roi.clone();
    roi.dispose();
    warped.dispose();
    return cropped;
  }
  return warped;
}

class _QuadEval {
  const _QuadEval(this.status, this.score, this.areaPx, this.minSide);

  final String status; // 'valid' | 'too_small' | 'reject'
  final double score;
  final double areaPx;
  final double minSide;
}

_QuadEval _evaluateQuad(
  List<CornerPoint> corners,
  double contourAreaVal,
  int imgH,
  int imgW,
  cv.Mat wspCombinedMask,
  cv.Mat labImg,
  String method,
  PaperDetectionConfig cfg,
) {
  final imgArea = (imgH * imgW).toDouble();
  final ordered = orderCorners(corners);
  final polyPts = _toRoundedVecPoint(ordered);

  double quadArea;
  try {
    quadArea = cv.contourArea(polyPts);
  } finally {
    polyPts.dispose();
  }
  final areaRatio = quadArea / imgArea;
  if (areaRatio > cfg.maxAreaRatio || areaRatio < 0.004) {
    return _QuadEval('reject', 0.0, quadArea, 0.0);
  }

  final sides = _sideLengths(ordered);
  final minSide = sides.reduce(math.min);
  final width = 0.5 * (sides[0] + sides[2]);
  final height = 0.5 * (sides[1] + sides[3]);
  if (math.min(width, height) <= 0) {
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }

  final aspect = width / height;
  if (aspect < cfg.minAspectRatio || aspect > cfg.maxAspectRatio) {
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }

  final solidity = contourAreaVal / math.max(quadArea, 1.0);
  if (math.min(solidity, quadArea / math.max(contourAreaVal, 1.0)) < cfg.minSolidity) {
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }

  final polyMask = cv.Mat.zeros(imgH, imgW, cv.MatType.CV_8UC1);
  final fillVec = cv.VecVecPoint.fromList(<List<cv.Point>>[_toRoundedPoints(ordered)]);
  cv.fillPoly(polyMask, fillVec, cv.Scalar.all(255));
  fillVec.dispose();

  final int insideCount = cv.countNonZero(polyMask);
  if (insideCount == 0) {
    polyMask.dispose();
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }
  final wspInside = cv.bitwiseAND(wspCombinedMask, polyMask);
  final double wspRatio = cv.countNonZero(wspInside) / insideCount.toDouble();
  wspInside.dispose();
  polyMask.dispose();

  if (wspRatio < cfg.minWspColorRatio) {
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }

  final contrast = _borderContrast(labImg, ordered);
  if (contrast < cfg.minBorderContrast) {
    return _QuadEval('reject', 0.0, quadArea, minSide);
  }

  if (quadArea < cfg.minPaperAreaPx ||
      minSide < cfg.minPaperSidePx ||
      areaRatio < cfg.minAreaRatio) {
    return _QuadEval('too_small', wspRatio * contrast, quadArea, minSide);
  }

  final rectPts = cv.VecPoint2f.fromList(
    ordered.map((p) => cv.Point2f(p.x, p.y)).toList(),
  );
  final rect = cv.minAreaRect2f(rectPts);
  rectPts.dispose();
  final rectArea = math.max(rect.size.width * rect.size.height, 1.0);
  rect.dispose();

  final rectangularity = math.min(1.0, quadArea / rectArea);
  final contrastFactor = math.min(contrast / 40.0, 1.5);
  final areaFactor = math.min(areaRatio / 0.35, 1.2);
  var score = 0.45 * wspRatio +
      0.25 * rectangularity +
      0.20 * contrastFactor +
      0.10 * areaFactor;
  if (method == 'edges') {
    score *= 1.02;
  }
  return _QuadEval('valid', score, quadArea, minSide);
}

DetectedPaper detectPaper(cv.Mat imageBgr, PaperDetectionConfig cfg) {
  final h = imageBgr.rows;
  final w = imageBgr.cols;

  final hsv = cv.cvtColor(imageBgr, cv.COLOR_BGR2HSV);
  final lab = cv.cvtColor(imageBgr, cv.COLOR_BGR2Lab);

  final yellowMask = cv.inRangebyScalar(
    hsv,
    cv.Scalar(
      cfg.yellowHsvLow.$1.toDouble(),
      cfg.yellowHsvLow.$2.toDouble(),
      cfg.yellowHsvLow.$3.toDouble(),
      0,
    ),
    cv.Scalar(
      cfg.yellowHsvHigh.$1.toDouble(),
      cfg.yellowHsvHigh.$2.toDouble(),
      cfg.yellowHsvHigh.$3.toDouble(),
      0,
    ),
  );
  final blueMask = cv.inRangebyScalar(
    hsv,
    cv.Scalar(
      cfg.blueHsvLow.$1.toDouble(),
      cfg.blueHsvLow.$2.toDouble(),
      cfg.blueHsvLow.$3.toDouble(),
      0,
    ),
    cv.Scalar(
      cfg.blueHsvHigh.$1.toDouble(),
      cfg.blueHsvHigh.$2.toDouble(),
      cfg.blueHsvHigh.$3.toDouble(),
      0,
    ),
  );
  final wspCombined = cv.bitwiseOR(yellowMask, blueMask);
  hsv.dispose();

  final proposals = <(String, cv.Mat)>[
    ('color_yellow_blue', _cleanMask(wspCombined, cfg)),
    ('color_yellow', _cleanMask(yellowMask, cfg)),
    ('color_blue', _cleanMask(blueMask, cfg)),
    ('edges', _edgeProposalMask(imageBgr, cfg)),
  ];
  yellowMask.dispose();
  blueMask.dispose();

  double? bestScore;
  List<CornerPoint>? bestCorners;
  double bestAreaPx = 0.0;
  double bestMinSide = 0.0;
  String bestMethod = '';

  double? bestSmallArea;
  double bestSmallMinSide = 0.0;

  try {
    for (final (method, mask) in proposals) {
      final mode = method == 'edges' ? cv.RETR_LIST : cv.RETR_EXTERNAL;
      final (contours, hierarchy) = cv.findContours(mask, mode, cv.CHAIN_APPROX_SIMPLE);
      hierarchy.dispose();

      // Inspect largest contours first (matches Python top-15 ordering).
      final indexed = <(int, double)>[];
      for (int i = 0; i < contours.length; i++) {
        indexed.add((i, cv.contourArea(contours[i])));
      }
      indexed.sort((a, b) => b.$2.compareTo(a.$2));
      final limit = math.min(15, indexed.length);

      for (int k = 0; k < limit; k++) {
        final (idx, cArea) = indexed[k];
        if (cArea < h * w * 0.004) {
          continue;
        }
        final quad = _approxQuad(contours[idx], cfg.approxEpsilonRatio);
        if (quad == null) {
          continue;
        }

        final eval = _evaluateQuad(quad, cArea, h, w, wspCombined, lab, method, cfg);
        if (eval.status == 'valid') {
          if (bestScore == null || eval.score > bestScore) {
            bestScore = eval.score;
            bestCorners = orderCorners(quad);
            bestAreaPx = eval.areaPx;
            bestMinSide = eval.minSide;
            bestMethod = method;
          }
        } else if (eval.status == 'too_small') {
          if (bestSmallArea == null || eval.areaPx > bestSmallArea) {
            bestSmallArea = eval.areaPx;
            bestSmallMinSide = eval.minSide;
          }
        }
      }
      contours.dispose();
    }
  } finally {
    for (final (_, mask) in proposals) {
      mask.dispose();
    }
    wspCombined.dispose();
    lab.dispose();
  }

  if (bestCorners == null) {
    if (bestSmallArea != null) {
      throw AnalysisException(
        AppErrorKind.paperTooSmall,
        'Detected paper is too small for reliable measurement '
        '(area ${bestSmallArea.round()} px, shortest edge ${bestSmallMinSide.toStringAsFixed(1)} px; '
        'requires >= ${cfg.minPaperAreaPx.round()} px area and '
        '>= ${cfg.minPaperSidePx.round()} px per side). Move the camera closer.',
        metricValue: bestSmallArea,
        threshold: cfg.minPaperAreaPx,
      );
    }
    throw const AnalysisException(
      AppErrorKind.paperNotFound,
      'Water-sensitive paper not found. Place the full rectangular card flat '
      'against a contrasting background with all four corners visible.',
    );
  }

  final maxSide = _sideLengths(bestCorners).reduce(math.max);
  final warped = _perspectiveWarp(imageBgr, bestCorners, cfg);
  return DetectedPaper(
    corners: bestCorners,
    areaPx: bestAreaPx,
    minSidePx: bestMinSide,
    maxSidePx: maxSide,
    warpedBgr: warped,
    method: bestMethod,
    score: bestScore!,
  );
}
