"""Batch-run the measurement engine on all photos in tests/real_images/.

Saves for each image:
  - Annotated side-by-side overlay: <output-dir>/<stem>_result.png
  - Binary stain mask (0/255 PNG): <output-dir>/masks/<stem>_mask.png
And writes a summary CSV:
  - <output-dir>/results.csv
"""

from __future__ import annotations

import argparse
import csv
import sys
from pathlib import Path
from typing import Optional

import cv2

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from spray_coverage import DEFAULT_CONFIG, SprayCoverageError, analyze_image  # noqa: E402

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tif", ".tiff"}

CSV_COLUMNS = [
    "filename",
    "status",
    "coverage_percent",
    "image_width",
    "image_height",
    "paper_long_side_px",
    "paper_short_side_px",
    "warped_width",
    "warped_height",
    "blur_score",
    "paper_blur_score",
    "detection_method",
    "stain_mask_path",
    "overlay_path",
    "error",
    "warnings",
]


def _probe_resolution(img_path: Path) -> tuple[str, str]:
    """Read image dimensions without failing the batch if decoding breaks."""
    img = cv2.imread(str(img_path), cv2.IMREAD_COLOR)
    if img is None or img.size == 0:
        return "", ""
    h, w = img.shape[:2]
    return str(w), str(h)


def run_batch(input_dir: Path, output_dir: Path, csv_path: Optional[Path] = None) -> int:
    print("NOTE: Accuracy on real water-sensitive paper is NOT yet validated.")
    print("      Use these results for visual inspection and reference comparison.\n")

    if not input_dir.exists():
        print(f"Input directory does not exist: {input_dir}")
        return 1

    images = sorted(
        p for p in input_dir.iterdir() if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
    )
    if not images:
        print(f"No images found in {input_dir}.")
        print("Add real WSP photos (.jpg, .png, etc.) to tests/real_images/ and re-run.")
        return 0

    masks_dir = output_dir / "masks"
    output_dir.mkdir(parents=True, exist_ok=True)
    masks_dir.mkdir(parents=True, exist_ok=True)
    target_csv = csv_path if csv_path is not None else output_dir / "results.csv"
    target_csv.parent.mkdir(parents=True, exist_ok=True)

    rows: list[dict[str, str]] = []
    ok_count = 0
    err_count = 0

    print(
        f"Found {len(images)} image(s) in {input_dir}.\n"
        f"  Overlays -> {output_dir}\n"
        f"  Masks    -> {masks_dir}\n"
        f"  CSV      -> {target_csv}\n"
    )
    for img_path in images:
        out_path = output_dir / f"{img_path.stem}_result.png"
        mask_path = masks_dir / f"{img_path.stem}_mask.png"
        img_w, img_h = _probe_resolution(img_path)

        try:
            result = analyze_image(
                img_path,
                config=DEFAULT_CONFIG,
                output_path=out_path,
                save_output=True,
            )
            saved_mask = cv2.imwrite(str(mask_path), result.stain_mask)
            if not saved_mask:
                raise OSError(f"Failed to save stain mask to: {mask_path}")

            ok_count += 1
            warped_h, warped_w = result.warped_shape
            paper_blur_str = (
                f"{result.paper_blur_score:.4f}" if result.paper_blur_score is not None else ""
            )
            rows.append(
                {
                    "filename": img_path.name,
                    "status": "ok",
                    "coverage_percent": f"{result.coverage_percent:.4f}",
                    "image_width": img_w,
                    "image_height": img_h,
                    "paper_long_side_px": f"{result.paper_max_side_px:.1f}",
                    "paper_short_side_px": f"{result.paper_min_side_px:.1f}",
                    "warped_width": str(warped_w),
                    "warped_height": str(warped_h),
                    "blur_score": f"{result.blur_score:.2f}",
                    "paper_blur_score": paper_blur_str,
                    "detection_method": result.detection_method,
                    "stain_mask_path": str(mask_path),
                    "overlay_path": str(out_path),
                    "error": "",
                    "warnings": " | ".join(result.warnings),
                }
            )
            print(
                f"[OK]   {img_path.name:<30} coverage={result.coverage_percent:6.2f}%  "
                f"long_side={result.paper_max_side_px:6.0f}px  blur={result.blur_score:6.1f}  "
                f"mask={mask_path.name}"
            )
            for warning in result.warnings:
                print(f"       WARN: {warning}")
        except (SprayCoverageError, OSError) as exc:
            err_count += 1
            rows.append(
                {
                    "filename": img_path.name,
                    "status": "error",
                    "coverage_percent": "",
                    "image_width": img_w,
                    "image_height": img_h,
                    "paper_long_side_px": "",
                    "paper_short_side_px": "",
                    "warped_width": "",
                    "warped_height": "",
                    "blur_score": "",
                    "paper_blur_score": "",
                    "detection_method": "",
                    "stain_mask_path": "",
                    "overlay_path": "",
                    "error": str(exc),
                    "warnings": "",
                }
            )
            print(f"[ERR]  {img_path.name:<30} {exc}")

    with target_csv.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=CSV_COLUMNS)
        writer.writeheader()
        writer.writerows(rows)

    print(f"\nDone: {ok_count} analysed, {err_count} rejected/failed.")
    print(f"Saved CSV report to: {target_csv}")
    return 0


def main(argv: Optional[list[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Run Spray Coverage Checker on real photos.")
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=ROOT / "tests" / "real_images",
        help="Folder containing real WSP photos (default: tests/real_images).",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=ROOT / "outputs" / "real_images",
        help="Folder for overlays, masks, and CSV report (default: outputs/real_images).",
    )
    parser.add_argument(
        "--csv",
        type=Path,
        default=None,
        help="Optional CSV output path (default: <output-dir>/results.csv).",
    )
    args = parser.parse_args(argv)
    return run_batch(args.input_dir, args.output_dir, csv_path=args.csv)


if __name__ == "__main__":
    raise SystemExit(main())
