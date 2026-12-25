"""Spray Coverage Checker - Phase 1 OpenCV measurement engine."""

from .analyzer import analyze_image, analyze_bgr_image, save_result_image
from .config import DEFAULT_CONFIG, AppConfig
from .errors import (
    ImageLoadError,
    ImageQualityError,
    PaperNotFoundError,
    PaperTooSmallError,
    SprayCoverageError,
)
from .models import AnalysisResult

__all__ = [
    "DEFAULT_CONFIG",
    "AnalysisResult",
    "AppConfig",
    "ImageLoadError",
    "ImageQualityError",
    "PaperNotFoundError",
    "PaperTooSmallError",
    "SprayCoverageError",
    "analyze_bgr_image",
    "analyze_image",
    "save_result_image",
]
