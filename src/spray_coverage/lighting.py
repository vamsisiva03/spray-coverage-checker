"""Uneven lighting reduction, shadow normalization, and optional white balance."""

from __future__ import annotations

from typing import Tuple

import cv2
import numpy as np

from .config import LightingConfig


def apply_reference_white_balance(
    image_bgr: np.ndarray,
    reference_bbox: Tuple[int, int, int, int],
    target_value: float = 200.0,
) -> np.ndarray:
    """Correct global color cast using a neutral grey/white reference card patch.

    Args:
        image_bgr: Input BGR uint8 image.
        reference_bbox: ``(x, y, width, height)`` of a neutral card region.
        target_value: Desired neutral gray intensity (0-255) for all channels.

    Returns:
        White-balanced BGR uint8 image.
    """
    x, y, w, h = reference_bbox
    img_h, img_w = image_bgr.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(img_w, x + w), min(img_h, y + h)
    if x1 <= x0 or y1 <= y0:
        raise ValueError(f"Invalid reference_bbox {reference_bbox} for image size {img_w}x{img_h}.")

    patch = image_bgr[y0:y1, x0:x1].astype(np.float32)
    channel_means = np.maximum(patch.mean(axis=(0, 1)), 1.0)
    gains = target_value / channel_means
    balanced = np.clip(image_bgr.astype(np.float32) * gains, 0.0, 255.0).astype(np.uint8)
    return balanced


def normalize_lighting(image_bgr: np.ndarray, cfg: LightingConfig) -> np.ndarray:
    """Reduce uneven lighting and shadows on a flat paper crop.

    Operates strictly on the LAB ``L`` (lightness) channel so the ``a`` and
    ``b`` color channels carrying the yellow-vs-blue chemistry remain intact.
    """
    if not cfg.enable_shadow_normalization and not cfg.enable_clahe:
        return image_bgr.copy()

    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    l_ch, a_ch, b_ch = cv2.split(lab)

    if cfg.enable_shadow_normalization:
        h, w = l_ch.shape
        long_side = max(h, w)
        sigma = max(15.0, long_side * cfg.illumination_sigma_ratio)
        # Estimate smooth background lighting field (shadows/gradients).
        l_float = l_ch.astype(np.float32)
        if cfg.illumination_blur_max_dim > 0 and long_side > cfg.illumination_blur_max_dim:
            scale = cfg.illumination_blur_max_dim / float(long_side)
            small_w = max(1, int(round(w * scale)))
            small_h = max(1, int(round(h * scale)))
            small_sigma = max(1.0, sigma * scale)
            small_l = cv2.resize(l_float, (small_w, small_h), interpolation=cv2.INTER_AREA)
            small_illum = cv2.GaussianBlur(small_l, (0, 0), sigmaX=small_sigma, sigmaY=small_sigma)
            illum = cv2.resize(small_illum, (w, h), interpolation=cv2.INTER_LINEAR)
        else:
            illum = cv2.GaussianBlur(l_float, (0, 0), sigmaX=sigma, sigmaY=sigma)
        illum = np.maximum(illum, 1.0)
        # Divide out uneven lighting and scale back to the target lightness.
        corrected = (l_float / illum) * cfg.target_lightness
        l_ch = np.clip(corrected, 0.0, 255.0).astype(np.uint8)

    if cfg.enable_clahe:
        clahe = cv2.createCLAHE(
            clipLimit=cfg.clahe_clip_limit,
            tileGridSize=cfg.clahe_grid_size,
        )
        l_ch = clahe.apply(l_ch)

    merged = cv2.merge([l_ch, a_ch, b_ch])
    return cv2.cvtColor(merged, cv2.COLOR_LAB2BGR)
