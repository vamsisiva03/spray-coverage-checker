"""Image quality gates for brightness (darkness) and sharpness (blur)."""

from __future__ import annotations

import cv2
import numpy as np

from .config import QualityConfig
from .errors import ImageQualityError


def compute_mean_brightness(image_bgr: np.ndarray) -> float:
    """Return average grayscale intensity on the 0-255 scale."""
    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    return float(np.mean(gray))


def compute_blur_score(image_bgr: np.ndarray, max_dim: int = 800) -> float:
    """Return variance of the Laplacian (higher means sharper edges).

    The frame is resized so the longer side is at most ``max_dim`` pixels,
    keeping scores roughly comparable across different camera resolutions.
    """
    h, w = image_bgr.shape[:2]
    scale = min(1.0, max_dim / float(max(h, w)))
    if scale < 1.0:
        resized = cv2.resize(
            image_bgr,
            (max(1, int(round(w * scale))), max(1, int(round(h * scale)))),
            interpolation=cv2.INTER_AREA,
        )
    else:
        resized = image_bgr
    gray = cv2.cvtColor(resized, cv2.COLOR_BGR2GRAY)
    return float(cv2.Laplacian(gray, cv2.CV_64F).var())


def check_global_quality(image_bgr: np.ndarray, cfg: QualityConfig) -> tuple[float, float]:
    """Validate global brightness and blur on the full input image.

    Blur is measured on the full scene (not solely inside the paper crop)
    because a spotless 0% yellow sheet has almost no internal texture.
    """
    brightness = compute_mean_brightness(image_bgr)
    if brightness < cfg.min_global_brightness:
        raise ImageQualityError(
            f"Image is too dark (mean brightness {brightness:.1f} < {cfg.min_global_brightness:.1f}). "
            "Retake the photo in brighter, even light.",
            reason="too_dark",
            metric_value=brightness,
            threshold=cfg.min_global_brightness,
        )

    blur_score = compute_blur_score(image_bgr, max_dim=cfg.blur_eval_max_dim)
    if blur_score < cfg.min_blur_score:
        raise ImageQualityError(
            f"Image is too blurry (sharpness score {blur_score:.1f} < {cfg.min_blur_score:.1f}). "
            "Hold the camera steady and tap to focus on the paper.",
            reason="too_blurry",
            metric_value=blur_score,
            threshold=cfg.min_blur_score,
        )

    return brightness, blur_score


def check_paper_quality(warped_bgr: np.ndarray, cfg: QualityConfig) -> tuple[float, float | None]:
    """Validate flat-paper brightness and (when textured) sharpness.

    Returns ``(paper_brightness, paper_blur_score)``. ``paper_blur_score`` is
    ``None`` when the interior is uniform (e.g., spotless 0% yellow paper) so
    sharp clean cards are never falsely rejected as blurry.
    """
    gray = cv2.cvtColor(warped_bgr, cv2.COLOR_BGR2GRAY)
    paper_brightness = float(np.mean(gray))
    if paper_brightness < cfg.min_paper_brightness:
        raise ImageQualityError(
            f"Detected paper is too dark (mean brightness {paper_brightness:.1f} < "
            f"{cfg.min_paper_brightness:.1f}). Move to brighter, even light.",
            reason="paper_too_dark",
            metric_value=paper_brightness,
            threshold=cfg.min_paper_brightness,
        )

    interior_var = float(np.var(gray))
    interior_std = float(np.sqrt(interior_var))
    if interior_std < cfg.min_paper_texture_std:
        # Uniform clean card (e.g., 0% coverage) has minimal internal edges.
        return paper_brightness, None

    # Normalized Laplacian variance stays consistent from 1% to 97% coverage.
    paper_blur_ratio = float(cv2.Laplacian(gray, cv2.CV_64F).var()) / max(interior_var, 1.0)
    if paper_blur_ratio < cfg.min_paper_blur_ratio:
        raise ImageQualityError(
            f"Detected paper is too blurry (normalized paper sharpness {paper_blur_ratio:.4f} < "
            f"{cfg.min_paper_blur_ratio:.4f}), even though the scene background may look sharp. "
            "Tap directly on the paper to focus and retake the photo.",
            reason="paper_too_blurry",
            metric_value=paper_blur_ratio,
            threshold=cfg.min_paper_blur_ratio,
        )
    return paper_brightness, paper_blur_ratio


def check_paper_brightness(warped_bgr: np.ndarray, cfg: QualityConfig) -> float:
    """Validate that the detected flat paper itself is not underexposed."""
    paper_brightness = compute_mean_brightness(warped_bgr)
    if paper_brightness < cfg.min_paper_brightness:
        raise ImageQualityError(
            f"Detected paper is too dark (mean brightness {paper_brightness:.1f} < "
            f"{cfg.min_paper_brightness:.1f}). Move to brighter, even light.",
            reason="paper_too_dark",
            metric_value=paper_brightness,
            threshold=cfg.min_paper_brightness,
        )
    return paper_brightness
