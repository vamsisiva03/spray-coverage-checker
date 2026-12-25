"""Coverage percentage calculation from a binary stain mask."""

from __future__ import annotations

from typing import Tuple

import numpy as np


def calculate_coverage(stain_mask: np.ndarray) -> Tuple[int, int, float]:
    """Return ``(stained_pixels, total_paper_pixels, coverage_percent)``."""
    total_pixels = int(stain_mask.size)
    if total_pixels == 0:
        return 0, 0, 0.0
    stained_pixels = int(np.count_nonzero(stain_mask))
    coverage_percent = (stained_pixels / total_pixels) * 100.0
    return stained_pixels, total_pixels, float(coverage_percent)
