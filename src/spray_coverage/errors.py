"""Custom exceptions raised when an input image cannot be measured reliably."""


class SprayCoverageError(Exception):
    """Base error for all Spray Coverage Checker failures."""


class ImageLoadError(SprayCoverageError):
    """Raised when an image path cannot be read or decoded."""


class ImageQualityError(SprayCoverageError):
    """Raised when an image is too dark or too blurry for reliable analysis."""

    def __init__(self, message: str, reason: str, metric_value: float, threshold: float) -> None:
        super().__init__(message)
        self.reason = reason
        self.metric_value = metric_value
        self.threshold = threshold


class PaperNotFoundError(SprayCoverageError):
    """Raised when no valid water-sensitive paper quadrilateral is found."""


class PaperTooSmallError(SprayCoverageError):
    """Raised when the detected paper occupies too few pixels to measure safely."""

    def __init__(
        self,
        message: str,
        area_px: float,
        min_side_px: float,
        min_area_px: float,
        min_side_required: float,
    ) -> None:
        super().__init__(message)
        self.area_px = area_px
        self.min_side_px = min_side_px
        self.min_area_px = min_area_px
        self.min_side_required = min_side_required
