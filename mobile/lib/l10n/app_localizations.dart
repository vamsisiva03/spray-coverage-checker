import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('ta'),
    Locale('te'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray Coverage Checker'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Check how much of your yellow spray paper is covered with blue droplets.'**
  String get appTagline;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @howToUse.
  ///
  /// In en, this message translates to:
  /// **'How to Use'**
  String get howToUse;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change this later from the Home screen.'**
  String get chooseLanguageSubtitle;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @analyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze'**
  String get analyze;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @newTest.
  ///
  /// In en, this message translates to:
  /// **'New Test'**
  String get newTest;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @demoBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'DEMO DATA - not a real measurement'**
  String get demoBannerTitle;

  /// No description provided for @demoBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This screen shows sample numbers only.'**
  String get demoBannerSubtitle;

  /// No description provided for @howToUseTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Use'**
  String get howToUseTitle;

  /// No description provided for @howToUseIntro.
  ///
  /// In en, this message translates to:
  /// **'Follow these 5 steps for a clear photo of your water-sensitive paper:'**
  String get howToUseIntro;

  /// No description provided for @howToUseStep1.
  ///
  /// In en, this message translates to:
  /// **'Place the yellow paper flat where spray will land.'**
  String get howToUseStep1;

  /// No description provided for @howToUseStep2.
  ///
  /// In en, this message translates to:
  /// **'Spray the area as usual.'**
  String get howToUseStep2;

  /// No description provided for @howToUseStep3.
  ///
  /// In en, this message translates to:
  /// **'Let the paper dry completely before touching it.'**
  String get howToUseStep3;

  /// No description provided for @howToUseStep4.
  ///
  /// In en, this message translates to:
  /// **'Photograph the paper flat in even light, without shadows or glare.'**
  String get howToUseStep4;

  /// No description provided for @howToUseStep5.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone steady directly above the paper so all four corners show.'**
  String get howToUseStep5;

  /// No description provided for @howToUseTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Helpful tip'**
  String get howToUseTipTitle;

  /// No description provided for @howToUseTipBody.
  ///
  /// In en, this message translates to:
  /// **'Place the card on a plain dark surface (like soil or cloth) so the edges are easy to see.'**
  String get howToUseTipBody;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check Photo'**
  String get previewTitle;

  /// No description provided for @previewHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch with two fingers to zoom. Make sure the whole card is sharp and flat.'**
  String get previewHint;

  /// No description provided for @analyzingTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking photo...'**
  String get analyzingTitle;

  /// No description provided for @analyzingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment.'**
  String get analyzingSubtitle;

  /// No description provided for @unreadableImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not open this photo'**
  String get unreadableImageTitle;

  /// No description provided for @unreadableImageMessage.
  ///
  /// In en, this message translates to:
  /// **'The image file could not be read. Please take or choose another photo.'**
  String get unreadableImageMessage;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray Result'**
  String get resultTitle;

  /// No description provided for @coverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Paper covered (test estimate)'**
  String get coverageLabel;

  /// No description provided for @estimateDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Test estimate only. Accuracy on real water-sensitive paper is not yet validated. Purple or very small droplets may be missed.'**
  String get estimateDisclaimer;

  /// No description provided for @highlightedImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected Stains Preview'**
  String get highlightedImageTitle;

  /// No description provided for @highlightedImagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Highlighted stain overlay will appear here once analysis completes.'**
  String get highlightedImagePlaceholder;

  /// No description provided for @warningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes & Warnings'**
  String get warningsTitle;

  /// No description provided for @noWarnings.
  ///
  /// In en, this message translates to:
  /// **'No warnings.'**
  String get noWarnings;

  /// No description provided for @pixelsSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Stained pixels'**
  String get pixelsSummaryLabel;

  /// No description provided for @demoPixelsSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Demo pixel count'**
  String get demoPixelsSummaryLabel;

  /// No description provided for @pixelsRatio.
  ///
  /// In en, this message translates to:
  /// **'{stained} / {total}'**
  String pixelsRatio(String stained, String total);

  /// No description provided for @detectionMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Detection method'**
  String get detectionMethodLabel;

  /// No description provided for @overlayZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch with two fingers to zoom the stain overlay.'**
  String get overlayZoomHint;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved tests yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Past spray coverage checks will appear here automatically after you analyze a photo.'**
  String get historyEmptyMessage;

  /// No description provided for @historyDeleteOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this test?'**
  String get historyDeleteOneTitle;

  /// No description provided for @historyDeleteOneBody.
  ///
  /// In en, this message translates to:
  /// **'This will remove the saved result and its copied photos from your phone.'**
  String get historyDeleteOneBody;

  /// No description provided for @historyDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all history?'**
  String get historyDeleteAllTitle;

  /// No description provided for @historyDeleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently remove all saved tests and photos from your phone.'**
  String get historyDeleteAllBody;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get deleteAll;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @historyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load saved history.'**
  String get historyLoadError;

  /// No description provided for @historyCorruptNote.
  ///
  /// In en, this message translates to:
  /// **'The saved history file was damaged. A backup copy was kept safely in app storage.'**
  String get historyCorruptNote;

  /// No description provided for @historySaveFailedWarning.
  ///
  /// In en, this message translates to:
  /// **'Could not save this test to History (phone storage may be full or unavailable).'**
  String get historySaveFailedWarning;

  /// No description provided for @savedImageMissing.
  ///
  /// In en, this message translates to:
  /// **'Saved image file is missing.'**
  String get savedImageMissing;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersionLabel;

  /// No description provided for @labelTitle.
  ///
  /// In en, this message translates to:
  /// **'Test label'**
  String get labelTitle;

  /// No description provided for @addLabel.
  ///
  /// In en, this message translates to:
  /// **'Add label'**
  String get addLabel;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit label'**
  String get editLabel;

  /// No description provided for @labelHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Top leaf, Bottom leaf'**
  String get labelHint;

  /// No description provided for @saveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save label'**
  String get saveLabel;

  /// No description provided for @clearLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLabel;

  /// No description provided for @quickLabelTopLeaf.
  ///
  /// In en, this message translates to:
  /// **'Top leaf'**
  String get quickLabelTopLeaf;

  /// No description provided for @quickLabelMiddleLeaf.
  ///
  /// In en, this message translates to:
  /// **'Middle leaf'**
  String get quickLabelMiddleLeaf;

  /// No description provided for @quickLabelBottomLeaf.
  ///
  /// In en, this message translates to:
  /// **'Bottom leaf'**
  String get quickLabelBottomLeaf;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// No description provided for @errorPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Access to the camera or photos was denied. Please allow it in your phone Settings and try again.'**
  String get errorPermissionDenied;

  /// No description provided for @errorCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open the camera app. Check that a camera app is available and try again.'**
  String get errorCameraUnavailable;

  /// No description provided for @errorUnreadableFile.
  ///
  /// In en, this message translates to:
  /// **'The selected photo could not be read or is empty. Please choose another photo.'**
  String get errorUnreadableFile;

  /// No description provided for @errorAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not finish checking this photo. Please try again.'**
  String get errorAnalysisFailed;

  /// No description provided for @errorGenericPicker.
  ///
  /// In en, this message translates to:
  /// **'Could not get a photo right now. Please try again.'**
  String get errorGenericPicker;

  /// No description provided for @errorTooDark.
  ///
  /// In en, this message translates to:
  /// **'Image is too dark (brightness {value} is below {threshold}). Retake the photo in brighter, even light.'**
  String errorTooDark(String value, String threshold);

  /// No description provided for @errorTooBlurry.
  ///
  /// In en, this message translates to:
  /// **'Image is too blurry (sharpness {value} is below {threshold}). Hold the phone steady and tap to focus on the paper.'**
  String errorTooBlurry(String value, String threshold);

  /// No description provided for @errorPaperTooDark.
  ///
  /// In en, this message translates to:
  /// **'The paper is too dark (brightness {value} is below {threshold}). Move to brighter, even light.'**
  String errorPaperTooDark(String value, String threshold);

  /// No description provided for @errorPaperTooBlurry.
  ///
  /// In en, this message translates to:
  /// **'The paper is too blurry (sharpness {value} is below {threshold}), even if the background looks sharp. Tap on the paper to focus and retake.'**
  String errorPaperTooBlurry(String value, String threshold);

  /// No description provided for @errorPaperNotFound.
  ///
  /// In en, this message translates to:
  /// **'Paper not found. Place the full yellow card flat on a contrasting surface with all four corners visible.'**
  String get errorPaperNotFound;

  /// No description provided for @errorPaperTooSmall.
  ///
  /// In en, this message translates to:
  /// **'The paper is too small in the photo (area {area} px, needs at least {minArea} px). Move the phone closer.'**
  String errorPaperTooSmall(String area, String minArea);

  /// No description provided for @warningNoReferenceCard.
  ///
  /// In en, this message translates to:
  /// **'No neutral reference card provided; strong warm or cool light can shift the estimate.'**
  String get warningNoReferenceCard;

  /// No description provided for @warningFullFrameMode.
  ///
  /// In en, this message translates to:
  /// **'Full-frame mode: paper detection was skipped; the whole image is assumed to be paper.'**
  String get warningFullFrameMode;

  /// No description provided for @warningPaperLongSideLow.
  ///
  /// In en, this message translates to:
  /// **'Detected paper long side is {longSide} px (under {recommended} px recommended); very small droplets may be missed. Move closer or use higher resolution.'**
  String warningPaperLongSideLow(String longSide, String recommended);

  /// No description provided for @warningHistoryCorruptWithBackup.
  ///
  /// In en, this message translates to:
  /// **'Saved history file could not be read. A backup copy was kept at {backupPath}.'**
  String warningHistoryCorruptWithBackup(String backupPath);

  /// No description provided for @lostDataRecoveredNote.
  ///
  /// In en, this message translates to:
  /// **'Your last photo was recovered after the app restarted.'**
  String get lostDataRecoveredNote;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @stopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopListening;

  /// No description provided for @repeatAudio.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatAudio;

  /// No description provided for @slowSpeech.
  ///
  /// In en, this message translates to:
  /// **'Slow voice'**
  String get slowSpeech;

  /// No description provided for @playLanguageSample.
  ///
  /// In en, this message translates to:
  /// **'Hear {languageName}'**
  String playLanguageSample(String languageName);

  /// No description provided for @voiceUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline voice not installed'**
  String get voiceUnavailableTitle;

  /// No description provided for @voiceUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'No offline voice is installed for {languageName}. Open phone Settings, go to Accessibility, then Text-to-speech output, and install the voice data. The app will not speak in another language.'**
  String voiceUnavailableMessage(String languageName);

  /// No description provided for @voiceErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not start voice playback on this phone. Please check your text-to-speech settings.'**
  String get voiceErrorMessage;

  /// No description provided for @talkBackActiveNote.
  ///
  /// In en, this message translates to:
  /// **'Screen reader is active. Tap Listen only if you want extra voice guidance.'**
  String get talkBackActiveNote;

  /// No description provided for @speechPercentWhole.
  ///
  /// In en, this message translates to:
  /// **'{whole} percent'**
  String speechPercentWhole(String whole);

  /// No description provided for @speechPercentDecimal.
  ///
  /// In en, this message translates to:
  /// **'{whole} point {decimal} percent'**
  String speechPercentDecimal(String whole, String decimal);

  /// No description provided for @speechHomeSummary.
  ///
  /// In en, this message translates to:
  /// **'Spray Coverage Checker. Tap Take Photo to photograph your yellow paper. Or tap Choose from Gallery. You can also open History, How to Use, or Language.'**
  String get speechHomeSummary;

  /// No description provided for @speechHowToUseSummary.
  ///
  /// In en, this message translates to:
  /// **'How to use. Step 1: Place the yellow paper flat where spray will land. Step 2: Spray as usual. Step 3: Let the paper dry completely. Step 4: Take a flat photo in even light, without shadows or glare. Step 5: Hold the phone steady above the paper so all four corners show.'**
  String get speechHowToUseSummary;

  /// No description provided for @speechPreviewSummary.
  ///
  /// In en, this message translates to:
  /// **'Check photo. Pinch with two fingers to zoom. Make sure the whole card is sharp and flat. Tap Analyze to check, or tap Retake to take another photo.'**
  String get speechPreviewSummary;

  /// No description provided for @speechResultIntro.
  ///
  /// In en, this message translates to:
  /// **'Result. About {percent} of the paper is covered. This is a test estimate only. Accuracy on real paper is not yet validated. Purple or very small droplets may be missed.'**
  String speechResultIntro(String percent);

  /// No description provided for @speechResultDemoNote.
  ///
  /// In en, this message translates to:
  /// **'This is demo data, not a real measurement.'**
  String get speechResultDemoNote;

  /// No description provided for @speechResultWarningsIntro.
  ///
  /// In en, this message translates to:
  /// **'Notes to check.'**
  String get speechResultWarningsIntro;

  /// No description provided for @speechResultNextAction.
  ///
  /// In en, this message translates to:
  /// **'Next, you can retake the photo in even light, or check another leaf position.'**
  String get speechResultNextAction;

  /// No description provided for @speechErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Photo could not be checked.'**
  String get speechErrorPrefix;

  /// No description provided for @speechErrorNextAction.
  ///
  /// In en, this message translates to:
  /// **'Please retake the photo flat in bright, even light, with all four corners visible.'**
  String get speechErrorNextAction;

  /// No description provided for @speechLanguageSample.
  ///
  /// In en, this message translates to:
  /// **'This is English.'**
  String get speechLanguageSample;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'ta', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
