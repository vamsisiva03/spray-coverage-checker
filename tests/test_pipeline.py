"""Pytest suite validating accuracy, robustness, and error handling.

Target accuracy: absolute error <= 2.0 percentage points against exact ground
truth computed from the generated stain mask. Tests are NOT loosened or tuned
to individual images; any failure is reported honestly.
"""

from __future__ import annotations

import sys
from dataclasses import replace
from pathlib import Path

import cv2
import numpy as np
import pytest

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
TESTS = ROOT / "tests"
for p in (SRC, TESTS):
    if str(p) not in sys.path:
        sys.path.insert(0, str(p))

from generate_synthetic import (  # noqa: E402
    build_sample,
    generate_stain_mask,
    make_background,
    render_card,
)
from spray_coverage import (  # noqa: E402
    DEFAULT_CONFIG,
    ImageLoadError,
    ImageQualityError,
    PaperNotFoundError,
    PaperTooSmallError,
    analyze_bgr_image,
    analyze_image,
)

# Fixed project accuracy target (do NOT loosen).
MAX_ABS_ERROR_PP = 2.0

# Typical realistic warm (incandescent/sunset) and cool (shade/overcast) casts.
WARM_CAST_BGR = (0.55, 0.90, 1.25)
COOL_CAST_BGR = (1.35, 1.02, 0.65)


def _assert_accuracy(label: str, measured: float, truth: float) -> None:
    err = abs(measured - truth)
    print(f"\n[{label}] true={truth:.2f}%  measured={measured:.2f}%  abs_err={err:.2f} pp")
    assert err <= MAX_ABS_ERROR_PP, (
        f"{label}: absolute error {err:.2f} pp exceeds target {MAX_ABS_ERROR_PP:.2f} pp "
        f"(true={truth:.2f}%, measured={measured:.2f}%)"
    )


@pytest.mark.parametrize(
    "name,target_cov,seed",
    [
        ("clean_0pct", 0.0, 10),
        ("very_low_1pct", 1.0, 11),
        ("light_5pct", 5.0, 12),
        ("medium_25pct", 25.0, 13),
        ("heavy_60pct", 60.0, 14),
        ("near_100pct", 97.0, 15),
    ],
)
def test_coverage_levels_within_target(name: str, target_cov: float, seed: int) -> None:
    sample = build_sample(name, target_cov, seed=seed)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy(name, result.coverage_percent, sample.true_coverage_percent)


def test_perspective_tilt_within_target() -> None:
    sample = build_sample("tilted_25pct", 25.0, perspective_tilt=True, seed=21)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy("tilted_25pct", result.coverage_percent, sample.true_coverage_percent)


def test_uneven_lighting_and_shadow_within_target() -> None:
    sample = build_sample("shadow_25pct", 25.0, diagonal_shadow=True, seed=22)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy("shadow_25pct", result.coverage_percent, sample.true_coverage_percent)


def test_warm_color_cast_without_ref_card() -> None:
    sample = build_sample("warm_cast_25pct", 25.0, color_cast_bgr=WARM_CAST_BGR, seed=31)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy(
        "warm_cast_no_wb", result.coverage_percent, sample.true_coverage_percent
    )


def test_cool_color_cast_without_ref_card() -> None:
    sample = build_sample("cool_cast_25pct", 25.0, color_cast_bgr=COOL_CAST_BGR, seed=32)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy(
        "cool_cast_no_wb", result.coverage_percent, sample.true_coverage_percent
    )


def test_warm_and_cool_casts_with_reference_card() -> None:
    for label, cast in (("warm_cast_with_wb", WARM_CAST_BGR), ("cool_cast_with_wb", COOL_CAST_BGR)):
        sample = build_sample(
            label, 25.0, color_cast_bgr=cast, include_ref_card=True, seed=33
        )
        result = analyze_bgr_image(
            sample.image_bgr,
            config=DEFAULT_CONFIG,
            reference_card_bbox=sample.reference_card_bbox,
        )
        assert result.white_balance_applied is True
        _assert_accuracy(label, result.coverage_percent, sample.true_coverage_percent)


def test_clean_0pct_not_rejected_by_paper_blur() -> None:
    sample = build_sample("clean_0pct_blur_check", 0.0, seed=10)
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    assert result.paper_blur_score is None
    _assert_accuracy("clean_0pct_blur_check", result.coverage_percent, sample.true_coverage_percent)


def test_tiny_droplets_morph_cleanup_comparison() -> None:
    sample = build_sample("tiny_droplets", 8.0, tiny_only=True, seed=41)
    cfg_default = DEFAULT_CONFIG
    assert cfg_default.segmentation.enable_morph_cleanup is False
    cfg_with_morph = replace(
        DEFAULT_CONFIG,
        segmentation=replace(DEFAULT_CONFIG.segmentation, enable_morph_cleanup=True),
    )
    cfg_old_warp = replace(
        DEFAULT_CONFIG,
        paper=replace(DEFAULT_CONFIG.paper, preserve_source_resolution=False, warp_max_side_px=800),
    )

    res_default = analyze_bgr_image(sample.image_bgr, config=cfg_default)
    res_with_morph = analyze_bgr_image(sample.image_bgr, config=cfg_with_morph)
    res_old_warp = analyze_bgr_image(sample.image_bgr, config=cfg_old_warp)
    lost_pp = res_default.coverage_percent - res_with_morph.coverage_percent
    print(
        f"\n[tiny_droplets] true={sample.true_coverage_percent:.2f}%  "
        f"default(src_res,no_morph)={res_default.coverage_percent:.2f}%  "
        f"with_morph={res_with_morph.coverage_percent:.2f}%  "
        f"old_warp_800(no_morph)={res_old_warp.coverage_percent:.2f}%  "
        f"lost_by_morph={lost_pp:.2f} pp"
    )
    _assert_accuracy(
        "tiny_droplets_default", res_default.coverage_percent, sample.true_coverage_percent
    )


@pytest.mark.parametrize("diameter_px", [1, 2, 3, 4, 6, 8])
def test_droplet_diameter_accuracy(diameter_px: int) -> None:
    sample = build_sample(
        f"diameter_{diameter_px}px",
        8.0,
        fixed_diameter=diameter_px,
        seed=80 + diameter_px,
    )
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy(
        f"diameter_{diameter_px}px", result.coverage_percent, sample.true_coverage_percent
    )


def test_rejects_blurred_paper_on_sharp_cluttered_background() -> None:
    sample = build_sample(
        "blurred_paper_sharp_bg",
        25.0,
        background_kind="cluttered",
        blur_paper_only=True,
        seed=65,
    )
    with pytest.raises(ImageQualityError) as exc_info:
        analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    print(
        f"\n[blurred_paper_sharp_bg] rejected reason={exc_info.value.reason} "
        f"paper_blur_ratio={exc_info.value.metric_value:.4f} < {exc_info.value.threshold:.4f}"
    )
    assert exc_info.value.reason == "paper_too_blurry"


@pytest.mark.parametrize("bg_kind", ["blue", "yellow", "cluttered"])
def test_challenging_backgrounds(bg_kind: str) -> None:
    sample = build_sample(
        f"bg_{bg_kind}_25pct",
        25.0,
        background_kind=bg_kind,
        seed=50,
    )
    result = analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    _assert_accuracy(
        f"bg_{bg_kind} ({result.detection_method})",
        result.coverage_percent,
        sample.true_coverage_percent,
    )


def test_rejects_missing_file(tmp_path: Path) -> None:
    with pytest.raises(ImageLoadError):
        analyze_image(tmp_path / "does_not_exist.png", save_output=False)


def test_rejects_no_paper() -> None:
    no_paper = make_background(720, 960, kind="no_paper", seed=61)
    with pytest.raises(PaperNotFoundError):
        analyze_bgr_image(no_paper, config=DEFAULT_CONFIG)


def test_rejects_blurry_image() -> None:
    sample = build_sample("blurry", 25.0, seed=62)
    blurred = cv2.GaussianBlur(sample.image_bgr, (31, 31), 9.0)
    with pytest.raises(ImageQualityError) as exc_info:
        analyze_bgr_image(blurred, config=DEFAULT_CONFIG)
    assert exc_info.value.reason == "too_blurry"


def test_rejects_dark_image() -> None:
    sample = build_sample("dark", 25.0, seed=63)
    dark = np.clip(sample.image_bgr.astype(np.float32) * 0.12, 0, 255).astype(np.uint8)
    with pytest.raises(ImageQualityError) as exc_info:
        analyze_bgr_image(dark, config=DEFAULT_CONFIG)
    assert exc_info.value.reason == "too_dark"


def test_rejects_too_small_paper() -> None:
    sample = build_sample("too_small", 25.0, small_card=True, seed=64)
    with pytest.raises(PaperTooSmallError) as exc_info:
        analyze_bgr_image(sample.image_bgr, config=DEFAULT_CONFIG)
    assert exc_info.value.area_px < DEFAULT_CONFIG.paper.min_paper_area_px


def test_default_output_folder_and_override(tmp_path: Path) -> None:
    sample = build_sample("save_check", 20.0, seed=71)
    in_path = tmp_path / "sample_card.png"
    cv2.imwrite(str(in_path), sample.image_bgr)

    # Default output directory -> outputs/<stem>_result.png (relative to config).
    custom_out_dir = tmp_path / "outputs"
    cfg = replace(
        DEFAULT_CONFIG,
        visualization=replace(
            DEFAULT_CONFIG.visualization, default_output_dir=str(custom_out_dir)
        ),
    )
    res_default = analyze_image(in_path, config=cfg, save_output=True)
    assert res_default.output_path == str(custom_out_dir / "sample_card_result.png")
    assert Path(res_default.output_path).exists()

    # Explicit --output override.
    override_path = tmp_path / "custom" / "my_overlay.png"
    res_override = analyze_image(in_path, config=cfg, output_path=override_path, save_output=True)
    assert res_override.output_path == str(override_path)
    assert override_path.exists()


def test_full_frame_skips_detection_warns_and_measures_accurately() -> None:
    mask = generate_stain_mask(380, 560, target_coverage_percent=25.0, seed=91)
    true_cov = (float(np.count_nonzero(mask)) / float(mask.size)) * 100.0
    card = render_card(mask, seed=91)

    result = analyze_bgr_image(card, config=DEFAULT_CONFIG, full_frame=True)
    assert result.detection_method == "full_frame"
    assert result.warped_shape == card.shape[:2]
    assert result.paper_area_px == float(card.shape[0] * card.shape[1])
    assert any("entire image is assumed to be water-sensitive paper" in w.lower() for w in result.warnings)
    assert any("< 1500 px" in w for w in result.warnings)
    _assert_accuracy("full_frame_25pct", result.coverage_percent, true_cov)


def test_full_frame_keeps_blur_and_dark_quality_checks() -> None:
    mask = generate_stain_mask(380, 560, target_coverage_percent=25.0, seed=92)
    card = render_card(mask, seed=92)

    blurred = cv2.GaussianBlur(card, (31, 31), 9.0)
    with pytest.raises(ImageQualityError) as blur_exc:
        analyze_bgr_image(blurred, config=DEFAULT_CONFIG, full_frame=True)
    assert blur_exc.value.reason == "too_blurry"

    dark = np.clip(card.astype(np.float32) * 0.12, 0, 255).astype(np.uint8)
    with pytest.raises(ImageQualityError) as dark_exc:
        analyze_bgr_image(dark, config=DEFAULT_CONFIG, full_frame=True)
    assert dark_exc.value.reason == "too_dark"


def test_cli_full_frame_flag(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    if str(ROOT) not in sys.path:
        sys.path.insert(0, str(ROOT))
    import analyze as cli

    mask = generate_stain_mask(380, 560, target_coverage_percent=20.0, seed=93)
    card = render_card(mask, seed=93)
    in_path = tmp_path / "cropped_card.png"
    out_path = tmp_path / "cropped_out.png"
    cv2.imwrite(str(in_path), card)

    rc = cli.main([str(in_path), "--full-frame", "--output", str(out_path)])
    captured = capsys.readouterr()
    assert rc == 0
    assert out_path.exists()
    assert "Detection method:  full_frame" in captured.out
    assert "entire image is assumed to be water-sensitive paper" in captured.out.lower()

    # Without --full-frame, default behaviour still runs paper detection and rejects
    # a tightly cropped card that has no contrasting outer border.
    default_out = tmp_path / "default_out.png"
    rc_default = cli.main([str(in_path), "--output", str(default_out)])
    default_captured = capsys.readouterr()
    assert rc_default == 1
    assert not default_out.exists()
    err_lower = default_captured.err.lower()
    assert "not found" in err_lower or "too small" in err_lower
