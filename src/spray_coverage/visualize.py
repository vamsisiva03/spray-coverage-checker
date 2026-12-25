"""Build an annotated side-by-side output image highlighting detected stains."""

from __future__ import annotations

import cv2
import numpy as np

from .config import VisualizationConfig


def build_overlay_image(
    warped_bgr: np.ndarray,
    stain_mask: np.ndarray,
    coverage_percent: float,
    stained_pixels: int,
    total_pixels: int,
    cfg: VisualizationConfig,
    subtitle: str = "",
) -> np.ndarray:
    """Create a side-by-side visual comparing flattened paper vs. stain overlay."""
    highlighted = warped_bgr.copy()
    stain_bool = stain_mask > 0
    if np.any(stain_bool):
        overlay_color = np.array(cfg.stain_overlay_bgr, dtype=np.float32)
        alpha = cfg.overlay_alpha
        highlighted_float = highlighted.astype(np.float32)
        highlighted_float[stain_bool] = (
            (1.0 - alpha) * highlighted_float[stain_bool] + alpha * overlay_color
        )
        highlighted = np.clip(highlighted_float, 0.0, 255.0).astype(np.uint8)

        contours, _ = cv2.findContours(stain_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        cv2.drawContours(highlighted, contours, -1, cfg.stain_contour_bgr, 1)

    gap = 8
    h, w = warped_bgr.shape[:2]
    separator = np.full((h, gap, 3), cfg.banner_bg_bgr, dtype=np.uint8)
    body = np.hstack([warped_bgr, separator, highlighted])

    banner_w = body.shape[1]
    banner = np.full((cfg.banner_height_px, banner_w, 3), cfg.banner_bg_bgr, dtype=np.uint8)

    headline = (
        f"Coverage: {coverage_percent:.2f}%   "
        f"({stained_pixels:,} / {total_pixels:,} px)"
    )
    cv2.putText(
        banner,
        headline,
        (16, 30),
        cv2.FONT_HERSHEY_SIMPLEX,
        0.72,
        cfg.banner_text_bgr,
        2,
        cv2.LINE_AA,
    )
    info_line = subtitle or "Left: flattened paper   |   Right: detected stains highlighted"
    cv2.putText(
        banner,
        info_line,
        (16, 56),
        cv2.FONT_HERSHEY_SIMPLEX,
        0.48,
        (195, 195, 195),
        1,
        cv2.LINE_AA,
    )

    return np.vstack([banner, body])
