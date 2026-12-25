import 'package:opencv_dart/opencv_dart.dart' as cv;

import 'cv_config.dart';

/// Mirrors Python `src/spray_coverage/segmentation.py`.
cv.Mat segmentBlueStains(cv.Mat imageBgr, SegmentationConfig cfg) {
  final lab = cv.cvtColor(imageBgr, cv.COLOR_BGR2Lab);
  final labChannels = cv.split(lab);
  lab.dispose();

  // LAB b <= labBMaxForStain -> 255, else 0.
  final (_, labBlueMask) = cv.threshold(
    labChannels[2],
    cfg.labBMaxForStain.toDouble(),
    255,
    cv.THRESH_BINARY_INV,
  );
  labChannels.dispose();

  final hsv = cv.cvtColor(imageBgr, cv.COLOR_BGR2HSV);
  final hsvBlueMask = cv.inRangebyScalar(
    hsv,
    cv.Scalar(
      cfg.hsvBlueHueLow.toDouble(),
      cfg.hsvBlueSatMin.toDouble(),
      cfg.hsvBlueValMin.toDouble(),
      0,
    ),
    cv.Scalar(cfg.hsvBlueHueHigh.toDouble(), 255, 255, 0),
  );
  hsv.dispose();

  var mask = cv.bitwiseAND(labBlueMask, hsvBlueMask);
  labBlueMask.dispose();
  hsvBlueMask.dispose();

  if (cfg.enableMorphCleanup) {
    if (cfg.morphOpenKernelSize > 1) {
      final kOpen = cv.getStructuringElement(
        cv.MORPH_ELLIPSE,
        (cfg.morphOpenKernelSize, cfg.morphOpenKernelSize),
      );
      final opened = cv.morphologyEx(mask, cv.MORPH_OPEN, kOpen);
      kOpen.dispose();
      mask.dispose();
      mask = opened;
    }
    if (cfg.morphCloseKernelSize > 1) {
      final kClose = cv.getStructuringElement(
        cv.MORPH_ELLIPSE,
        (cfg.morphCloseKernelSize, cfg.morphCloseKernelSize),
      );
      final closed = cv.morphologyEx(mask, cv.MORPH_CLOSE, kClose);
      kClose.dispose();
      mask.dispose();
      mask = closed;
    }
  }

  return mask;
}
