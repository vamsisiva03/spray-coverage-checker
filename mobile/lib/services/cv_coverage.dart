import 'package:opencv_dart/opencv_dart.dart' as cv;

/// Mirrors Python `src/spray_coverage/coverage.py`.
(int, int, double) calculateCoverage(cv.Mat stainMask) {
  final totalPixels = stainMask.rows * stainMask.cols;
  if (totalPixels == 0) {
    return (0, 0, 0.0);
  }
  final stainedPixels = cv.countNonZero(stainMask);
  final coveragePercent = (stainedPixels / totalPixels) * 100.0;
  return (stainedPixels, totalPixels, coveragePercent);
}
