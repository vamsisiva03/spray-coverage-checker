// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Spray Coverage Checker';

  @override
  String get appTagline =>
      'Check how much of your yellow spray paper is covered with blue droplets.';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get history => 'History';

  @override
  String get howToUse => 'How to Use';

  @override
  String get language => 'Language';

  @override
  String get chooseLanguageTitle => 'Choose Language';

  @override
  String get chooseLanguageSubtitle =>
      'You can change this later from the Home screen.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get analyze => 'Analyze';

  @override
  String get retake => 'Retake';

  @override
  String get retry => 'Retry';

  @override
  String get newTest => 'New Test';

  @override
  String get back => 'Back';

  @override
  String get demoBannerTitle => 'DEMO DATA - not a real measurement';

  @override
  String get demoBannerSubtitle => 'This screen shows sample numbers only.';

  @override
  String get howToUseTitle => 'How to Use';

  @override
  String get howToUseIntro =>
      'Follow these 5 steps for a clear photo of your water-sensitive paper:';

  @override
  String get howToUseStep1 =>
      'Place the yellow paper flat where spray will land.';

  @override
  String get howToUseStep2 => 'Spray the area as usual.';

  @override
  String get howToUseStep3 =>
      'Let the paper dry completely before touching it.';

  @override
  String get howToUseStep4 =>
      'Photograph the paper flat in even light, without shadows or glare.';

  @override
  String get howToUseStep5 =>
      'Hold the phone steady directly above the paper so all four corners show.';

  @override
  String get howToUseTipTitle => 'Helpful tip';

  @override
  String get howToUseTipBody =>
      'Place the card on a plain dark surface (like soil or cloth) so the edges are easy to see.';

  @override
  String get previewTitle => 'Check Photo';

  @override
  String get previewHint =>
      'Pinch with two fingers to zoom. Make sure the whole card is sharp and flat.';

  @override
  String get analyzingTitle => 'Checking photo...';

  @override
  String get analyzingSubtitle => 'Please wait a moment.';

  @override
  String get unreadableImageTitle => 'Could not open this photo';

  @override
  String get unreadableImageMessage =>
      'The image file could not be read. Please take or choose another photo.';

  @override
  String get resultTitle => 'Spray Result';

  @override
  String get coverageLabel => 'Paper covered (test estimate)';

  @override
  String get estimateDisclaimer =>
      'Test estimate only. Accuracy on real water-sensitive paper is not yet validated. Purple or very small droplets may be missed.';

  @override
  String get highlightedImageTitle => 'Detected Stains Preview';

  @override
  String get highlightedImagePlaceholder =>
      'Highlighted stain overlay will appear here once analysis completes.';

  @override
  String get warningsTitle => 'Notes & Warnings';

  @override
  String get noWarnings => 'No warnings.';

  @override
  String get pixelsSummaryLabel => 'Stained pixels';

  @override
  String get demoPixelsSummaryLabel => 'Demo pixel count';

  @override
  String pixelsRatio(String stained, String total) {
    return '$stained / $total';
  }

  @override
  String get detectionMethodLabel => 'Detection method';

  @override
  String get overlayZoomHint =>
      'Pinch with two fingers to zoom the stain overlay.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmptyTitle => 'No saved tests yet';

  @override
  String get historyEmptyMessage =>
      'Past spray coverage checks will appear here automatically after you analyze a photo.';

  @override
  String get historyDeleteOneTitle => 'Delete this test?';

  @override
  String get historyDeleteOneBody =>
      'This will remove the saved result and its copied photos from your phone.';

  @override
  String get historyDeleteAllTitle => 'Delete all history?';

  @override
  String get historyDeleteAllBody =>
      'This will permanently remove all saved tests and photos from your phone.';

  @override
  String get delete => 'Delete';

  @override
  String get deleteAll => 'Delete All';

  @override
  String get cancel => 'Cancel';

  @override
  String get historyLoadError => 'Could not load saved history.';

  @override
  String get historyCorruptNote =>
      'The saved history file was damaged. A backup copy was kept safely in app storage.';

  @override
  String get historySaveFailedWarning =>
      'Could not save this test to History (phone storage may be full or unavailable).';

  @override
  String get savedImageMissing => 'Saved image file is missing.';

  @override
  String get appVersionLabel => 'App version';

  @override
  String get labelTitle => 'Test label';

  @override
  String get addLabel => 'Add label';

  @override
  String get editLabel => 'Edit label';

  @override
  String get labelHint => 'For example: Top leaf, Bottom leaf';

  @override
  String get saveLabel => 'Save label';

  @override
  String get clearLabel => 'Clear';

  @override
  String get quickLabelTopLeaf => 'Top leaf';

  @override
  String get quickLabelMiddleLeaf => 'Middle leaf';

  @override
  String get quickLabelBottomLeaf => 'Bottom leaf';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorPermissionDenied =>
      'Access to the camera or photos was denied. Please allow it in your phone Settings and try again.';

  @override
  String get errorCameraUnavailable =>
      'Could not open the camera app. Check that a camera app is available and try again.';

  @override
  String get errorUnreadableFile =>
      'The selected photo could not be read or is empty. Please choose another photo.';

  @override
  String get errorAnalysisFailed =>
      'We could not finish checking this photo. Please try again.';

  @override
  String get errorGenericPicker =>
      'Could not get a photo right now. Please try again.';

  @override
  String errorTooDark(String value, String threshold) {
    return 'Image is too dark (brightness $value is below $threshold). Retake the photo in brighter, even light.';
  }

  @override
  String errorTooBlurry(String value, String threshold) {
    return 'Image is too blurry (sharpness $value is below $threshold). Hold the phone steady and tap to focus on the paper.';
  }

  @override
  String errorPaperTooDark(String value, String threshold) {
    return 'The paper is too dark (brightness $value is below $threshold). Move to brighter, even light.';
  }

  @override
  String errorPaperTooBlurry(String value, String threshold) {
    return 'The paper is too blurry (sharpness $value is below $threshold), even if the background looks sharp. Tap on the paper to focus and retake.';
  }

  @override
  String get errorPaperNotFound =>
      'Paper not found. Place the full yellow card flat on a contrasting surface with all four corners visible.';

  @override
  String errorPaperTooSmall(String area, String minArea) {
    return 'The paper is too small in the photo (area $area px, needs at least $minArea px). Move the phone closer.';
  }

  @override
  String get warningNoReferenceCard =>
      'No neutral reference card provided; strong warm or cool light can shift the estimate.';

  @override
  String get warningFullFrameMode =>
      'Full-frame mode: paper detection was skipped; the whole image is assumed to be paper.';

  @override
  String warningPaperLongSideLow(String longSide, String recommended) {
    return 'Detected paper long side is $longSide px (under $recommended px recommended); very small droplets may be missed. Move closer or use higher resolution.';
  }

  @override
  String warningHistoryCorruptWithBackup(String backupPath) {
    return 'Saved history file could not be read. A backup copy was kept at $backupPath.';
  }

  @override
  String get lostDataRecoveredNote =>
      'Your last photo was recovered after the app restarted.';

  @override
  String get listen => 'Listen';

  @override
  String get stopListening => 'Stop';

  @override
  String get repeatAudio => 'Repeat';

  @override
  String get slowSpeech => 'Slow voice';

  @override
  String playLanguageSample(String languageName) {
    return 'Hear $languageName';
  }

  @override
  String get voiceUnavailableTitle => 'Offline voice not installed';

  @override
  String voiceUnavailableMessage(String languageName) {
    return 'No offline voice is installed for $languageName. Open phone Settings, go to Accessibility, then Text-to-speech output, and install the voice data. The app will not speak in another language.';
  }

  @override
  String get voiceErrorMessage =>
      'Could not start voice playback on this phone. Please check your text-to-speech settings.';

  @override
  String get talkBackActiveNote =>
      'Screen reader is active. Tap Listen only if you want extra voice guidance.';

  @override
  String speechPercentWhole(String whole) {
    return '$whole percent';
  }

  @override
  String speechPercentDecimal(String whole, String decimal) {
    return '$whole point $decimal percent';
  }

  @override
  String get speechHomeSummary =>
      'Spray Coverage Checker. Tap Take Photo to photograph your yellow paper. Or tap Choose from Gallery. You can also open History, How to Use, or Language.';

  @override
  String get speechHowToUseSummary =>
      'How to use. Step 1: Place the yellow paper flat where spray will land. Step 2: Spray as usual. Step 3: Let the paper dry completely. Step 4: Take a flat photo in even light, without shadows or glare. Step 5: Hold the phone steady above the paper so all four corners show.';

  @override
  String get speechPreviewSummary =>
      'Check photo. Pinch with two fingers to zoom. Make sure the whole card is sharp and flat. Tap Analyze to check, or tap Retake to take another photo.';

  @override
  String speechResultIntro(String percent) {
    return 'Result. About $percent of the paper is covered. This is a test estimate only. Accuracy on real paper is not yet validated. Purple or very small droplets may be missed.';
  }

  @override
  String get speechResultDemoNote =>
      'This is demo data, not a real measurement.';

  @override
  String get speechResultWarningsIntro => 'Notes to check.';

  @override
  String get speechResultNextAction =>
      'Next, you can retake the photo in even light, or check another leaf position.';

  @override
  String get speechErrorPrefix => 'Photo could not be checked.';

  @override
  String get speechErrorNextAction =>
      'Please retake the photo flat in bright, even light, with all four corners visible.';

  @override
  String get speechLanguageSample => 'This is English.';
}
