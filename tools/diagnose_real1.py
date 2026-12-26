"""Diagnostic script for tests/real_images/real1.jpg (DIAGNOSIS ONLY).

Does NOT modify any engine code, thresholds, Dart code, or existing tests.
Saves all visual diagnostics and reports under outputs/diagnosis/.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
TESTS = ROOT / "tests"
for p in (SRC, TESTS):
    if str(p) not in sys.path:
        sys.path.insert(0, str(p))

from generate_synthetic import build_sample  # noqa: E402
from spray_coverage import DEFAULT_CONFIG, analyze_image  # noqa: E402
from spray_coverage.lighting import normalize_lighting  # noqa: E402
from spray_coverage.segmentation import segment_blue_stains  # noqa: E402

IMG_PATH = ROOT / "tests" / "real_images" / "real1.jpg"
OUT_DIR = ROOT / "outputs" / "diagnosis"
CROPS_DIR = OUT_DIR / "crops"


def _fmt_stats(arr: np.ndarray) -> str:
    return (
        f"med={np.median(arr):6.1f}  "
        f"range=[{np.min(arr):5.1f}, {np.max(arr):5.1f}]"
    )


def _save_crops(
    warped: np.ndarray,
    normalized: np.ndarray,
    mask: np.ndarray,
    overlay_right: np.ndarray,
    centers: list[tuple[str, int, int]],
    half: int = 24,
    scale: int = 6,
) -> None:
    CROPS_DIR.mkdir(parents=True, exist_ok=True)
    h, w = warped.shape[:2]
    rows = []
    for idx, (label, cx, cy) in enumerate(centers, start=1):
        x0 = max(0, min(w - 2 * half, cx - half))
        y0 = max(0, min(h - 2 * half, cy - half))
        x1 = x0 + 2 * half
        y1 = y0 + 2 * half

        c_orig = warped[y0:y1, x0:x1]
        c_norm = normalized[y0:y1, x0:x1]
        c_mask = cv2.cvtColor(mask[y0:y1, x0:x1], cv2.COLOR_GRAY2BGR)
        c_ov = overlay_right[y0:y1, x0:x1]

        strip = np.hstack([c_orig, c_norm, c_mask, c_ov])
        big = cv2.resize(
            strip,
            (strip.shape[1] * scale, strip.shape[0] * scale),
            interpolation=cv2.INTER_NEAREST,
        )
        bar = np.full((32, big.shape[1], 3), (30, 30, 30), dtype=np.uint8)
        cv2.putText(
            bar,
            f"Crop {idx}: {label} (center x={cx}, y={cy})   [Original | Normalized | Mask | Overlay]",
            (10, 22),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.52,
            (245, 245, 245),
            1,
            cv2.LINE_AA,
        )
        tile = np.vstack([bar, big])
        cv2.imwrite(str(CROPS_DIR / f"crop_{idx:02d}_{label.replace(' ', '_')}.png"), tile)
        rows.append(tile)

    grid = np.vstack(rows)
    cv2.imwrite(str(OUT_DIR / "05_zoomed_crops_grid.png"), grid)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    orig = cv2.imread(str(IMG_PATH), cv2.IMREAD_COLOR)
    if orig is None:
        raise FileNotFoundError(f"Could not read {IMG_PATH}")

    print(f"=== STEP 1: ENGINE RESULT ON {IMG_PATH.name} ===")
    print(f"Input shape (H, W, C): {orig.shape}")
    res = analyze_image(IMG_PATH, config=DEFAULT_CONFIG, save_output=False)
    print(f"Coverage:              {res.coverage_percent:.4f}%")
    print(f"Stained / total px:    {res.stained_pixels:,} / {res.total_paper_pixels:,}")
    print(f"Detection method:      {res.detection_method}")
    print(
        f"Paper size (orig):     area={res.paper_area_px:,.1f} px, "
        f"min_side={res.paper_min_side_px:.1f} px, max_side={res.paper_max_side_px:.1f} px"
    )
    print(f"Warped shape (H, W):   {res.warped_shape}")
    print(f"Blur / paper blur:     {res.blur_score:.2f} / {res.paper_blur_score}")
    print(f"Brightness (glob/pap): {res.global_brightness:.1f} / {res.paper_brightness:.1f}")
    print(f"Corners (TL,TR,BR,BL): {res.paper_corners.tolist()}")
    print(f"Warnings:              {res.warnings}")

    # Step 2: Save full outputs
    warped = res.warped_image
    normalized = res.normalized_image
    mask = res.stain_mask

    corners_img = orig.copy()
    cv2.polylines(
        corners_img,
        [np.round(res.paper_corners).astype(np.int32)],
        True,
        (0, 0, 255),
        2,
    )
    cv2.imwrite(str(OUT_DIR / "00_detected_corners_on_original.png"), corners_img)
    cv2.imwrite(str(OUT_DIR / "01_flattened_paper.png"), warped)
    cv2.imwrite(str(OUT_DIR / "02_normalized.png"), normalized)
    cv2.imwrite(str(OUT_DIR / "03_stain_mask.png"), mask)
    cv2.imwrite(str(OUT_DIR / "04_overlay.png"), res.overlay_image)

    # Build right-side overlay alone for clean crop comparison
    ov_right = warped.copy()
    stain_bool = mask > 0
    if np.any(stain_bool):
        tint = np.array(DEFAULT_CONFIG.visualization.stain_overlay_bgr, dtype=np.float32)
        alpha = DEFAULT_CONFIG.visualization.overlay_alpha
        f = ov_right.astype(np.float32)
        f[stain_bool] = (1.0 - alpha) * f[stain_bool] + alpha * tint
        ov_right = np.clip(f, 0, 255).astype(np.uint8)
        cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        cv2.drawContours(ov_right, cnts, -1, DEFAULT_CONFIG.visualization.stain_contour_bgr, 1)

    # Build an independent dark-spot candidate mask (NOT using our engine thresholds)
    # on the warped image: anything significantly darker or less yellow than the
    # card's bright yellow background median.
    lab_raw = cv2.cvtColor(warped, cv2.COLOR_BGR2LAB)
    hsv_raw = cv2.cvtColor(warped, cv2.COLOR_BGR2HSV)
    lab_norm = cv2.cvtColor(normalized, cv2.COLOR_BGR2LAB)
    hsv_norm = cv2.cvtColor(normalized, cv2.COLOR_BGR2HSV)

    bg_med_l = float(np.median(lab_raw[:, :, 0]))
    bg_med_a = float(np.median(lab_raw[:, :, 1]))
    bg_med_b = float(np.median(lab_raw[:, :, 2]))
    print(f"\n=== PAPER BACKGROUND MEDIAN (RAW LAB) ===")
    print(f"L={bg_med_l:.1f}, a={bg_med_a:.1f}, b={bg_med_b:.1f}")

    # Visually distinct non-background spot pixels (much darker OR much less yellow)
    # Note: we also check slightly looser/tighter thresholds in Step 8.
    # For pure diagnostic sampling of "clearly visible dark/purple spots":
    # pixels with L < p75(L) - 45 OR b < p75(b) - 40
    l_p75 = float(np.percentile(lab_raw[:, :, 0], 75))
    b_p75 = float(np.percentile(lab_raw[:, :, 2], 75))
    visible_spot_mask = ((lab_raw[:, :, 0] < l_p75 - 45) | (lab_raw[:, :, 2] < b_p75 - 40)).astype(np.uint8) * 255
    missed_mask = cv2.bitwise_and(visible_spot_mask, cv2.bitwise_not(mask))

    # Clean background: bright yellow pixels at least 3 px away from any visible spot or detected stain
    any_spot = cv2.bitwise_or(visible_spot_mask, mask)
    dil_k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
    near_spot = cv2.dilate(any_spot, dil_k)
    bg_clean_mask = cv2.bitwise_and(
        cv2.bitwise_not(near_spot),
        ((lab_raw[:, :, 0] >= l_p75 - 10) & (lab_raw[:, :, 2] >= b_p75 - 10)).astype(np.uint8) * 255,
    )

    cv2.imwrite(str(OUT_DIR / "06a_visible_spot_proxy.png"), visible_spot_mask)
    cv2.imwrite(str(OUT_DIR / "06b_missed_spot_proxy.png"), missed_mask)
    cv2.imwrite(str(OUT_DIR / "06c_clean_bg_mask.png"), bg_clean_mask)

    # Step 4: Connected components for detected spots and missed spots
    n_det, lbl_det, stats_det, cent_det = cv2.connectedComponentsWithStats(mask, 8)
    det_comps = [
        (i, stats_det[i, cv2.CC_STAT_AREA], int(cent_det[i, 0]), int(cent_det[i, 1]))
        for i in range(1, n_det)
    ]
    det_comps.sort(key=lambda t: t[1], reverse=True)

    n_miss, lbl_miss, stats_miss, cent_miss = cv2.connectedComponentsWithStats(missed_mask, 8)
    miss_comps = [
        (i, stats_miss[i, cv2.CC_STAT_AREA], int(cent_miss[i, 0]), int(cent_miss[i, 1]))
        for i in range(1, n_miss)
        if stats_miss[i, cv2.CC_STAT_AREA] >= 3
    ]
    miss_comps.sort(key=lambda t: t[1], reverse=True)

    # Pick 8 diverse crops (4 detected large/medium + 4 missed dark/small clusters)
    crop_centers = []
    if len(det_comps) >= 4:
        for idx, tag in [(0, "det_large_1"), (2, "det_large_2"), (len(det_comps) // 3, "det_med_1"), (len(det_comps) // 2, "det_med_2")]:
            _, area, cx, cy = det_comps[idx]
            crop_centers.append((f"{tag}_{area}px", cx, cy))
    if len(miss_comps) >= 4:
        for idx, tag in [(0, "miss_large_1"), (3, "miss_large_2"), (len(miss_comps) // 3, "miss_small_1"), (len(miss_comps) // 2, "miss_small_2")]:
            _, area, cx, cy = miss_comps[idx]
            crop_centers.append((f"{tag}_{area}px", cx, cy))
    _save_crops(warped, normalized, mask, ov_right, crop_centers)

    # Step 5: Sample >= 20 detected spots, >= 20 missed spots, >= 20 clean bg points
    rng = np.random.default_rng(42)
    det_sample_comps = det_comps[: min(30, len(det_comps))]
    miss_sample_comps = miss_comps[: min(30, len(miss_comps))]
    bg_ys, bg_xs = np.where(bg_clean_mask > 0)
    bg_pick_idx = rng.choice(len(bg_ys), size=min(30, len(bg_ys)), replace=False)

    # Take the darkest/core pixel of each sampled component (or centroid)
    det_pts = []
    for cid, area, cx, cy in det_sample_comps:
        ys, xs = np.where(lbl_det == cid)
        k = int(np.argmin(lab_raw[ys, xs, 0]))
        det_pts.append((int(xs[k]), int(ys[k])))
    miss_pts = []
    for cid, area, cx, cy in miss_sample_comps:
        ys, xs = np.where(lbl_miss == cid)
        k = int(np.argmin(lab_raw[ys, xs, 0]))
        miss_pts.append((int(xs[k]), int(ys[k])))
    bg_pts = [(int(bg_xs[i]), int(bg_ys[i])) for i in bg_pick_idx]

    # Save sample location map
    sample_map = warped.copy()
    for x, y in det_pts:
        cv2.circle(sample_map, (x, y), 3, (0, 255, 0), 1)  # green = detected
    for x, y in miss_pts:
        cv2.circle(sample_map, (x, y), 3, (0, 0, 255), 1)  # red = missed
    for x, y in bg_pts:
        cv2.circle(sample_map, (x, y), 2, (255, 0, 0), 1)  # blue = bg
    cv2.imwrite(str(OUT_DIR / "06_sample_locations.png"), sample_map)

    print(
        f"\n=== STEP 5: SAMPLE STATS (n_det={len(det_pts)}, n_miss={len(miss_pts)}, n_bg={len(bg_pts)}) ==="
    )
    for space_name, hsv_img, lab_img in [
        ("RAW (before lighting normalization)", hsv_raw, lab_raw),
        ("NORMALIZED (input to segmentation)", hsv_norm, lab_norm),
    ]:
        print(f"\n-- {space_name} --")
        for grp_name, pts in [("DETECTED spots", det_pts), ("MISSED spots", miss_pts), ("BACKGROUND", bg_pts)]:
            xs = np.array([p[0] for p in pts])
            ys = np.array([p[1] for p in pts])
            print(f"  {grp_name} (n={len(pts)}):")
            print(f"    HSV H: {_fmt_stats(hsv_img[ys, xs, 0])}   S: {_fmt_stats(hsv_img[ys, xs, 1])}   V: {_fmt_stats(hsv_img[ys, xs, 2])}")
            print(f"    LAB L: {_fmt_stats(lab_img[ys, xs, 0])}   a: {_fmt_stats(lab_img[ys, xs, 1])}   b: {_fmt_stats(lab_img[ys, xs, 2])}")

    # Step 6: Per-rule rejection rates on ALL missed spot pixels (in normalized space)
    seg_cfg = DEFAULT_CONFIG.segmentation
    my, mx = np.where(missed_mask > 0)
    total_miss_px = len(my)
    b_vals = lab_norm[my, mx, 2]
    h_vals = hsv_norm[my, mx, 0]
    s_vals = hsv_norm[my, mx, 1]
    v_vals = hsv_norm[my, mx, 2]

    fail_b = b_vals > seg_cfg.lab_b_max_for_stain
    fail_h_low = h_vals < seg_cfg.hsv_blue_hue_low
    fail_h_high = h_vals > seg_cfg.hsv_blue_hue_high
    fail_h = fail_h_low | fail_h_high
    fail_s = s_vals < seg_cfg.hsv_blue_sat_min
    fail_v = v_vals < seg_cfg.hsv_blue_val_min

    print(f"\n=== STEP 6: RULE REJECTION RATES ON MISSED PIXELS (n={total_miss_px:,}) ===")
    print(f"  Visible spot proxy total px: {int(np.count_nonzero(visible_spot_mask)):,} ({np.count_nonzero(visible_spot_mask)/mask.size*100:.2f}% of paper)")
    print(f"  Detected by engine px:       {int(np.count_nonzero(mask)):,} ({res.coverage_percent:.2f}% of paper)")
    print(f"  Missed proxy px:             {total_miss_px:,} ({total_miss_px/mask.size*100:.2f}% of paper)")
    print(f"  LAB b > {seg_cfg.lab_b_max_for_stain}:                {np.mean(fail_b)*100:6.2f}% ({int(fail_b.sum()):,})")
    print(f"  HSV H < {seg_cfg.hsv_blue_hue_low}:                {np.mean(fail_h_low)*100:6.2f}% ({int(fail_h_low.sum()):,})")
    print(f"  HSV H > {seg_cfg.hsv_blue_hue_high}:               {np.mean(fail_h_high)*100:6.2f}% ({int(fail_h_high.sum()):,})")
    print(f"  HSV H outside [{seg_cfg.hsv_blue_hue_low}, {seg_cfg.hsv_blue_hue_high}]:    {np.mean(fail_h)*100:6.2f}% ({int(fail_h.sum()):,})")
    print(f"  HSV S < {seg_cfg.hsv_blue_sat_min}:                 {np.mean(fail_s)*100:6.2f}% ({int(fail_s.sum()):,})")
    print(f"  HSV V < {seg_cfg.hsv_blue_val_min}:                 {np.mean(fail_v)*100:6.2f}% ({int(fail_v.sum()):,})")
    # Combination breakdown
    combos: dict[str, int] = {}
    for fb, fh, fs, fv in zip(fail_b, fail_h, fail_s, fail_v):
        parts = []
        if fb:
            parts.append("b")
        if fh:
            parts.append("H")
        if fs:
            parts.append("S")
        if fv:
            parts.append("V")
        key = "+".join(parts) if parts else "none"
        combos[key] = combos.get(key, 0) + 1
    print("  Top rejection combinations:")
    for key, cnt in sorted(combos.items(), key=lambda kv: kv[1], reverse=True)[:8]:
        print(f"    {key:<12} {cnt/total_miss_px*100:6.2f}% ({cnt:,})")

    # Distribution of H among missed pixels
    print("  Missed pixel Hue histogram (OpenCV 0-179, bin size 15):")
    for lo in range(0, 180, 15):
        hi = lo + 15
        cnt = int(np.sum((h_vals >= lo) & (h_vals < hi)))
        print(f"    H [{lo:3d}, {hi:3d}): {cnt/total_miss_px*100:6.2f}% ({cnt:,})")

    # Step 7: Lighting normalization, blur, spot size, and moire (FFT)
    print("\n=== STEP 7: FACTORS ===")
    mask_raw = segment_blue_stains(warped, DEFAULT_CONFIG.segmentation)
    cov_raw = np.count_nonzero(mask_raw) / mask_raw.size * 100.0
    print(f"  Lighting norm effect: WITHOUT norm = {cov_raw:.2f}% ({np.count_nonzero(mask_raw):,} px)  |  WITH norm = {res.coverage_percent:.2f}% ({res.stained_pixels:,} px)  |  diff = {res.coverage_percent - cov_raw:+.2f} pp")

    # Compare L,a,b on missed core pixels raw vs norm
    m_xs = np.array([p[0] for p in miss_pts])
    m_ys = np.array([p[1] for p in miss_pts])
    print(f"  Missed cores raw L med={np.median(lab_raw[m_ys, m_xs, 0]):.1f} -> norm L med={np.median(lab_norm[m_ys, m_xs, 0]):.1f}")
    print(f"  Missed cores raw b med={np.median(lab_raw[m_ys, m_xs, 2]):.1f} -> norm b med={np.median(lab_norm[m_ys, m_xs, 2]):.1f}")
    print(f"  Missed cores raw H med={np.median(hsv_raw[m_ys, m_xs, 0]):.1f} -> norm H med={np.median(hsv_norm[m_ys, m_xs, 0]):.1f}")

    # Spot size vs detection rate (using visible_spot_mask components)
    n_vis, lbl_vis, stats_vis, _ = cv2.connectedComponentsWithStats(visible_spot_mask, 8)
    buckets = [(1, 3), (4, 10), (11, 30), (31, 100), (101, 10_000)]
    print("  Spot size vs detection rate (using visible_spot_proxy components):")
    for lo, hi in buckets:
        n_comp = 0
        tot_px = 0
        det_px = 0
        for cid in range(1, n_vis):
            area = int(stats_vis[cid, cv2.CC_STAT_AREA])
            if lo <= area <= hi:
                n_comp += 1
                comp_mask = lbl_vis == cid
                tot_px += area
                det_px += int(np.count_nonzero(mask[comp_mask]))
        if n_comp > 0:
            print(f"    area [{lo:3d}, {hi:5d}] px: n_spots={n_comp:4d}  detected_px={det_px:5d}/{tot_px:5d} ({det_px/tot_px*100:5.1f}%)")

    # FFT spectrum on largest clean-ish grayscale region (full paper L channel, demeaned)
    gray_w = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY).astype(np.float32)
    gray_w -= gray_w.mean()
    fft = np.fft.fftshift(np.fft.fft2(gray_w))
    mag = np.log1p(np.abs(fft))
    mag_norm = cv2.normalize(mag, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)
    cv2.imwrite(str(OUT_DIR / "07_fft_spectrum.png"), mag_norm)
    cy, cx = mag.shape[0] // 2, mag.shape[1] // 2
    yy, xx = np.ogrid[: mag.shape[0], : mag.shape[1]]
    r = np.sqrt((yy - cy) ** 2 + (xx - cx) ** 2)
    hf_mask = r > min(cy, cx) * 0.35
    hf_vals = mag[hf_mask]
    peak_ratio = float(np.max(hf_vals) / np.median(hf_vals)) if hf_vals.size else 0.0
    print(f"  FFT high-freq peak/median ratio (moire check): {peak_ratio:.2f} (isolated sharp spikes >> 2.0 suggest periodic grid)")

    # Step 8 & 9: Temporary threshold experiments on real1.jpg AND clean 0% synthetics
    print("\n=== STEPS 8 & 9: TEMPORARY THRESHOLD EXPERIMENTS ===")
    bg_b_norm = float(np.median(lab_norm[bg_clean_mask > 0, 2]))
    clean_std = build_sample("clean_0pct", 0.0, seed=10).image_bgr
    clean_shadow = build_sample("clean_shadow", 0.0, diagonal_shadow=True, seed=10).image_bgr
    clean_warm = build_sample("clean_warm", 0.0, color_cast_bgr=(0.55, 0.90, 1.25), seed=10).image_bgr
    clean_cool = build_sample("clean_cool", 0.0, color_cast_bgr=(1.35, 1.02, 0.65), seed=10).image_bgr

    def _prep_lab_hsv(img_bgr: np.ndarray):
        from spray_coverage.paper_detector import detect_paper
        det = detect_paper(img_bgr, DEFAULT_CONFIG.paper)
        norm = normalize_lighting(det.warped_bgr, DEFAULT_CONFIG.lighting)
        return cv2.cvtColor(norm, cv2.COLOR_BGR2LAB), cv2.cvtColor(norm, cv2.COLOR_BGR2HSV)

    clean_sets = [
        ("c0", *_prep_lab_hsv(clean_std)),
        ("c0_sh", *_prep_lab_hsv(clean_shadow)),
        ("c0_wm", *_prep_lab_hsv(clean_warm)),
        ("c0_cl", *_prep_lab_hsv(clean_cool)),
    ]

    def _eval_rule(name: str, fn):
        m_real = fn(lab_norm, hsv_norm)
        cov_real = np.count_nonzero(m_real) / m_real.size * 100.0
        bg_fp = np.count_nonzero(m_real[bg_clean_mask > 0]) / max(np.count_nonzero(bg_clean_mask), 1) * 100.0
        vis_rec = np.count_nonzero(m_real[visible_spot_mask > 0]) / max(np.count_nonzero(visible_spot_mask), 1) * 100.0
        clean_txts = []
        for cname, clab, chsv in clean_sets:
            cm = fn(clab, chsv)
            clean_txts.append(f"{cname}={np.count_nonzero(cm)/cm.size*100:.2f}%")
        print(f"  {name:<30} real={cov_real:6.2f}%  vis_recall={vis_rec:5.1f}%  bg_FP={bg_fp:5.2f}%  | {' '.join(clean_txts)}")

    rules = [
        ("Baseline (b<=138, H80-148)", lambda l, h: (l[:,:,2]<=138) & (h[:,:,0]>=80) & (h[:,:,0]<=148) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=138 (no hue guard)", lambda l, h: l[:,:,2]<=138),
        ("LAB b<=145 (no hue guard)", lambda l, h: l[:,:,2]<=145),
        ("LAB b<=155 (no hue guard)", lambda l, h: l[:,:,2]<=155),
        ("LAB b<=165 (no hue guard)", lambda l, h: l[:,:,2]<=165),
        ("LAB b<=138, H in [70,170]", lambda l, h: (l[:,:,2]<=138) & (h[:,:,0]>=70) & (h[:,:,0]<=170) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=155, H not [15,45]", lambda l, h: (l[:,:,2]<=155) & ((h[:,:,0]<15) | (h[:,:,0]>45)) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=165, H not [15,45]", lambda l, h: (l[:,:,2]<=165) & ((h[:,:,0]<15) | (h[:,:,0]>45)) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=155 OR (L<=bg-45 & b<=170)", lambda l, h: (l[:,:,2]<=155) | ((l[:,:,0]<=l_p75-45) & (l[:,:,2]<=170))),
        ("LAB b<=155, S>=35, V>=12", lambda l, h: (l[:,:,2]<=155) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=165, S>=35, V>=12", lambda l, h: (l[:,:,2]<=165) & (h[:,:,1]>=35) & (h[:,:,2]>=12)),
        ("LAB b<=175, no hue guard", lambda l, h: l[:,:,2]<=175),
        ("LAB b<=median_b-40", lambda l, h: l[:,:,2]<= (np.median(l[:,:,2]) - 40)),
        ("LAB b<=median_b-50", lambda l, h: l[:,:,2]<= (np.median(l[:,:,2]) - 50)),
    ]
    for rname, rfn in rules:
        _eval_rule(rname, rfn)


if __name__ == "__main__":
    main()
