/// Reason codes for user-recoverable image selection or analysis errors.
enum AppErrorKind {
  permissionDenied,
  cameraUnavailable,
  unreadableFile,
  analysisFailed,
  pickerFailed,
}

/// Clear exception carrying a farmer-friendly message suitable for display.
class AnalysisException implements Exception {
  const AnalysisException(this.kind, this.message, {this.details});

  final AppErrorKind kind;
  final String message;
  final String? details;

  @override
  String toString() =>
      details == null ? 'AnalysisException($kind): $message' : 'AnalysisException($kind): $message ($details)';
}
