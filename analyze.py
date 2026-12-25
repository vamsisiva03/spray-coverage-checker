"""CLI entry point for the Spray Coverage Checker Phase 1 prototype."""

from __future__ import annotations

import argparse
import sys
from dataclasses import replace
from pathlib import Path
from typing import Optional, Tuple

# Ensure local src/ package is importable when running directly from repo root.
ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from spray_coverage import DEFAULT_CONFIG, SprayCoverageError, analyze_image  # noqa: E402


def _parse_bbox(raw: Optional[str]) -> Optional[Tuple[int, int, int, int]]:
    if not raw:
        return None
    parts = [p.strip() for p in raw.split(",")]
    if len(parts) != 4:
        raise argparse.ArgumentTypeError("--ref-card must be formatted as x,y,w,h")
    try:
        x, y, w, h = (int(p) for p in parts)
    except ValueError as exc:
        raise argparse.ArgumentTypeError("--ref-card values must be integers") from exc
    return x, y, w, h


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Measure blue spray-droplet coverage (%) on yellow water-sensitive paper."
    )
    parser.add_argument("image", help="Path to the input photo.")
    parser.add_argument(
        "--output",
        "-o",
        default=None,
        help="Optional output image path. Defaults to outputs/<name>_result.png.",
    )
    parser.add_argument(
        "--morph",
        action="store_true",
        help="Enable morphological opening cleanup (off by default to preserve tiny droplets).",
    )
    parser.add_argument(
        "--no-morph",
        action="store_true",
        help="Explicitly disable morphological opening cleanup (already the default).",
    )
    parser.add_argument(
        "--ref-card",
        type=_parse_bbox,
        default=None,
        help="Optional neutral reference card box x,y,w,h for white balance.",
    )
    parser.add_argument(
        "--full-frame",
        action="store_true",
        help=(
            "Treat the entire image as already-cropped water-sensitive paper "
            "(skips paper detection and perspective correction; keeps quality checks)."
        ),
    )
    return parser


def main(argv: Optional[list[str]] = None) -> int:
    args = build_parser().parse_args(argv)
    config = DEFAULT_CONFIG
    if args.morph and args.no_morph:
        print("ERROR: Choose only one of --morph or --no-morph.", file=sys.stderr)
        return 1
    if args.morph:
        seg = replace(config.segmentation, enable_morph_cleanup=True)
        config = replace(config, segmentation=seg)
    elif args.no_morph:
        seg = replace(config.segmentation, enable_morph_cleanup=False)
        config = replace(config, segmentation=seg)

    try:
        result = analyze_image(
            args.image,
            config=config,
            output_path=args.output,
            save_output=True,
            reference_card_bbox=args.ref_card,
            full_frame=args.full_frame,
        )
    except SprayCoverageError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    print(f"Coverage:          {result.coverage_percent:.2f}%")
    print(f"Stained pixels:    {result.stained_pixels:,} / {result.total_paper_pixels:,}")
    print(f"Detection method:  {result.detection_method}")
    print(
        f"Paper size (orig): area={result.paper_area_px:,.0f} px, "
        f"min_side={result.paper_min_side_px:.1f} px, "
        f"max_side={result.paper_max_side_px:.1f} px"
    )
    paper_blur_text = (
        f"{result.paper_blur_score:.4f}" if result.paper_blur_score is not None else "n/a (uniform)"
    )
    print(
        f"Quality metrics:   blur={result.blur_score:.1f}, "
        f"paper_blur={paper_blur_text}, "
        f"global_brightness={result.global_brightness:.1f}, "
        f"paper_brightness={result.paper_brightness:.1f}"
    )
    print(f"White balance:     {'reference card' if result.white_balance_applied else 'none'}")
    print(f"Output saved to:   {result.output_path}")
    for warning in result.warnings:
        print(f"Note:              {warning}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
