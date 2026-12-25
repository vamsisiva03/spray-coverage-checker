/// Centralized user-facing strings.
///
/// Keeping every label, instruction, and error message in one place makes it
/// straightforward to move to Flutter ARB localization files for Tamil (ta)
/// and Telugu (te) later.
class AppStrings {
  const AppStrings._();

  // App identity
  static const String appTitle = 'Spray Coverage Checker';
  static const String appTagline =
      'Check how much of your yellow spray paper is covered with blue droplets.';

  // Navigation / Buttons
  static const String takePhoto = 'Take Photo';
  static const String chooseFromGallery = 'Choose from Gallery';
  static const String history = 'History';
  static const String howToUse = 'How to Use';
  static const String analyze = 'Analyze';
  static const String retake = 'Retake';
  static const String retry = 'Retry';
  static const String newTest = 'New Test';
  static const String back = 'Back';

  // Demo banner
  static const String demoBannerTitle = 'DEMO DATA - not a real measurement';
  static const String demoBannerSubtitle =
      'Phase 2 Step 1 shows sample numbers only. Real analysis comes next.';

  // How to Use screen
  static const String howToUseTitle = 'How to Use';
  static const String howToUseIntro =
      'Follow these 5 steps for a clear photo of your water-sensitive paper:';
  static const List<String> howToUseSteps = <String>[
    'Place the yellow paper flat where spray will land.',
    'Spray the area as usual.',
    'Let the paper dry completely before touching it.',
    'Photograph the paper flat in even light, without shadows or glare.',
    'Hold the phone steady directly above the paper so all four corners show.',
  ];
  static const String howToUseTipTitle = 'Helpful tip';
  static const String howToUseTipBody =
      'Place the card on a plain dark surface (like soil or cloth) so the edges are easy to see.';

  // Preview screen
  static const String previewTitle = 'Check Photo';
  static const String previewHint =
      'Pinch with two fingers to zoom. Make sure the whole card is sharp and flat.';
  static const String analyzingTitle = 'Checking photo...';
  static const String analyzingSubtitle = 'Please wait a moment.';
  static const String unreadableImageTitle = 'Could not open this photo';
  static const String unreadableImageMessage =
      'The image file could not be read. Please take or choose another photo.';

  // Result screen
  static const String resultTitle = 'Spray Result';
  static const String coverageLabel = 'Paper covered';
  static const String highlightedImageTitle = 'Detected Stains Preview';
  static const String highlightedImagePlaceholder =
      'Highlighted stain overlay will appear here once real analysis is connected.';
  static const String warningsTitle = 'Notes & Warnings';
  static const String noWarnings = 'No warnings.';
  static const String pixelsSummaryLabel = 'Stained pixels';
  static const String demoPixelsSummaryLabel = 'Demo pixel count';
  static const String detectionMethodLabel = 'Detection method';
  static const String overlayZoomHint = 'Pinch with two fingers to zoom the stain overlay.';

  // History screen
  static const String historyTitle = 'History';
  static const String historyEmptyTitle = 'No saved tests yet';
  static const String historyEmptyMessage =
      'Past spray coverage checks will appear here in a later update.';

  // Errors
  static const String errorTitle = 'Something went wrong';
  static const String errorPermissionDenied =
      'Access to the camera or photos was denied. Please allow it in your phone Settings and try again.';
  static const String errorCameraUnavailable =
      'Could not open the camera app. Check that a camera app is available and try again.';
  static const String errorUnreadableFile =
      'The selected photo could not be read or is empty. Please choose another photo.';
  static const String errorAnalysisFailed =
      'We could not finish checking this photo. Please try again.';
  static const String errorGenericPicker =
      'Could not get a photo right now. Please try again.';
  static const String lostDataRecoveredNote =
      'Your last photo was recovered after the app restarted.';
}
