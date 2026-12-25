/// Central configuration mirroring Python `src/spray_coverage/config.py`.
///
/// Every threshold matches Phase 1 exactly so Dart and Python stay consistent.
class QualityConfig {
  const QualityConfig({
    this.minGlobalBrightness = 25.0,
    this.minPaperBrightness = 55.0,
    this.minBlurScore = 45.0,
    this.minPaperBlurRatio = 0.03,
    this.minPaperTextureStd = 12.0,
    this.blurEvalMaxDim = 800,
  });

  final double minGlobalBrightness;
  final double minPaperBrightness;
  final double minBlurScore;
  final double minPaperBlurRatio;
  final double minPaperTextureStd;
  final int blurEvalMaxDim;
}

class PaperDetectionConfig {
  const PaperDetectionConfig({
    this.yellowHsvLow = const (15, 50, 45),
    this.yellowHsvHigh = const (45, 255, 255),
    this.blueHsvLow = const (82, 35, 15),
    this.blueHsvHigh = const (145, 255, 255),
    this.cannyLow = 40,
    this.cannyHigh = 120,
    this.edgeDilateKernel = 3,
    this.edgeCloseKernel = 7,
    this.maskCloseKernel = 11,
    this.maskOpenKernel = 5,
    this.minAreaRatio = 0.03,
    this.maxAreaRatio = 0.95,
    this.minPaperAreaPx = 15000.0,
    this.minPaperSidePx = 100.0,
    this.minRecommendedLongSidePx = 1500.0,
    this.minAspectRatio = 0.25,
    this.maxAspectRatio = 4.0,
    this.minSolidity = 0.78,
    this.approxEpsilonRatio = 0.03,
    this.minWspColorRatio = 0.65,
    this.minBorderContrast = 8.0,
    this.preserveSourceResolution = true,
    this.warpMaxSidePx = 800,
    this.borderMarginRatio = 0.02,
  });

  final (int, int, int) yellowHsvLow;
  final (int, int, int) yellowHsvHigh;
  final (int, int, int) blueHsvLow;
  final (int, int, int) blueHsvHigh;
  final int cannyLow;
  final int cannyHigh;
  final int edgeDilateKernel;
  final int edgeCloseKernel;
  final int maskCloseKernel;
  final int maskOpenKernel;
  final double minAreaRatio;
  final double maxAreaRatio;
  final double minPaperAreaPx;
  final double minPaperSidePx;
  final double minRecommendedLongSidePx;
  final double minAspectRatio;
  final double maxAspectRatio;
  final double minSolidity;
  final double approxEpsilonRatio;
  final double minWspColorRatio;
  final double minBorderContrast;
  final bool preserveSourceResolution;
  final int warpMaxSidePx;
  final double borderMarginRatio;
}

class LightingConfig {
  const LightingConfig({
    this.enableShadowNormalization = true,
    this.illuminationSigmaRatio = 0.10,
    this.illuminationBlurMaxDim = 256,
    this.targetLightness = 195.0,
    this.enableClahe = true,
    this.claheClipLimit = 1.5,
    this.claheGridSize = const (8, 8),
    this.referenceCardTarget = 200.0,
  });

  final bool enableShadowNormalization;
  final double illuminationSigmaRatio;
  final int illuminationBlurMaxDim;
  final double targetLightness;
  final bool enableClahe;
  final double claheClipLimit;
  final (int, int) claheGridSize;
  final double referenceCardTarget;
}

class SegmentationConfig {
  const SegmentationConfig({
    this.labBMaxForStain = 138,
    this.hsvBlueHueLow = 80,
    this.hsvBlueHueHigh = 148,
    this.hsvBlueSatMin = 35,
    this.hsvBlueValMin = 12,
    this.enableMorphCleanup = false,
    this.morphOpenKernelSize = 3,
    this.morphCloseKernelSize = 0,
  });

  final int labBMaxForStain;
  final int hsvBlueHueLow;
  final int hsvBlueHueHigh;
  final int hsvBlueSatMin;
  final int hsvBlueValMin;
  final bool enableMorphCleanup;
  final int morphOpenKernelSize;
  final int morphCloseKernelSize;
}

class VisualizationConfig {
  const VisualizationConfig({
    this.stainOverlayBgr = const (255, 0, 255),
    this.stainContourBgr = const (0, 0, 255),
    this.overlayAlpha = 0.45,
    this.bannerHeightPx = 72,
    this.bannerBgBgr = const (30, 30, 30),
    this.bannerTextBgr = const (245, 245, 245),
  });

  final (int, int, int) stainOverlayBgr;
  final (int, int, int) stainContourBgr;
  final double overlayAlpha;
  final int bannerHeightPx;
  final (int, int, int) bannerBgBgr;
  final (int, int, int) bannerTextBgr;
}

class CvAppConfig {
  const CvAppConfig({
    this.quality = const QualityConfig(),
    this.paper = const PaperDetectionConfig(),
    this.lighting = const LightingConfig(),
    this.segmentation = const SegmentationConfig(),
    this.visualization = const VisualizationConfig(),
  });

  final QualityConfig quality;
  final PaperDetectionConfig paper;
  final LightingConfig lighting;
  final SegmentationConfig segmentation;
  final VisualizationConfig visualization;

  static const CvAppConfig defaultConfig = CvAppConfig();
}
