"""Water-sensitive paper detection and 4-point perspective correction."""

from __future__ import annotations

from dataclasses import dataclass
from typing import List, Optional, Tuple

import cv2
import numpy as np

from .config import PaperDetectionConfig
from .errors import PaperNotFoundError, PaperTooSmallError


@dataclass(frozen=True)
class DetectedPaper:
    """Detected quadrilateral metadata plus the flattened flat paper crop."""

    corners: np.ndarray  # (4, 2) float32 ordered TL, TR, BR, BL
    area_px: float
    min_side_px: float
    max_side_px: float
    warped_bgr: np.ndarray
    method: str
    score: float


def order_corners(pts: np.ndarray) -> np.ndarray:
    """Order 4 corner points as top-left, top-right, bottom-right, bottom-left."""
    pts = np.asarray(pts, dtype=np.float32).reshape(4, 2)
    ordered = np.zeros((4, 2), dtype=np.float32)

    s = pts.sum(axis=1)
    ordered[0] = pts[np.argmin(s)]  # TL: smallest x + y
    ordered[2] = pts[np.argmax(s)]  # BR: largest x + y

    diff = np.diff(pts, axis=1).ravel()
    ordered[1] = pts[np.argmin(diff)]  # TR: smallest y - x
    ordered[3] = pts[np.argmax(diff)]  # BL: largest y - x
    return ordered


def _side_lengths(corners: np.ndarray) -> Tuple[float, float, float, float]:
    """Return lengths of (top, right, bottom, left) edges in original pixels."""
    tl, tr, br, bl = corners
    return (
        float(np.linalg.norm(tr - tl)),
        float(np.linalg.norm(br - tr)),
        float(np.linalg.norm(br - bl)),
        float(np.linalg.norm(bl - tl)),
    )


def _wsp_color_mask(hsv: np.ndarray, cfg: PaperDetectionConfig) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Build yellow, blue, and combined yellow+blue HSV masks."""
    yellow = cv2.inRange(hsv, np.array(cfg.yellow_hsv_low), np.array(cfg.yellow_hsv_high))
    blue = cv2.inRange(hsv, np.array(cfg.blue_hsv_low), np.array(cfg.blue_hsv_high))
    combined = cv2.bitwise_or(yellow, blue)
    return yellow, blue, combined


def _clean_mask(mask: np.ndarray, cfg: PaperDetectionConfig) -> np.ndarray:
    """Close small droplet holes and remove stray isolated speckles."""
    result = mask
    if cfg.mask_close_kernel > 1:
        k_close = cv2.getStructuringElement(
            cv2.MORPH_RECT, (cfg.mask_close_kernel, cfg.mask_close_kernel)
        )
        result = cv2.morphologyEx(result, cv2.MORPH_CLOSE, k_close)
    if cfg.mask_open_kernel > 1:
        k_open = cv2.getStructuringElement(
            cv2.MORPH_RECT, (cfg.mask_open_kernel, cfg.mask_open_kernel)
        )
        result = cv2.morphologyEx(result, cv2.MORPH_OPEN, k_open)
    return result


def _edge_proposal_mask(image_bgr: np.ndarray, cfg: PaperDetectionConfig) -> np.ndarray:
    """Build a closed edge map for cases where background matches paper hue."""
    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    # Combine edges across L, a, and b so color-only boundaries also show up.
    edges = np.zeros(image_bgr.shape[:2], dtype=np.uint8)
    for ch_idx in range(3):
        blurred = cv2.GaussianBlur(lab[:, :, ch_idx], (5, 5), 0)
        ch_edges = cv2.Canny(blurred, cfg.canny_low, cfg.canny_high)
        edges = cv2.bitwise_or(edges, ch_edges)

    if cfg.edge_dilate_kernel > 1:
        k_dil = cv2.getStructuringElement(
            cv2.MORPH_RECT, (cfg.edge_dilate_kernel, cfg.edge_dilate_kernel)
        )
        edges = cv2.dilate(edges, k_dil, iterations=1)
    if cfg.edge_close_kernel > 1:
        k_close = cv2.getStructuringElement(
            cv2.MORPH_RECT, (cfg.edge_close_kernel, cfg.edge_close_kernel)
        )
        edges = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, k_close)
    return edges


def _approx_quad(contour: np.ndarray, epsilon_ratio: float) -> Optional[np.ndarray]:
    """Approximate a contour (or its convex hull) as a convex 4-point polygon."""
    for base in (contour, cv2.convexHull(contour)):
        peri = cv2.arcLength(base, True)
        if peri <= 0:
            continue
        for factor in (epsilon_ratio, 0.02, 0.04, 0.05):
            approx = cv2.approxPolyDP(base, factor * peri, True)
            if len(approx) == 4 and cv2.isContourConvex(approx):
                return approx.reshape(4, 2).astype(np.float32)
    return None


def _border_contrast(lab_img: np.ndarray, corners: np.ndarray) -> float:
    """Measure average LAB color distance across the quad's outer boundary."""
    h, w = lab_img.shape[:2]
    poly = np.round(corners).astype(np.int32)
    mask = np.zeros((h, w), dtype=np.uint8)
    cv2.fillConvexPoly(mask, poly, 255)

    band = max(5, min(14, int(round(min(h, w) * 0.02))))
    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (band * 2 + 1, band * 2 + 1))
    inner = cv2.subtract(mask, cv2.erode(mask, kernel))
    outer = cv2.subtract(cv2.dilate(mask, kernel), mask)

    if not np.any(inner) or not np.any(outer):
        return 0.0

    inner_mean = lab_img[inner > 0].mean(axis=0).astype(np.float32)
    outer_mean = lab_img[outer > 0].mean(axis=0).astype(np.float32)
    return float(np.linalg.norm(inner_mean - outer_mean))


def _perspective_warp(image_bgr: np.ndarray, corners: np.ndarray, cfg: PaperDetectionConfig) -> np.ndarray:
    """Warp the detected quadrilateral to a flat rectangle and trim edge bleed."""
    top, right, bottom, left = _side_lengths(corners)
    est_w = max(top, bottom)
    est_h = max(left, right)
    if est_w <= 0 or est_h <= 0:
        raise PaperNotFoundError("Detected paper quadrilateral has zero width or height.")

    if cfg.preserve_source_resolution:
        # Never downscale below source resolution; also avoid unnecessary
        # upscaling blur by warping at the card's native edge lengths.
        scale = 1.0
    else:
        scale = cfg.warp_max_side_px / max(est_w, est_h)
    dst_w = max(20, int(round(est_w * scale)))
    dst_h = max(20, int(round(est_h * scale)))

    dst = np.array(
        [[0, 0], [dst_w - 1, 0], [dst_w - 1, dst_h - 1], [0, dst_h - 1]],
        dtype=np.float32,
    )
    matrix = cv2.getPerspectiveTransform(corners, dst)
    warped = cv2.warpPerspective(image_bgr, matrix, (dst_w, dst_h), flags=cv2.INTER_LINEAR)

    # Trim a small margin inward to avoid counting dark table edges as stains.
    mx = int(round(dst_w * cfg.border_margin_ratio))
    my = int(round(dst_h * cfg.border_margin_ratio))
    if mx > 0 and my > 0 and (dst_w - 2 * mx) >= 16 and (dst_h - 2 * my) >= 16:
        warped = warped[my : dst_h - my, mx : dst_w - mx]
    return warped


def _evaluate_quad(
    corners: np.ndarray,
    contour_area: float,
    img_shape: Tuple[int, int],
    wsp_combined_mask: np.ndarray,
    lab_img: np.ndarray,
    method: str,
    cfg: PaperDetectionConfig,
) -> tuple[str, float, float, float]:
    """Classify a quad candidate as ('valid'|'too_small'|'reject', score, area_px, min_side)."""
    h, w = img_shape
    img_area = float(h * w)
    ordered = order_corners(corners)
    quad_area = float(cv2.contourArea(ordered))
    area_ratio = quad_area / img_area

    if area_ratio > cfg.max_area_ratio or area_ratio < 0.004:
        return "reject", 0.0, quad_area, 0.0

    sides = _side_lengths(ordered)
    min_side = min(sides)
    width = 0.5 * (sides[0] + sides[2])
    height = 0.5 * (sides[1] + sides[3])
    if min(width, height) <= 0:
        return "reject", 0.0, quad_area, min_side

    aspect = width / height
    if aspect < cfg.min_aspect_ratio or aspect > cfg.max_aspect_ratio:
        return "reject", 0.0, quad_area, min_side

    solidity = contour_area / max(quad_area, 1.0)
    if min(solidity, quad_area / max(contour_area, 1.0)) < cfg.min_solidity:
        return "reject", 0.0, quad_area, min_side

    poly_mask = np.zeros((h, w), dtype=np.uint8)
    cv2.fillConvexPoly(poly_mask, np.round(ordered).astype(np.int32), 255)
    inside_count = int(np.count_nonzero(poly_mask))
    if inside_count == 0:
        return "reject", 0.0, quad_area, min_side

    wsp_ratio = float(np.count_nonzero(cv2.bitwise_and(wsp_combined_mask, poly_mask))) / inside_count
    if wsp_ratio < cfg.min_wsp_color_ratio:
        return "reject", 0.0, quad_area, min_side

    contrast = _border_contrast(lab_img, ordered)
    if contrast < cfg.min_border_contrast:
        return "reject", 0.0, quad_area, min_side

    # Check minimum paper resolution/size before warping (warping upscales small ROIs).
    if (
        quad_area < cfg.min_paper_area_px
        or min_side < cfg.min_paper_side_px
        or area_ratio < cfg.min_area_ratio
    ):
        return "too_small", wsp_ratio * contrast, quad_area, min_side

    # Score combines WSP color purity, boundary contrast, size, and rectangularity.
    rect = cv2.minAreaRect(ordered)
    rect_area = max(float(rect[1][0] * rect[1][1]), 1.0)
    rectangularity = min(1.0, quad_area / rect_area)
    # Slight bonus for edge-confirmed clean boundaries when color masks merge with bg.
    contrast_factor = min(contrast / 40.0, 1.5)
    area_factor = min(area_ratio / 0.35, 1.2)
    score = (0.45 * wsp_ratio + 0.25 * rectangularity + 0.20 * contrast_factor + 0.10 * area_factor)
    if method == "edges":
        score *= 1.02
    return "valid", float(score), quad_area, min_side


def detect_paper(image_bgr: np.ndarray, cfg: PaperDetectionConfig) -> DetectedPaper:
    """Detect the water-sensitive paper card and return its flattened crop.

    Uses complementary proposal streams:
      1. yellow+blue HSV mask (best on soil/table/grey/cluttered backgrounds)
      2. yellow-only HSV mask (helps on solid blue backgrounds)
      3. blue-only HSV mask (helps on yellow backgrounds with heavy staining)
      4. multi-channel LAB Canny edges (helps when background matches paper hue)
    """
    h, w = image_bgr.shape[:2]
    hsv = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2HSV)
    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)

    yellow_mask, blue_mask, wsp_combined = _wsp_color_mask(hsv, cfg)

    proposals: List[tuple[str, np.ndarray]] = [
        ("color_yellow_blue", _clean_mask(wsp_combined, cfg)),
        ("color_yellow", _clean_mask(yellow_mask, cfg)),
        ("color_blue", _clean_mask(blue_mask, cfg)),
        ("edges", _edge_proposal_mask(image_bgr, cfg)),
    ]

    best_valid: Optional[tuple[float, np.ndarray, float, float, str]] = None
    best_too_small: Optional[tuple[float, float, float]] = None

    for method, mask in proposals:
        # Use RETR_LIST on edges so an inner card contour is found even if the
        # outer image border forms a closed frame.
        retrieval = cv2.RETR_LIST if method == "edges" else cv2.RETR_EXTERNAL
        contours, _ = cv2.findContours(mask, retrieval, cv2.CHAIN_APPROX_SIMPLE)
        # Inspect largest contours first to bound work on noisy images.
        contours = sorted(contours, key=cv2.contourArea, reverse=True)[:15]

        for contour in contours:
            c_area = float(cv2.contourArea(contour))
            if c_area < (h * w * 0.004):
                continue
            quad = _approx_quad(contour, cfg.approx_epsilon_ratio)
            if quad is None:
                continue

            status, score, quad_area, min_side = _evaluate_quad(
                quad, c_area, (h, w), wsp_combined, lab, method, cfg
            )
            if status == "valid":
                if best_valid is None or score > best_valid[0]:
                    best_valid = (score, order_corners(quad), quad_area, min_side, method)
            elif status == "too_small":
                if best_too_small is None or quad_area > best_too_small[1]:
                    best_too_small = (score, quad_area, min_side)

    if best_valid is None:
        if best_too_small is not None:
            _, area_px, min_side = best_too_small
            raise PaperTooSmallError(
                f"Detected paper is too small for reliable measurement "
                f"(area {area_px:.0f} px, shortest edge {min_side:.1f} px; "
                f"requires >= {cfg.min_paper_area_px:.0f} px area and "
                f">= {cfg.min_paper_side_px:.0f} px per side). Move the camera closer.",
                area_px=area_px,
                min_side_px=min_side,
                min_area_px=cfg.min_paper_area_px,
                min_side_required=cfg.min_paper_side_px,
            )
        raise PaperNotFoundError(
            "Water-sensitive paper not found. Place the full rectangular card flat "
            "against a contrasting background with all four corners visible."
        )

    score, corners, area_px, min_side, method = best_valid
    max_side = max(_side_lengths(corners))
    warped = _perspective_warp(image_bgr, corners, cfg)
    return DetectedPaper(
        corners=corners,
        area_px=area_px,
        min_side_px=min_side,
        max_side_px=max_side,
        warped_bgr=warped,
        method=method,
        score=score,
    )
