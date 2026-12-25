"""Compare measured results.csv against user-supplied reference coverage values.

Expected reference CSV columns:
  - filename                   (matches filename column in results.csv)
  - reference_coverage_percent (numeric ground truth from e.g. scanner/ImageJ)
  - lighting_condition         (e.g. direct_sun, shade, cloudy, indoor_warm)

Optional columns are ignored. Never fabricates missing values.
"""

from __future__ import annotations

import argparse
import csv
import math
import sys
from collections import defaultdict
from pathlib import Path
from typing import Optional

REQUIRED_REF_COLUMNS = {"filename", "reference_coverage_percent", "lighting_condition"}


def _load_results_csv(path: Path) -> dict[str, dict[str, str]]:
    if not path.exists():
        raise FileNotFoundError(f"Results CSV not found: {path}")
    with path.open("r", newline="", encoding="utf-8") as fh:
        reader = csv.DictReader(fh)
        if not reader.fieldnames or "filename" not in reader.fieldnames:
            raise ValueError(f"Results CSV missing 'filename' column: {path}")
        return {row["filename"].strip(): row for row in reader if row.get("filename", "").strip()}


def _load_reference_csv(path: Path) -> list[dict[str, str]]:
    if not path.exists():
        raise FileNotFoundError(f"Reference CSV not found: {path}")
    with path.open("r", newline="", encoding="utf-8") as fh:
        reader = csv.DictReader(fh)
        fields = set(reader.fieldnames or [])
        missing = REQUIRED_REF_COLUMNS - fields
        if missing:
            raise ValueError(
                f"Reference CSV missing required column(s): {', '.join(sorted(missing))}"
            )
        return [row for row in reader if row.get("filename", "").strip()]


def _stats(errors: list[tuple[float, float]]) -> tuple[float, float, float, float]:
    """Return (mean_signed_err, mae, rmse, max_abs_err) from (signed, abs) pairs."""
    n = len(errors)
    mean_signed = sum(s for s, _ in errors) / n
    mae = sum(a for _, a in errors) / n
    rmse = math.sqrt(sum(a * a for _, a in errors) / n)
    max_abs = max(a for _, a in errors)
    return mean_signed, mae, rmse, max_abs


def compare(
    results_csv: Path,
    reference_csv: Path,
    output_csv: Optional[Path] = None,
) -> int:
    results = _load_results_csv(results_csv)
    references = _load_reference_csv(reference_csv)

    if not references:
        print(f"Reference CSV has no data rows: {reference_csv}")
        print(
            "Fill in filename, reference_coverage_percent, and lighting_condition "
            "using your actual reference measurements and re-run."
        )
        return 0

    comparison_rows: list[dict[str, str]] = []
    by_lighting: dict[str, list[tuple[float, float]]] = defaultdict(list)
    by_lighting_counts: dict[str, dict[str, int]] = defaultdict(
        lambda: {"total": 0, "measured": 0, "missing_or_error": 0}
    )
    overall_errors: list[tuple[float, float]] = []

    for ref in references:
        fname = ref["filename"].strip()
        lighting = ref["lighting_condition"].strip() or "unspecified"
        raw_ref_val = ref["reference_coverage_percent"].strip()
        try:
            ref_cov = float(raw_ref_val)
        except ValueError as exc:
            raise ValueError(
                f"Invalid reference_coverage_percent '{raw_ref_val}' for '{fname}'."
            ) from exc

        by_lighting_counts[lighting]["total"] += 1
        res = results.get(fname)

        if res is None:
            by_lighting_counts[lighting]["missing_or_error"] += 1
            comparison_rows.append(
                {
                    "filename": fname,
                    "lighting_condition": lighting,
                    "reference_coverage_percent": f"{ref_cov:.4f}",
                    "measured_coverage_percent": "",
                    "signed_error_pp": "",
                    "abs_error_pp": "",
                    "status": "missing_in_results",
                    "error": "Filename not found in results CSV",
                }
            )
            continue

        if res.get("status") != "ok" or not res.get("coverage_percent", "").strip():
            by_lighting_counts[lighting]["missing_or_error"] += 1
            comparison_rows.append(
                {
                    "filename": fname,
                    "lighting_condition": lighting,
                    "reference_coverage_percent": f"{ref_cov:.4f}",
                    "measured_coverage_percent": "",
                    "signed_error_pp": "",
                    "abs_error_pp": "",
                    "status": res.get("status", "error"),
                    "error": res.get("error", ""),
                }
            )
            continue

        meas_cov = float(res["coverage_percent"])
        signed_err = meas_cov - ref_cov
        abs_err = abs(signed_err)

        by_lighting_counts[lighting]["measured"] += 1
        by_lighting[lighting].append((signed_err, abs_err))
        overall_errors.append((signed_err, abs_err))

        comparison_rows.append(
            {
                "filename": fname,
                "lighting_condition": lighting,
                "reference_coverage_percent": f"{ref_cov:.4f}",
                "measured_coverage_percent": f"{meas_cov:.4f}",
                "signed_error_pp": f"{signed_err:+.4f}",
                "abs_error_pp": f"{abs_err:.4f}",
                "status": "ok",
                "error": "",
            }
        )

    print("PER-IMAGE COMPARISON")
    print(
        f"{'filename':<28} {'lighting':<16} {'ref%':>8} {'meas%':>8} "
        f"{'err(pp)':>9} {'|err|':>8}  status"
    )
    print("-" * 92)
    for row in comparison_rows:
        meas_txt = f"{float(row['measured_coverage_percent']):8.2f}" if row["measured_coverage_percent"] else f"{'-':>8}"
        err_txt = f"{float(row['signed_error_pp']):+9.2f}" if row["signed_error_pp"] else f"{'-':>9}"
        abs_txt = f"{float(row['abs_error_pp']):8.2f}" if row["abs_error_pp"] else f"{'-':>8}"
        ref_txt = f"{float(row['reference_coverage_percent']):8.2f}"
        status_note = row["status"]
        if row["error"]:
            status_note = f"{status_note}: {row['error']}"
        print(
            f"{row['filename']:<28} {row['lighting_condition']:<16} "
            f"{ref_txt} {meas_txt} {err_txt} {abs_txt}  {status_note}"
        )

    print("\nERROR BY LIGHTING CONDITION")
    print(
        f"{'lighting':<18} {'total':>6} {'ok':>4} {'err':>4} "
        f"{'bias(pp)':>10} {'MAE(pp)':>9} {'RMSE(pp)':>9} {'max|err|':>9}"
    )
    print("-" * 78)
    for lighting in sorted(by_lighting_counts):
        counts = by_lighting_counts[lighting]
        errs = by_lighting.get(lighting, [])
        if errs:
            bias, mae, rmse, max_abs = _stats(errs)
            print(
                f"{lighting:<18} {counts['total']:>6} {counts['measured']:>4} "
                f"{counts['missing_or_error']:>4} {bias:>+10.2f} {mae:>9.2f} "
                f"{rmse:>9.2f} {max_abs:>9.2f}"
            )
        else:
            print(
                f"{lighting:<18} {counts['total']:>6} {counts['measured']:>4} "
                f"{counts['missing_or_error']:>4} {'-':>10} {'-':>9} {'-':>9} {'-':>9}"
            )

    if overall_errors:
        bias, mae, rmse, max_abs = _stats(overall_errors)
        print("-" * 78)
        print(
            f"{'OVERALL':<18} {len(comparison_rows):>6} {len(overall_errors):>4} "
            f"{len(comparison_rows) - len(overall_errors):>4} {bias:>+10.2f} {mae:>9.2f} "
            f"{rmse:>9.2f} {max_abs:>9.2f}"
        )

    if output_csv is not None:
        output_csv.parent.mkdir(parents=True, exist_ok=True)
        fieldnames = [
            "filename",
            "lighting_condition",
            "reference_coverage_percent",
            "measured_coverage_percent",
            "signed_error_pp",
            "abs_error_pp",
            "status",
            "error",
        ]
        with output_csv.open("w", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(comparison_rows)
        print(f"\nSaved comparison CSV to: {output_csv}")

    return 0


def main(argv: Optional[list[str]] = None) -> int:
    parser = argparse.ArgumentParser(
        description="Compare results.csv from run_real_images.py against reference CSV values."
    )
    parser.add_argument("results_csv", type=Path, help="Path to results.csv from run_real_images.py.")
    parser.add_argument(
        "reference_csv",
        type=Path,
        help="Path to reference CSV (columns: filename, reference_coverage_percent, lighting_condition).",
    )
    parser.add_argument(
        "--output-csv",
        type=Path,
        default=None,
        help="Optional path to save merged per-image comparison CSV.",
    )
    args = parser.parse_args(argv)
    try:
        return compare(args.results_csv, args.reference_csv, output_csv=args.output_csv)
    except (FileNotFoundError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
