"""Blue spray-stain segmentation using LAB b channel plus an HSV guard."""

from __future__ import annotations

import cv2
import numpy as np

from .config import SegmentationConfig


def segment_blue_stains(image_bgr: np.ndarray, cfg: SegmentationConfig) -> np.ndarray:
    """Return a binary uint8 mask (255 = blue stain, 0 = yellow paper).

    Why LAB ``b`` + HSV guard:
      - In OpenCV LAB, yellow paper has high ``b`` (~165-225) and blue stains
        have low ``b`` (~70-130). That works at 0%, 1%, and near-100% coverage
        because it does not assume the majority of the card is yellow.
      - Neutral dark shadows can also drop ``b`` toward 128, so the HSV hue
        and saturation guard filters out non-blue grey pixels.
    """
    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    b_ch = lab[:, :, 2]
    lab_blue_mask = np.where(b_ch <= cfg.lab_b_max_for_stain, 255, 0).astype(np.uint8)

    hsv = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2HSV)
    hsv_low = np.array([cfg.hsv_blue_hue_low, cfg.hsv_blue_sat_min, cfg.hsv_blue_val_min])
    hsv_high = np.array([cfg.hsv_blue_hue_high, 255, 255])
    hsv_blue_mask = cv2.inRange(hsv, hsv_low, hsv_high)

    mask = cv2.bitwise_and(lab_blue_mask, hsv_blue_mask)

    if cfg.enable_morph_cleanup:
        if cfg.morph_open_kernel_size > 1:
            k_open = cv2.getStructuringElement(
                cv2.MORPH_ELLIPSE,
                (cfg.morph_open_kernel_size, cfg.morph_open_kernel_size),
            )
            mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, k_open)
        if cfg.morph_close_kernel_size > 1:
            k_close = cv2.getStructuringElement(
                cv2.MORPH_ELLIPSE,
                (cfg.morph_close_kernel_size, cfg.morph_close_kernel_size),
            )
            mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, k_close)

    return mask
