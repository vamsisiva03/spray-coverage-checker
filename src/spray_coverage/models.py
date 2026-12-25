"""Data models returned by the Spray Coverage Checker pipeline."""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import List, Tuple

import numpy as np


@dataclass
class AnalysisResult:
    """Structured output of analysing a single water-sensitive paper image."""

    coverage_percent: float
    stained_pixels: int
    total_paper_pixels: int
    blur_score: float
    global_brightness: float
    paper_brightness: float
    paper_area_px: float
    paper_min_side_px: float
    paper_max_side_px: float
    paper_corners: np.ndarray  # Shape (4, 2) in original image coords (TL, TR, BR, BL)
    warped_image: np.ndarray  # Flat BGR paper crop after perspective warp + margin trim
    normalized_image: np.ndarray  # Flat BGR paper crop after lighting normalization
    stain_mask: np.ndarray  # Binary uint8 mask (0 or 255) matching warped_image
    overlay_image: np.ndarray  # Annotated side-by-side output BGR image
    detection_method: str
    paper_blur_score: float | None = None
    white_balance_applied: bool = False
    warnings: List[str] = field(default_factory=list)
    output_path: str | None = None

    @property
    def warped_shape(self) -> Tuple[int, int]:
        """Return (height, width) of the cropped flat paper image."""
        return self.warped_image.shape[:2]
