// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get appTitle => 'స్ప్రే కవరేజ్ చెకర్';

  @override
  String get appTagline =>
      'మీ పసుపు స్ప్రే కాగితంపై నీలి చుక్కలు ఎంత మేరకు పడ్డాయో చూడండి.';

  @override
  String get takePhoto => 'ఫోటో తీయండి';

  @override
  String get chooseFromGallery => 'గ్యాలరీ నుండి ఎంచుకోండి';

  @override
  String get history => 'చరిత్ర';

  @override
  String get howToUse => 'ఎలా వాడాలి';

  @override
  String get language => 'భాష';

  @override
  String get chooseLanguageTitle => 'భాషను ఎంచుకోండి';

  @override
  String get chooseLanguageSubtitle =>
      'దీనిని తర్వాత హోమ్ స్క్రీన్‌లో మార్చవచ్చు.';

  @override
  String get continueLabel => 'కొనసాగండి';

  @override
  String get analyze => 'పరిశీలించండి';

  @override
  String get retake => 'మళ్లీ తీయండి';

  @override
  String get retry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get newTest => 'కొత్త పరీక్ష';

  @override
  String get back => 'వెనక్కి';

  @override
  String get demoBannerTitle => 'నమూనా డేటా - ఇది నిజమైన కొలత కాదు';

  @override
  String get demoBannerSubtitle =>
      'ఈ స్క్రీన్ నమూనా సంఖ్యలను మాత్రమే చూపుతుంది.';

  @override
  String get howToUseTitle => 'ఎలా వాడాలి';

  @override
  String get howToUseIntro => 'స్పష్టమైన ఫోటో కోసం ఈ 5 దశలను పాటించండి:';

  @override
  String get howToUseStep1 => 'స్ప్రే పడే చోట పసుపు కాగితాన్ని సమంగా ఉంచండి.';

  @override
  String get howToUseStep2 => 'ఎప్పటిలాగే ఆ ప్రాంతంలో స్ప్రే చేయండి.';

  @override
  String get howToUseStep3 => 'కాగితాన్ని తాకే ముందు పూర్తిగా ఆరనివ్వండి.';

  @override
  String get howToUseStep4 =>
      'నీడలు మరియు మెరుపు లేకుండా, సమమైన వెలుతురులో కాగితాన్ని ఫోటో తీయండి.';

  @override
  String get howToUseStep5 =>
      'నాలుగు మూలలూ కనిపించేలా కాగితం పైన ఫోన్‌ను కదలకుండా పట్టుకోండి.';

  @override
  String get howToUseTipTitle => 'ఉపయోగకరమైన సూచన';

  @override
  String get howToUseTipBody =>
      'కాగితం అంచులు స్పష్టంగా కనిపించేందుకు, ముదురు రంగు సమతలంపై (మట్టి లేదా గుడ్డ) ఉంచండి.';

  @override
  String get previewTitle => 'ఫోటోను చూడండి';

  @override
  String get previewHint =>
      'రెండు వేళ్లతో జూమ్ చేసి చూడండి. పూర్తి కాగితం స్పష్టంగా మరియు సమంగా ఉందో చూసుకోండి.';

  @override
  String get analyzingTitle => 'ఫోటో పరిశీలించబడుతోంది...';

  @override
  String get analyzingSubtitle => 'కొద్దిసేపు ఆగండి.';

  @override
  String get unreadableImageTitle => 'ఈ ఫోటోను తెరవలేకపోయాము';

  @override
  String get unreadableImageMessage =>
      'ఫోటో ఫైల్ చదవలేకపోయాము. దయచేసి వేరే ఫోటో తీయండి లేదా ఎంచుకోండి.';

  @override
  String get resultTitle => 'స్ప్రే ఫలితం';

  @override
  String get coverageLabel => 'కాగితం కవర్ అయిన శాతం (పరీక్ష అంచనా)';

  @override
  String get estimateDisclaimer =>
      'ఇది పరీక్ష అంచనా మాత్రమే. నిజమైన కాగితంపై ఖచ్చితత్వం ఇంకా ధృవీకరించబడలేదు. ఊదా లేదా చాలా చిన్న చుక్కలు తప్పిపోవచ్చు.';

  @override
  String get highlightedImageTitle => 'గుర్తించిన చుక్కల చిత్రం';

  @override
  String get highlightedImagePlaceholder =>
      'పరిశీలన పూర్తయ్యాక గుర్తించిన చుక్కల చిత్రం ఇక్కడ కనిపిస్తుంది.';

  @override
  String get warningsTitle => 'గమనికలు మరియు హెచ్చరికలు';

  @override
  String get noWarnings => 'హెచ్చరికలు లేవు.';

  @override
  String get pixelsSummaryLabel => 'చుక్కలు పడిన పిక్సెల్స్';

  @override
  String get demoPixelsSummaryLabel => 'నమూనా పిక్సెల్ సంఖ్య';

  @override
  String pixelsRatio(String stained, String total) {
    return '$stained / $total';
  }

  @override
  String get detectionMethodLabel => 'గుర్తింపు విధానం';

  @override
  String get overlayZoomHint =>
      'రెండు వేళ్లతో జూమ్ చేసి గుర్తించిన చుక్కలను చూడండి.';

  @override
  String get historyTitle => 'చరిత్ర';

  @override
  String get historyEmptyTitle => 'సేవ్ చేసిన పరీక్షలు లేవు';

  @override
  String get historyEmptyMessage =>
      'ఫోటోను పరిశీలించిన తర్వాత పాత పరీక్షలు ఆటోమేటిక్‌గా ఇక్కడ కనిపిస్తాయి.';

  @override
  String get historyDeleteOneTitle => 'ఈ పరీక్షను తొలగించాలా?';

  @override
  String get historyDeleteOneBody =>
      'సేవ్ చేసిన ఫలితం మరియు దాని ఫోటోలు మీ ఫోన్ నుండి తొలగించబడతాయి.';

  @override
  String get historyDeleteAllTitle => 'మొత్తం చరిత్రను తొలగించాలా?';

  @override
  String get historyDeleteAllBody =>
      'సేవ్ చేసిన అన్ని పరీక్షలు మరియు ఫోటోలు శాశ్వతంగా తొలగించబడతాయి.';

  @override
  String get delete => 'తొలగించు';

  @override
  String get deleteAll => 'అన్నీ తొలగించు';

  @override
  String get cancel => 'రద్దు';

  @override
  String get historyLoadError => 'సేవ్ చేసిన చరిత్రను లోడ్ చేయలేకపోయాము.';

  @override
  String get historyCorruptNote =>
      'సేవ్ చేసిన చరిత్ర ఫైల్ పాడైంది. దాని బ్యాకప్ కాపీ సురక్షితంగా ఉంచబడింది.';

  @override
  String get historySaveFailedWarning =>
      'ఈ పరీక్షను చరిత్రలో సేవ్ చేయలేకపోయాము (ఫోన్ స్టోరేజ్ నిండిపోయి ఉండవచ్చు).';

  @override
  String get savedImageMissing => 'సేవ్ చేసిన ఫోటో ఫైల్ లేదు.';

  @override
  String get appVersionLabel => 'యాప్ వెర్షన్';

  @override
  String get labelTitle => 'పరీక్ష పేరు';

  @override
  String get addLabel => 'పేరు జోడించు';

  @override
  String get editLabel => 'పేరు మార్చు';

  @override
  String get labelHint => 'ఉదాహరణ: పై ఆకు, కింది ఆకు';

  @override
  String get saveLabel => 'పేరు సేవ్ చేయి';

  @override
  String get clearLabel => 'తుడుచు';

  @override
  String get quickLabelTopLeaf => 'పై ఆకు';

  @override
  String get quickLabelMiddleLeaf => 'మధ్య ఆకు';

  @override
  String get quickLabelBottomLeaf => 'కింది ఆకు';

  @override
  String get errorTitle => 'ఏదో తప్పు జరిగింది';

  @override
  String get errorPermissionDenied =>
      'కెమెరా లేదా ఫోటోల అనుమతి నిరాకరించబడింది. ఫోన్ సెట్టింగ్స్‌లో అనుమతి ఇచ్చి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorCameraUnavailable =>
      'కెమెరా యాప్‌ను తెరవలేకపోయాము. కెమెరా యాప్ అందుబాటులో ఉందో లేదో చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorUnreadableFile =>
      'ఎంచుకున్న ఫోటో చదవలేకపోయాము లేదా ఖాళీగా ఉంది. వేరే ఫోటో ఎంచుకోండి.';

  @override
  String get errorAnalysisFailed =>
      'ఈ ఫోటో పరిశీలన పూర్తి కాలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorGenericPicker =>
      'ఇప్పుడు ఫోటో తీసుకోలేకపోయాము. మళ్లీ ప్రయత్నించండి.';

  @override
  String errorTooDark(String value, String threshold) {
    return 'ఫోటో చాలా చీకటిగా ఉంది (వెలుతురు $value, కనీసం $threshold). మంచి, సమమైన వెలుతురులో మళ్లీ తీయండి.';
  }

  @override
  String errorTooBlurry(String value, String threshold) {
    return 'ఫోటో చాలా మసకగా ఉంది (స్పష్టత $value, కనీసం $threshold). ఫోన్‌ను కదలకుండా పట్టుకుని కాగితంపై ఫోకస్ చేయండి.';
  }

  @override
  String errorPaperTooDark(String value, String threshold) {
    return 'కాగితం చాలా చీకటిగా ఉంది (వెలుతురు $value, కనీసం $threshold). మంచి వెలుతురులో మళ్లీ తీయండి.';
  }

  @override
  String errorPaperTooBlurry(String value, String threshold) {
    return 'కాగితం చాలా మసకగా ఉంది (స్పష్టత $value, కనీసం $threshold). వెనుక భాగం స్పష్టంగా ఉన్నా కాగితంపై ట్యాప్ చేసి ఫోకస్ చేసి మళ్లీ తీయండి.';
  }

  @override
  String get errorPaperNotFound =>
      'కాగితం కనిపించలేదు. నాలుగు మూలలూ కనిపించేలా పసుపు కాగితాన్ని వేరే రంగు సమతలంపై ఉంచండి.';

  @override
  String errorPaperTooSmall(String area, String minArea) {
    return 'ఫోటోలో కాగితం చాలా చిన్నగా ఉంది (వైశాల్యం $area px, కనీసం $minArea px కావాలి). ఫోన్‌ను దగ్గరకు తీసుకురండి.';
  }

  @override
  String get warningNoReferenceCard =>
      'తటస్థ రంగు కార్డు లేదు; ఎక్కువ పసుపు లేదా నీలి వెలుతురు అంచనాను మార్చవచ్చు.';

  @override
  String get warningFullFrameMode =>
      'పూర్తి-ఫ్రేమ్ మోడ్: కాగితం గుర్తింపు దాటవేయబడింది; మొత్తం ఫోటో కాగితంగా భావించబడుతోంది.';

  @override
  String warningPaperLongSideLow(String longSide, String recommended) {
    return 'గుర్తించిన కాగితం పొడవు వైపు $longSide px (సిఫార్సు $recommended px); చాలా చిన్న చుక్కలు తప్పిపోవచ్చు. దగ్గరగా లేదా ఎక్కువ రిజల్యూషన్‌తో తీయండి.';
  }

  @override
  String warningHistoryCorruptWithBackup(String backupPath) {
    return 'చరిత్ర ఫైల్ చదవలేకపోయాము. బ్యాకప్ కాపీ $backupPath వద్ద ఉంచబడింది.';
  }

  @override
  String get lostDataRecoveredNote =>
      'యాప్ మళ్లీ మొదలైన తర్వాత మీ చివరి ఫోటో తిరిగి పొందబడింది.';

  @override
  String get listen => 'వినండి';

  @override
  String get stopListening => 'ఆపండి';

  @override
  String get repeatAudio => 'మళ్లీ వినండి';

  @override
  String get slowSpeech => 'నెమ్మది గొంతు';

  @override
  String playLanguageSample(String languageName) {
    return '$languageName గొంతు వినండి';
  }

  @override
  String get voiceUnavailableTitle => 'ఆఫ్‌లైన్ గొంతు ఇన్‌స్టాల్ కాలేదు';

  @override
  String voiceUnavailableMessage(String languageName) {
    return '$languageName కోసం ఆఫ్‌లైన్ గొంతు ఈ ఫోన్‌లో లేదు. ఫోన్ సెట్టింగ్స్‌లో యాక్సెసిబిలిటీ, టెక్స్ట్-టు-స్పీచ్ అవుట్‌పుట్‌కు వెళ్లి గొంతును ఇన్‌స్టాల్ చేయండి. యాప్ వేరే భాషలో మాట్లాడదు.';
  }

  @override
  String get voiceErrorMessage =>
      'ఈ ఫోన్‌లో గొంతును ప్రారంభించలేకపోయాము. దయచేసి టెక్స్ట్-టు-స్పీచ్ సెట్టింగ్స్ చూడండి.';

  @override
  String get talkBackActiveNote =>
      'స్క్రీన్ రీడర్ ఆన్‌లో ఉంది. అదనపు గొంతు సహాయం కావాలంటేనే వినండి నొక్కండి.';

  @override
  String speechPercentWhole(String whole) {
    return '$whole శాతం';
  }

  @override
  String speechPercentDecimal(String whole, String decimal) {
    return '$whole పాయింట్ $decimal శాతం';
  }

  @override
  String get speechHomeSummary =>
      'స్ప్రే కవరేజ్ చెకర్. పసుపు కాగితం ఫోటో తీయడానికి ఫోటో తీయండి నొక్కండి. లేదా గ్యాలరీ నుండి ఎంచుకోండి నొక్కండి. చరిత్ర, ఎలా వాడాలి, లేదా భాష కూడా తెరవవచ్చు.';

  @override
  String get speechHowToUseSummary =>
      'ఎలా వాడాలి. దశ 1: స్ప్రే పడే చోట పసుపు కాగితాన్ని సమంగా ఉంచండి. దశ 2: ఎప్పటిలాగే స్ప్రే చేయండి. దశ 3: కాగితం పూర్తిగా ఆరనివ్వండి. దశ 4: నీడలు మరియు మెరుపు లేకుండా సమమైన వెలుతురులో ఫోటో తీయండి. దశ 5: నాలుగు మూలలూ కనిపించేలా ఫోన్‌ను కదలకుండా పట్టుకోండి.';

  @override
  String get speechPreviewSummary =>
      'ఫోటోను చూడండి. రెండు వేళ్లతో జూమ్ చేయండి. పూర్తి కాగితం స్పష్టంగా మరియు సమంగా ఉందో చూసుకోండి. పరిశీలించండి నొక్కండి, లేదా మళ్లీ తీయండి నొక్కండి.';

  @override
  String speechResultIntro(String percent) {
    return 'ఫలితం. సుమారు $percent కాగితం కవర్ అయింది. ఇది పరీక్ష అంచనా మాత్రమే. నిజమైన కాగితంపై ఖచ్చితత్వం ఇంకా ధృవీకరించబడలేదు. ఊదా లేదా చాలా చిన్న చుక్కలు తప్పిపోవచ్చు.';
  }

  @override
  String get speechResultDemoNote =>
      'ఇది నమూనా డేటా మాత్రమే, నిజమైన కొలత కాదు.';

  @override
  String get speechResultWarningsIntro => 'గమనించాల్సిన అంశాలు.';

  @override
  String get speechResultNextAction =>
      'తర్వాత, సమమైన వెలుతురులో మళ్లీ ఫోటో తీయవచ్చు, లేదా వేరే ఆకు స్థానాన్ని చూడవచ్చు.';

  @override
  String get speechErrorPrefix => 'ఫోటోను పరిశీలించలేకపోయాము.';

  @override
  String get speechErrorNextAction =>
      'నాలుగు మూలలూ కనిపించేలా మంచి, సమమైన వెలుతురులో మళ్లీ ఫోటో తీయండి.';

  @override
  String get speechLanguageSample => 'ఇది తెలుగు.';
}
