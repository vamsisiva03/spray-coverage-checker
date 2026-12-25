"""Central configuration holding all thresholds and pipeline parameters.

Keeping every tunable constant in one module makes calibration with real
field photos straightforward and simplifies porting to Flutter/native later.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Tuple


@dataclass(frozen=True)
class QualityConfig:
    """Thresholds for rejecting unusable dark or blurry input images."""

    # Global brightness gate (0-255 mean grayscale) on the full frame.
    # Kept lower than paper brightness so a lit card on a dark table passes.
    min_global_brightness: float = 25.0
    # Mean brightness required inside the detected flat paper crop.
    min_paper_brightness: float = 55.0
    # Variance of Laplacian on the full frame (higher = sharper edges).
    # Measured on the full scene so a clean 0% yellow card is not rejected.
    min_blur_score: float = 45.0
    # Variance of Laplacian inside the flat paper divided by grayscale variance
    # (normalized sharpness). Unlike raw Laplacian variance, this stays stable
    # across 1%, 25%, and 97% coverage (sparse droplets don't dilute the score).
    # Only enforced when interior std-dev >= min_paper_texture_std so sharp
    # spotless 0% yellow paper is never falsely rejected as blurry.
    min_paper_blur_ratio: float = 0.03
    # Minimum grayscale std-dev inside the flat paper before running the
    # paper-region blur check (clean uniform 0% paper sits around 1-5).
    min_paper_texture_std: float = 12.0
    # Maximum width/height when computing blur score so metric is comparable
    # across camera resolutions.
    blur_eval_max_dim: int = 800


@dataclass(frozen=True)
class PaperDetectionConfig:
    """Thresholds for detecting the yellow/stained card and warping it flat."""

    # Broad HSV ranges (OpenCV: H 0-179, S 0-255, V 0-255).
    yellow_hsv_low: Tuple[int, int, int] = (15, 50, 45)
    yellow_hsv_high: Tuple[int, int, int] = (45, 255, 255)
    blue_hsv_low: Tuple[int, int, int] = (82, 35, 15)
    blue_hsv_high: Tuple[int, int, int] = (145, 255, 255)

    # Canny edge thresholds for the edge-based fallback proposal.
    canny_low: int = 40
    canny_high: int = 120
    edge_dilate_kernel: int = 3
    edge_close_kernel: int = 7

    # Morphological cleanup on color proposal masks.
    mask_close_kernel: int = 11
    mask_open_kernel: int = 5

    # Geometric validity constraints on the candidate quadrilateral.
    min_area_ratio: float = 0.03
    max_area_ratio: float = 0.95
    min_paper_area_px: float = 15_000.0
    min_paper_side_px: float = 100.0
    # Warn (do not reject) when the detected paper's long side is under this
    # pixel count so tiny droplets (1-2 px) are less likely to be missed.
    min_recommended_long_side_px: float = 1500.0
    min_aspect_ratio: float = 0.25
    max_aspect_ratio: float = 4.0
    min_solidity: float = 0.78
    approx_epsilon_ratio: float = 0.03

    # Fraction of pixels inside the candidate that must look like yellow paper
    # or blue stain for it to be accepted as water-sensitive paper.
    min_wsp_color_ratio: float = 0.65

    # Minimum average LAB distance between the card's inner edge and the ring
    # just outside it (helps reject false quads on uniform same-color scenes).
    min_border_contrast: float = 8.0

    # Perspective warp output sizing: keep at least source resolution (never
    # downscale). When preserve_source_resolution is True, the warp uses the
    # card's native edge lengths (est_w x est_h) to avoid resampling blur.
    preserve_source_resolution: bool = True
    # Fallback cap used only when preserve_source_resolution is False.
    warp_max_side_px: int = 800
    # Inward border crop fraction applied after warp to trim edge bleed.
    border_margin_ratio: float = 0.02


@dataclass(frozen=True)
class LightingConfig:
    """Parameters for reducing uneven lighting and shadows on the flat card."""

    # Enable illumination division on the LAB L channel.
    enable_shadow_normalization: bool = True
    # Relative Gaussian blur sigma as a fraction of the image's longer side.
    # Large enough to capture shadows/gradients but not individual droplets.
    illumination_sigma_ratio: float = 0.10
    # Compute the smooth illumination blur map on a downscaled copy (long side
    # capped here) and upscale it back, keeping detection & segmentation at full
    # resolution. Dramatically cuts time/memory on high-MP phone photos.
    illumination_blur_max_dim: int = 256
    # Target lightness (0-255) after dividing out the estimated illumination.
    target_lightness: float = 195.0
    # Mild CLAHE on L channel to keep local contrast balanced.
    enable_clahe: bool = True
    clahe_clip_limit: float = 1.5
    clahe_grid_size: Tuple[int, int] = (8, 8)
    # Target neutral RGB/BGR value for optional reference-card white balance.
    reference_card_target: float = 200.0


@dataclass(frozen=True)
class SegmentationConfig:
    """Thresholds for separating blue stains from the yellow background.

    Primary axis: OpenCV LAB ``b`` channel (0-255, neutral=128).
      - Yellow paper sits high (typically ~165-225).
      - Blue stains sit lower (typically ~70-130).
    Guard: HSV hue & saturation prevent neutral dark-grey shadows from being
    counted as blue stains.
    """

    # Pixels with LAB b <= lab_b_max_for_stain are blue-shifted candidates.
    lab_b_max_for_stain: int = 138

    # HSV guard confirming the pixel actually carries blue/cyan-indigo hue.
    hsv_blue_hue_low: int = 80
    hsv_blue_hue_high: int = 148
    hsv_blue_sat_min: int = 35
    hsv_blue_val_min: int = 12

    # Morphological cleanup is OFF by default because opening removes tiny
    # 1-2 px droplets (see synthetic droplet-diameter benchmarks).
    enable_morph_cleanup: bool = False
    morph_open_kernel_size: int = 3
    morph_close_kernel_size: int = 0


@dataclass(frozen=True)
class VisualizationConfig:
    """Styling options for the annotated output image."""

    default_output_dir: str = "outputs"
    # Highlight overlay color in BGR (bright magenta/red stands out on blue+yellow).
    stain_overlay_bgr: Tuple[int, int, int] = (255, 0, 255)
    stain_contour_bgr: Tuple[int, int, int] = (0, 0, 255)
    overlay_alpha: float = 0.45
    banner_height_px: int = 72
    banner_bg_bgr: Tuple[int, int, int] = (30, 30, 30)
    banner_text_bgr: Tuple[int, int, int] = (245, 245, 245)


@dataclass(frozen=True)
class AppConfig:
    """Top-level immutable configuration for the analysis pipeline."""

    quality: QualityConfig = field(default_factory=QualityConfig)
    paper: PaperDetectionConfig = field(default_factory=PaperDetectionConfig)
    lighting: LightingConfig = field(default_factory=LightingConfig)
    segmentation: SegmentationConfig = field(default_factory=SegmentationConfig)
    visualization: VisualizationConfig = field(default_factory=VisualizationConfig)


DEFAULT_CONFIG = AppConfig()
