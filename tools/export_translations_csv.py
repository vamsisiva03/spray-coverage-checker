"""Export mobile ARB files into docs/translations_review.csv for native & ag-expert review."""

from __future__ import annotations

import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
L10N_DIR = ROOT / "mobile" / "lib" / "l10n"
OUT_CSV = ROOT / "docs" / "translations_review.csv"

PLACEHOLDER_RE = re.compile(r"\{([a-zA-Z0-9_]+)\}")


def load_arb(code: str) -> dict[str, str]:
    path = L10N_DIR / f"app_{code}.arb"
    data = json.loads(path.read_text(encoding="utf-8"))
    return {k: str(v) for k, v in data.items() if not k.startswith("@")}


def main() -> None:
    en = load_arb("en")
    ta = load_arb("ta")
    te = load_arb("te")
    hi = load_arb("hi")

    OUT_CSV.parent.mkdir(parents=True, exist_ok=True)
    with OUT_CSV.open("w", newline="", encoding="utf-8-sig") as fh:
        writer = csv.writer(fh)
        writer.writerow(
            [
                "key",
                "placeholders",
                "en",
                "ta",
                "te",
                "hi",
                "review_status",
                "notes",
            ]
        )
        for key in en:
            placeholders = ", ".join(sorted(set(PLACEHOLDER_RE.findall(en[key]))))
            writer.writerow(
                [
                    key,
                    placeholders,
                    en[key],
                    ta.get(key, ""),
                    te.get(key, ""),
                    hi.get(key, ""),
                    "NEEDS_NATIVE_REVIEW",
                    "Keep {placeholders} unchanged. Use simple farmer-friendly wording; no good/bad judgment or pesticide advice.",
                ]
            )
    print(f"Exported {len(en)} strings to {OUT_CSV}")


if __name__ == "__main__":
    main()
