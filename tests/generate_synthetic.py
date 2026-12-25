"""Synthetic water-sensitive paper image generator with exact ground-truth masks."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Optional, Tuple

import cv2
import numpy as np


# Typical realistic water-sensitive paper colors (BGR).
DEFAULT_YELLOW_BGR = (45, 222, 240)
DEFAULT_BLUE_BGR = (165, 78, 22)
DEFAULT_NEUTRAL_BG_BGR = (92, 108, 122)  # Earthy greyish-brown table/soil


@dataclass(frozen=True)
class SyntheticSample:
    """Generated scene image paired with its canonical ground-truth mask."""

    name: str
    image_bgr: np.ndarray
    true_stain_mask: np.ndarray  # (card_h, card_w) binary uint8 0/255
    true_coverage_percent: float
    reference_card_bbox: Optional[Tuple[int, int, int, int]] = None


def make_droplet_stamp(diameter: int) -> np.ndarray:
    """Build an exact ``diameter x diameter`` circular binary stamp."""
    if diameter <= 1:
        return np.ones((1, 1), dtype=np.uint8)
    if diameter == 2:
        return np.ones((2, 2), dtype=np.uint8)
    center = (diameter - 1) / 2.0
    yy, xx = np.ogrid[:diameter, :diameter]
    radius = diameter / 2.0
    return (((yy - center) ** 2 + (xx - center) ** 2) <= radius**2).astype(np.uint8)


def generate_fixed_diameter_mask(
    height: int,
    width: int,
    diameter: int,
    target_coverage_percent: float = 8.0,
    seed: int = 42,
) -> np.ndarray:
    """Generate a stain mask made strictly of droplets with exact pixel diameter."""
    rng = np.random.default_rng(seed)
    stamp = make_droplet_stamp(diameter)
    sh, sw = stamp.shape
    mask = np.zeros((height, width), dtype=np.uint8)
    total_px = height * width
    target_px = int(round(total_px * (target_coverage_percent / 100.0)))
    max_y = height - sh
    max_x = width - sw

    # Stamp droplets in batches for speed even at diameter=1 px.
    stamp_bool = stamp > 0
    current = 0
    attempts = 0
    max_attempts = 200_000
    while current < target_px and attempts < max_attempts:
        batch = min(500, max_attempts - attempts)
        ys = rng.integers(0, max_y + 1, size=batch)
        xs = rng.integers(0, max_x + 1, size=batch)
        for y, x in zip(ys, xs):
            attempts += 1
            if diameter == 1:
                if mask[y, x] == 0:
                    mask[y, x] = 255
                    current += 1
            else:
                patch = mask[y : y + sh, x : x + sw]
                new_px = int(np.count_nonzero(stamp_bool & (patch == 0)))
                if new_px > 0:
                    patch[stamp_bool] = 255
                    current += new_px
            if current >= target_px:
                break
    return mask


def generate_stain_mask(
    height: int,
    width: int,
    target_coverage_percent: float,
    seed: int = 42,
    radius_range: Tuple[int, int] = (4, 18),
    tiny_only: bool = False,
) -> np.ndarray:
    """Generate a binary droplet mask whose true coverage is computed directly."""
    rng = np.random.default_rng(seed)
    mask = np.zeros((height, width), dtype=np.uint8)
    total_px = height * width

    if target_coverage_percent <= 0.0:
        return mask

    if target_coverage_percent >= 99.5:
        mask[:] = 255
        return mask

    if target_coverage_percent >= 85.0:
        # Start fully stained and carve out random small yellow gaps.
        mask[:] = 255
        target_yellow_frac = (100.0 - target_coverage_percent) / 100.0
        target_yellow_px = int(round(total_px * target_yellow_frac))
        attempts = 0
        while (total_px - int(np.count_nonzero(mask))) < target_yellow_px and attempts < 50_000:
            attempts += 1
            cx = int(rng.integers(0, width))
            cy = int(rng.integers(0, height))
            r = int(rng.integers(3, 12))
            cv2.circle(mask, (cx, cy), r, 0, thickness=-1)
        return mask

    target_px = int(round(total_px * (target_coverage_percent / 100.0)))
    r_min, r_max = (1, 1) if tiny_only else radius_range
    attempts = 0
    max_attempts = 200_000 if tiny_only else 50_000

    while int(np.count_nonzero(mask)) < target_px and attempts < max_attempts:
        attempts += 1
        cx = int(rng.integers(2, width - 2))
        cy = int(rng.integers(2, height - 2))
        if tiny_only:
            # Mix of 1 px single-dot and small 2x2-ish micro-droplets.
            if rng.random() < 0.65:
                mask[cy, cx] = 255
            else:
                cv2.circle(mask, (cx, cy), 1, 255, thickness=-1)
        else:
            r = int(rng.integers(r_min, r_max + 1))
            cv2.circle(mask, (cx, cy), r, 255, thickness=-1)
    return mask


def render_card(
    stain_mask: np.ndarray,
    yellow_bgr: Tuple[int, int, int] = DEFAULT_YELLOW_BGR,
    blue_bgr: Tuple[int, int, int] = DEFAULT_BLUE_BGR,
    noise_std: float = 3.0,
    seed: int = 42,
) -> np.ndarray:
    """Render a realistic yellow WSP card with blue droplets and mild paper texture."""
    rng = np.random.default_rng(seed + 100)
    h, w = stain_mask.shape
    card = np.empty((h, w, 3), dtype=np.float32)
    card[:] = np.array(yellow_bgr, dtype=np.float32)

    stain_bool = stain_mask > 0
    if np.any(stain_bool):
        card[stain_bool] = np.array(blue_bgr, dtype=np.float32)

    if noise_std > 0:
        card += rng.normal(0.0, noise_std, size=card.shape).astype(np.float32)

    return np.clip(card, 0.0, 255.0).astype(np.uint8)


def make_background(
    canvas_h: int,
    canvas_w: int,
    kind: str = "neutral",
    seed: int = 7,
) -> np.ndarray:
    """Generate a background canvas for testing paper detection robustness."""
    rng = np.random.default_rng(seed)
    if kind == "neutral":
        bg = np.full((canvas_h, canvas_w, 3), DEFAULT_NEUTRAL_BG_BGR, dtype=np.float32)
        bg += rng.normal(0.0, 8.0, size=bg.shape).astype(np.float32)
        return np.clip(bg, 0.0, 255.0).astype(np.uint8)

    if kind == "blue":
        bg = np.full((canvas_h, canvas_w, 3), (195, 110, 40), dtype=np.float32)
        bg += rng.normal(0.0, 7.0, size=bg.shape).astype(np.float32)
        return np.clip(bg, 0.0, 255.0).astype(np.uint8)

    if kind == "yellow":
        # A slightly darker, muted yellow surface (e.g., yellow desk/folder).
        bg = np.full((canvas_h, canvas_w, 3), (30, 165, 185), dtype=np.float32)
        bg += rng.normal(0.0, 6.0, size=bg.shape).astype(np.float32)
        return np.clip(bg, 0.0, 255.0).astype(np.uint8)

    if kind == "cluttered":
        bg = np.full((canvas_h, canvas_w, 3), (65, 92, 60), dtype=np.float32)
        bg += rng.normal(0.0, 14.0, size=bg.shape).astype(np.float32)
        bg_u8 = np.clip(bg, 0.0, 255.0).astype(np.uint8)
        # Add twigs, stones, leaves, and contrasting geometric shapes.
        for _ in range(45):
            pt1 = (int(rng.integers(0, canvas_w)), int(rng.integers(0, canvas_h)))
            pt2 = (
                pt1[0] + int(rng.integers(-120, 120)),
                pt1[1] + int(rng.integers(-120, 120)),
            )
            color = tuple(int(c) for c in rng.integers(30, 150, size=3))
            cv2.line(bg_u8, pt1, pt2, color, int(rng.integers(2, 8)))
        for _ in range(25):
            center = (int(rng.integers(0, canvas_w)), int(rng.integers(0, canvas_h)))
            radius = int(rng.integers(10, 42))
            # Avoid making huge yellow/blue rectangles that mimic a full WSP card.
            color = (
                int(rng.integers(35, 120)),
                int(rng.integers(55, 150)),
                int(rng.integers(40, 130)),
            )
            cv2.circle(bg_u8, center, radius, color, -1)
        return bg_u8

    if kind == "no_paper":
        bg = np.full((canvas_h, canvas_w, 3), (75, 95, 70), dtype=np.float32)
        bg += rng.normal(0.0, 12.0, size=bg.shape).astype(np.float32)
        bg_u8 = np.clip(bg, 0.0, 255.0).astype(np.uint8)
        for _ in range(18):
            pt1 = (int(rng.integers(0, canvas_w)), int(rng.integers(0, canvas_h)))
            pt2 = (
                pt1[0] + int(rng.integers(-140, 140)),
                pt1[1] + int(rng.integers(-140, 140)),
            )
            cv2.line(bg_u8, pt1, pt2, (55, 75, 50), 5)
        return bg_u8

    raise ValueError(f"Unknown background kind: {kind}")


def place_card_on_canvas(
    card_bgr: np.ndarray,
    canvas_bgr: np.ndarray,
    dst_quad: np.ndarray,
) -> np.ndarray:
    """Warp ``card_bgr`` onto ``canvas_bgr`` at the 4-point destination quad."""
    ch, cw = card_bgr.shape[:2]
    src = np.array([[0, 0], [cw - 1, 0], [cw - 1, ch - 1], [0, ch - 1]], dtype=np.float32)
    dst = np.asarray(dst_quad, dtype=np.float32)
    matrix = cv2.getPerspectiveTransform(src, dst)
    out = canvas_bgr.copy()
    cv2.warpPerspective(
        card_bgr,
        matrix,
        (out.shape[1], out.shape[0]),
        dst=out,
        borderMode=cv2.BORDER_TRANSPARENT,
    )
    return out


def apply_diagonal_shadow(image_bgr: np.ndarray, min_factor: float = 0.42) -> np.ndarray:
    """Apply a smooth uneven lighting gradient and diagonal shadow band."""
    h, w = image_bgr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Linear lighting ramp + soft diagonal shadow transition.
    diag = (xx / max(w - 1, 1)) * 0.65 + (yy / max(h - 1, 1)) * 0.35
    shadow = 1.0 - (1.0 - min_factor) * (1.0 / (1.0 + np.exp(-10.0 * (diag - 0.52))))
    out = image_bgr.astype(np.float32) * shadow[:, :, None]
    return np.clip(out, 0.0, 255.0).astype(np.uint8)


def apply_color_cast(image_bgr: np.ndarray, gains_bgr: Tuple[float, float, float]) -> np.ndarray:
    """Multiply BGR channels to simulate warm (incandescent) or cool (shade) casts."""
    gains = np.array(gains_bgr, dtype=np.float32).reshape(1, 1, 3)
    return np.clip(image_bgr.astype(np.float32) * gains, 0.0, 255.0).astype(np.uint8)


def build_sample(
    name: str,
    target_coverage_percent: float,
    background_kind: str = "neutral",
    perspective_tilt: bool = False,
    diagonal_shadow: bool = False,
    color_cast_bgr: Optional[Tuple[float, float, float]] = None,
    tiny_only: bool = False,
    fixed_diameter: Optional[int] = None,
    blur_paper_only: bool = False,
    include_ref_card: bool = False,
    card_size: Tuple[int, int] = (380, 560),
    canvas_size: Tuple[int, int] = (720, 960),
    small_card: bool = False,
    seed: int = 42,
) -> SyntheticSample:
    """Build a synthetic WSP test photo and compute exact ground-truth coverage."""
    card_h, card_w = card_size
    canvas_h, canvas_w = canvas_size

    if fixed_diameter is not None:
        stain_mask = generate_fixed_diameter_mask(
            card_h,
            card_w,
            diameter=fixed_diameter,
            target_coverage_percent=target_coverage_percent,
            seed=seed,
        )
    else:
        stain_mask = generate_stain_mask(
            card_h,
            card_w,
            target_coverage_percent=target_coverage_percent,
            seed=seed,
            tiny_only=tiny_only,
        )
    true_cov = (float(np.count_nonzero(stain_mask)) / float(stain_mask.size)) * 100.0
    card_bgr = render_card(stain_mask, seed=seed)
    if blur_paper_only:
        # Simulate tapping focus on the background while the paper is out of focus.
        card_bgr = cv2.GaussianBlur(card_bgr, (25, 25), 7.0)
    canvas = make_background(canvas_h, canvas_w, kind=background_kind, seed=seed)

    if small_card:
        # Very small card (~90 x 65 px = ~5,850 px area) well below minimum area/side.
        dst_quad = np.array(
            [[420, 320], [510, 320], [510, 385], [420, 385]],
            dtype=np.float32,
        )
    elif perspective_tilt:
        dst_quad = np.array(
            [[210, 120], [790, 165], [845, 595], [140, 540]],
            dtype=np.float32,
        )
    else:
        x0 = (canvas_w - card_w) // 2
        y0 = (canvas_h - card_h) // 2
        dst_quad = np.array(
            [[x0, y0], [x0 + card_w, y0], [x0 + card_w, y0 + card_h], [x0, y0 + card_h]],
            dtype=np.float32,
        )

    scene = place_card_on_canvas(card_bgr, canvas, dst_quad)

    ref_bbox: Optional[Tuple[int, int, int, int]] = None
    if include_ref_card:
        # Place a neutral gray patch in the top-left corner away from the WSP card.
        ref_bbox = (28, 28, 90, 90)
        x, y, rw, rh = ref_bbox
        scene[y : y + rh, x : x + rw] = (200, 200, 200)

    if diagonal_shadow:
        scene = apply_diagonal_shadow(scene, min_factor=0.42)
    if color_cast_bgr is not None:
        scene = apply_color_cast(scene, color_cast_bgr)

    return SyntheticSample(
        name=name,
        image_bgr=scene,
        true_stain_mask=stain_mask,
        true_coverage_percent=true_cov,
        reference_card_bbox=ref_bbox,
    )


def save_sample_pack(output_dir: str | Path) -> list[SyntheticSample]:
    """Generate and save a representative pack of synthetic samples for inspection."""
    out = Path(output_dir)
    out.mkdir(parents=True, exist_ok=True)
    samples = [
        build_sample("clean_0pct", 0.0, seed=1),
        build_sample("very_low_1pct", 1.0, seed=2),
        build_sample("medium_25pct_tilted", 25.0, perspective_tilt=True, seed=3),
        build_sample("heavy_60pct", 60.0, seed=4),
        build_sample("near_100pct", 97.0, seed=5),
        build_sample("shadow_25pct", 25.0, diagonal_shadow=True, seed=6),
        build_sample("tiny_droplets", 8.0, tiny_only=True, seed=7),
        build_sample("warm_cast_25pct", 25.0, color_cast_bgr=(0.55, 0.90, 1.25), seed=8),
        build_sample("cool_cast_25pct", 25.0, color_cast_bgr=(1.35, 1.02, 0.65), seed=9),
    ]
    for s in samples:
        cv2.imwrite(str(out / f"{s.name}.png"), s.image_bgr)
    return samples


if __name__ == "__main__":
    generated = save_sample_pack(Path("outputs") / "synthetic_samples")
    for item in generated:
        print(f"{item.name:<24} true_coverage={item.true_coverage_percent:6.2f}%")
