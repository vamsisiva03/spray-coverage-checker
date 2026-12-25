"""End-to-end orchestrator connecting quality checks, detection, and measurement."""

from __future__ import annotations

from pathlib import Path
from typing import Optional, Tuple

import cv2
import numpy as np

from .config import DEFAULT_CONFIG, AppConfig
from .coverage import calculate_coverage
from .errors import ImageLoadError
from .lighting import apply_reference_white_balance, normalize_lighting
from .models import AnalysisResult
from .paper_detector import DetectedPaper, detect_paper
from .quality import check_global_quality, check_paper_quality
from .segmentation import segment_blue_stains
from .visualize import build_overlay_image


def load_image(image_path: str | Path) -> np.ndarray:
    """Load an image file from disk as a BGR uint8 NumPy array."""
    path = Path(image_path)
    if not path.exists():
        raise ImageLoadError(f"Image file not found: {path}")
    if not path.is_file():
        raise ImageLoadError(f"Path is not a file: {path}")

    # cv2.imread returns None for unreadable/corrupt files.
    image = cv2.imread(str(path), cv2.IMREAD_COLOR)
    if image is None or image.size == 0:
        raise ImageLoadError(f"Failed to decode image file: {path}")
    return image


def default_output_path(input_path: str | Path, output_dir: str | Path) -> Path:
    """Compute the default saved overlay path inside ``outputs/``."""
    stem = Path(input_path).stem
    return Path(output_dir) / f"{stem}_result.png"


def save_result_image(result: AnalysisResult, output_path: str | Path) -> Path:
    """Write the annotated overlay image to disk, creating parent folders."""
    out_path = Path(output_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    ok = cv2.imwrite(str(out_path), result.overlay_image)
    if not ok:
        raise OSError(f"Failed to save output image to: {out_path}")
    result.output_path = str(out_path)
    return out_path


def analyze_bgr_image(
    image_bgr: np.ndarray,
    config: AppConfig = DEFAULT_CONFIG,
    reference_card_bbox: Optional[Tuple[int, int, int, int]] = None,
    full_frame: bool = False,
) -> AnalysisResult:
    """Run the full spray-coverage pipeline on an in-memory BGR image.

    When ``full_frame`` is True, paper detection and perspective correction are
    skipped and the entire image is treated as already-cropped flat paper.
    """
    warnings = []
    white_balance_applied = False
    working = image_bgr

    if reference_card_bbox is not None:
        working = apply_reference_white_balance(
            working,
            reference_card_bbox,
            target_value=config.lighting.reference_card_target,
        )
        white_balance_applied = True
    else:
        warnings.append(
            "No neutral reference card provided; strong warm/cool lighting casts can shift coverage."
        )

    global_brightness, blur_score = check_global_quality(working, config.quality)
    if full_frame:
        h, w = working.shape[:2]
        corners = np.array(
            [[0, 0], [w - 1, 0], [w - 1, h - 1], [0, h - 1]],
            dtype=np.float32,
        )
        detected = DetectedPaper(
            corners=corners,
            area_px=float(h * w),
            min_side_px=float(min(h, w)),
            max_side_px=float(max(h, w)),
            warped_bgr=working.copy(),
            method="full_frame",
            score=1.0,
        )
        warnings.append(
            "Full-frame mode: paper detection and perspective correction were skipped; "
            "the entire image is assumed to be water-sensitive paper."
        )
    else:
        detected = detect_paper(working, config.paper)
    if detected.max_side_px < config.paper.min_recommended_long_side_px:
        warnings.append(
            f"Detected paper long side is {detected.max_side_px:.0f} px "
            f"(< {config.paper.min_recommended_long_side_px:.0f} px recommended); "
            "very small droplets may be under-detected. Move closer or use a higher-resolution photo."
        )
    paper_brightness, paper_blur_score = check_paper_quality(detected.warped_bgr, config.quality)

    normalized = normalize_lighting(detected.warped_bgr, config.lighting)
    stain_mask = segment_blue_stains(normalized, config.segmentation)
    stained_px, total_px, coverage_pct = calculate_coverage(stain_mask)

    subtitle = (
        f"Left: flat paper ({detected.method})   |   Right: detected stains   |   "
        f"WB: {'ref-card' if white_balance_applied else 'none'}"
    )
    overlay = build_overlay_image(
        warped_bgr=detected.warped_bgr,
        stain_mask=stain_mask,
        coverage_percent=coverage_pct,
        stained_pixels=stained_px,
        total_pixels=total_px,
        cfg=config.visualization,
        subtitle=subtitle,
    )

    return AnalysisResult(
        coverage_percent=coverage_pct,
        stained_pixels=stained_px,
        total_paper_pixels=total_px,
        blur_score=blur_score,
        global_brightness=global_brightness,
        paper_brightness=paper_brightness,
        paper_blur_score=paper_blur_score,
        paper_area_px=detected.area_px,
        paper_min_side_px=detected.min_side_px,
        paper_max_side_px=detected.max_side_px,
        paper_corners=detected.corners,
        warped_image=detected.warped_bgr,
        normalized_image=normalized,
        stain_mask=stain_mask,
        overlay_image=overlay,
        detection_method=detected.method,
        white_balance_applied=white_balance_applied,
        warnings=warnings,
    )


def analyze_image(
    image_path: str | Path,
    config: AppConfig = DEFAULT_CONFIG,
    output_path: Optional[str | Path] = None,
    save_output: bool = True,
    reference_card_bbox: Optional[Tuple[int, int, int, int]] = None,
    full_frame: bool = False,
) -> AnalysisResult:
    """Load an image from disk, run analysis, and optionally save the overlay."""
    image_bgr = load_image(image_path)
    result = analyze_bgr_image(
        image_bgr,
        config=config,
        reference_card_bbox=reference_card_bbox,
        full_frame=full_frame,
    )
    if save_output:
        target = Path(output_path) if output_path else default_output_path(
            image_path, config.visualization.default_output_dir
        )
        save_result_image(result, target)
    return result
