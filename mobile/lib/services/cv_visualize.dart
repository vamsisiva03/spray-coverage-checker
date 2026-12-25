import 'package:opencv_dart/opencv_dart.dart' as cv;

import 'cv_config.dart';

String _withCommas(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Mirrors Python `src/spray_coverage/visualize.py`.
cv.Mat buildOverlayImage(
  cv.Mat warpedBgr,
  cv.Mat stainMask,
  double coveragePercent,
  int stainedPixels,
  int totalPixels,
  VisualizationConfig cfg, {
  String subtitle = '',
}) {
  final highlighted = warpedBgr.clone();
  final hasStains = cv.countNonZero(stainMask) > 0;
  if (hasStains) {
    final tint = cv.Mat.fromScalar(
      warpedBgr.rows,
      warpedBgr.cols,
      cv.MatType.CV_8UC3,
      cv.Scalar(
        cfg.stainOverlayBgr.$1.toDouble(),
        cfg.stainOverlayBgr.$2.toDouble(),
        cfg.stainOverlayBgr.$3.toDouble(),
        0,
      ),
    );
    final blended = cv.addWeighted(warpedBgr, 1.0 - cfg.overlayAlpha, tint, cfg.overlayAlpha, 0.0);
    blended.copyTo(highlighted, mask: stainMask);
    blended.dispose();
    tint.dispose();

    final (contours, hierarchy) = cv.findContours(
      stainMask,
      cv.RETR_EXTERNAL,
      cv.CHAIN_APPROX_SIMPLE,
    );
    cv.drawContours(
      highlighted,
      contours,
      -1,
      cv.Scalar(
        cfg.stainContourBgr.$1.toDouble(),
        cfg.stainContourBgr.$2.toDouble(),
        cfg.stainContourBgr.$3.toDouble(),
        0,
      ),
      thickness: 1,
    );
    hierarchy.dispose();
    contours.dispose();
  }

  const gap = 8;
  final h = warpedBgr.rows;
  final bgScalar = cv.Scalar(
    cfg.bannerBgBgr.$1.toDouble(),
    cfg.bannerBgBgr.$2.toDouble(),
    cfg.bannerBgBgr.$3.toDouble(),
    0,
  );
  final separator = cv.Mat.fromScalar(h, gap, cv.MatType.CV_8UC3, bgScalar);
  final leftAndGap = cv.hconcat(warpedBgr, separator);
  final body = cv.hconcat(leftAndGap, highlighted);
  leftAndGap.dispose();
  separator.dispose();
  highlighted.dispose();

  final banner = cv.Mat.fromScalar(cfg.bannerHeightPx, body.cols, cv.MatType.CV_8UC3, bgScalar);
  final headline =
      'Coverage: ${coveragePercent.toStringAsFixed(2)}%   '
      '(${_withCommas(stainedPixels)} / ${_withCommas(totalPixels)} px)';
  cv.putText(
    banner,
    headline,
    cv.Point(16, 30),
    cv.FONT_HERSHEY_SIMPLEX,
    0.72,
    cv.Scalar(
      cfg.bannerTextBgr.$1.toDouble(),
      cfg.bannerTextBgr.$2.toDouble(),
      cfg.bannerTextBgr.$3.toDouble(),
      0,
    ),
    thickness: 2,
    lineType: cv.LINE_AA,
  );
  final infoLine = subtitle.isNotEmpty
      ? subtitle
      : 'Left: flattened paper   |   Right: detected stains highlighted';
  cv.putText(
    banner,
    infoLine,
    cv.Point(16, 56),
    cv.FONT_HERSHEY_SIMPLEX,
    0.48,
    cv.Scalar(195, 195, 195, 0),
    thickness: 1,
    lineType: cv.LINE_AA,
  );

  final output = cv.vconcat(banner, body);
  banner.dispose();
  body.dispose();
  return output;
}
