// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'स्प्रे कवरेज चेकर';

  @override
  String get appTagline =>
      'देखें कि आपके पीले स्प्रे पेपर पर नीली बूंदें कितनी फैली हैं।';

  @override
  String get takePhoto => 'फोटो लें';

  @override
  String get chooseFromGallery => 'गैलरी से चुनें';

  @override
  String get history => 'इतिहास';

  @override
  String get howToUse => 'उपयोग कैसे करें';

  @override
  String get language => 'भाषा';

  @override
  String get chooseLanguageTitle => 'भाषा चुनें';

  @override
  String get chooseLanguageSubtitle =>
      'आप इसे बाद में होम स्क्रीन से बदल सकते हैं।';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get analyze => 'जांचें';

  @override
  String get retake => 'दोबारा लें';

  @override
  String get retry => 'फिर से कोशिश करें';

  @override
  String get newTest => 'नई जांच';

  @override
  String get back => 'पीछे';

  @override
  String get demoBannerTitle => 'डेमो डेटा - यह असली माप नहीं है';

  @override
  String get demoBannerSubtitle => 'यह स्क्रीन केवल नमूना संख्या दिखाती है।';

  @override
  String get howToUseTitle => 'उपयोग कैसे करें';

  @override
  String get howToUseIntro => 'साफ फोटो लेने के लिए ये 5 कदम अपनाएं:';

  @override
  String get howToUseStep1 => 'जहां स्प्रे गिरेगा, वहां पीला पेपर सीधा रखें।';

  @override
  String get howToUseStep2 => 'सामान्य तरीके से उस जगह स्प्रे करें।';

  @override
  String get howToUseStep3 => 'छूने से पहले पेपर को पूरी तरह सूखने दें।';

  @override
  String get howToUseStep4 =>
      'छाया और चमक के बिना, बराबर रोशनी में पेपर की सीधी फोटो लें।';

  @override
  String get howToUseStep5 =>
      'फोन को पेपर के ठीक ऊपर स्थिर रखें ताकि चारों कोने दिखें।';

  @override
  String get howToUseTipTitle => 'उपयोगी सुझाव';

  @override
  String get howToUseTipBody =>
      'किनारे साफ दिखने के लिए पेपर को किसी गहरे, सपाट रंग (मिट्टी या कपड़ा) पर रखें।';

  @override
  String get previewTitle => 'फोटो देखें';

  @override
  String get previewHint =>
      'दो उंगलियों से ज़ूम करें। देखें कि पूरा पेपर साफ और सीधा है।';

  @override
  String get analyzingTitle => 'फोटो जांची जा रही है...';

  @override
  String get analyzingSubtitle => 'कृपया थोड़ी देर प्रतीक्षा करें।';

  @override
  String get unreadableImageTitle => 'यह फोटो नहीं खुल सकी';

  @override
  String get unreadableImageMessage =>
      'फोटो फाइल पढ़ी नहीं जा सकी। कृपया दूसरी फोटो लें या चुनें।';

  @override
  String get resultTitle => 'स्प्रे परिणाम';

  @override
  String get coverageLabel => 'पेपर ढका हुआ (परीक्षण अनुमान)';

  @override
  String get estimateDisclaimer =>
      'यह केवल परीक्षण अनुमान है। असली पेपर पर सटीकता अभी जांची नहीं गई है। बैंगनी या बहुत छोटी बूंदें छूट सकती हैं।';

  @override
  String get highlightedImageTitle => 'पहचानी गई बूंदों की झलक';

  @override
  String get highlightedImagePlaceholder =>
      'जांच पूरी होने पर पहचानी गई बूंदों की फोटो यहां दिखेगी।';

  @override
  String get warningsTitle => 'सूचना और चेतावनियां';

  @override
  String get noWarnings => 'कोई चेतावनी नहीं।';

  @override
  String get pixelsSummaryLabel => 'दाग वाले पिक्सेल';

  @override
  String get demoPixelsSummaryLabel => 'डेमो पिक्सेल गिनती';

  @override
  String pixelsRatio(String stained, String total) {
    return '$stained / $total';
  }

  @override
  String get detectionMethodLabel => 'पहचान का तरीका';

  @override
  String get overlayZoomHint =>
      'बूंदों की झलक देखने के लिए दो उंगलियों से ज़ूम करें।';

  @override
  String get historyTitle => 'इतिहास';

  @override
  String get historyEmptyTitle => 'अभी कोई सहेजी गई जांच नहीं है';

  @override
  String get historyEmptyMessage =>
      'फोटो जांचने के बाद पुरानी जांचें अपने आप यहां दिखेंगी।';

  @override
  String get historyDeleteOneTitle => 'यह जांच हटाएं?';

  @override
  String get historyDeleteOneBody =>
      'सहेजा गया परिणाम और उसकी फोटो आपके फोन से हट जाएंगी।';

  @override
  String get historyDeleteAllTitle => 'पूरा इतिहास हटाएं?';

  @override
  String get historyDeleteAllBody =>
      'सभी सहेजी गई जांचें और फोटो हमेशा के लिए हट जाएंगी।';

  @override
  String get delete => 'हटाएं';

  @override
  String get deleteAll => 'सब हटाएं';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get historyLoadError => 'सहेजा गया इतिहास लोड नहीं हो सका।';

  @override
  String get historyCorruptNote =>
      'सहेजे गए इतिहास की फाइल खराब हो गई थी। उसकी बैकअप कॉपी सुरक्षित रखी गई है।';

  @override
  String get historySaveFailedWarning =>
      'यह जांच इतिहास में सहेजी नहीं जा सकी (फोन मेमोरी भरी हो सकती है)।';

  @override
  String get savedImageMissing => 'सहेजी गई फोटो फाइल नहीं मिली।';

  @override
  String get appVersionLabel => 'ऐप संस्करण';

  @override
  String get labelTitle => 'जांच का नाम';

  @override
  String get addLabel => 'नाम जोड़ें';

  @override
  String get editLabel => 'नाम बदलें';

  @override
  String get labelHint => 'उदाहरण: ऊपरी पत्ती, निचली पत्ती';

  @override
  String get saveLabel => 'नाम सहेजें';

  @override
  String get clearLabel => 'साफ करें';

  @override
  String get quickLabelTopLeaf => 'ऊपरी पत्ती';

  @override
  String get quickLabelMiddleLeaf => 'मध्य पत्ती';

  @override
  String get quickLabelBottomLeaf => 'निचली पत्ती';

  @override
  String get errorTitle => 'कुछ गलत हो गया';

  @override
  String get errorPermissionDenied =>
      'कैमरा या फोटो की अनुमति नहीं मिली। फोन सेटिंग में अनुमति देकर दोबारा कोशिश करें।';

  @override
  String get errorCameraUnavailable =>
      'कैमरा ऐप नहीं खुल सका। जांचें कि कैमरा ऐप उपलब्ध है और फिर कोशिश करें।';

  @override
  String get errorUnreadableFile =>
      'चुनी गई फोटो पढ़ी नहीं जा सकी या खाली है। दूसरी फोटो चुनें।';

  @override
  String get errorAnalysisFailed =>
      'इस फोटो की जांच पूरी नहीं हो सकी। कृपया दोबारा कोशिश करें।';

  @override
  String get errorGenericPicker =>
      'अभी फोटो नहीं मिल सकी। कृपया दोबारा कोशिश करें।';

  @override
  String errorTooDark(String value, String threshold) {
    return 'फोटो बहुत अंधेरी है (रोशनी $value, न्यूनतम $threshold)। साफ, बराबर रोशनी में दोबारा लें।';
  }

  @override
  String errorTooBlurry(String value, String threshold) {
    return 'फोटो बहुत धुंधली है (स्पष्टता $value, न्यूनतम $threshold)। फोन स्थिर रखें और पेपर पर टैप करके फोकस करें।';
  }

  @override
  String errorPaperTooDark(String value, String threshold) {
    return 'पेपर बहुत अंधेरा है (रोशनी $value, न्यूनतम $threshold)। अच्छी रोशनी में दोबारा लें।';
  }

  @override
  String errorPaperTooBlurry(String value, String threshold) {
    return 'पेपर बहुत धुंधला है (स्पष्टता $value, न्यूनतम $threshold)। पीछे साफ दिखे तब भी पेपर पर फोकस करके दोबारा लें।';
  }

  @override
  String get errorPaperNotFound =>
      'पेपर नहीं मिला। चारों कोने दिखें ऐसे पीले पेपर को अलग रंग की सतह पर सीधा रखें।';

  @override
  String errorPaperTooSmall(String area, String minArea) {
    return 'फोटो में पेपर बहुत छोटा है (क्षेत्रफल $area px, कम से कम $minArea px चाहिए)। फोन पास लाएं।';
  }

  @override
  String get warningNoReferenceCard =>
      'तटस्थ रंग कार्ड नहीं दिया गया; तेज पीली या नीली रोशनी अनुमान बदल सकती है।';

  @override
  String get warningFullFrameMode =>
      'फुल-फ्रेम मोड: पेपर पहचान छोड़ी गई; पूरी फोटो को पेपर माना गया है।';

  @override
  String warningPaperLongSideLow(String longSide, String recommended) {
    return 'पेपर की लंबी भुजा $longSide px है ($recommended px की सलाह है); बहुत छोटी बूंदें छूट सकती हैं। पास से या अधिक रिज़ॉल्यूशन में फोटो लें।';
  }

  @override
  String warningHistoryCorruptWithBackup(String backupPath) {
    return 'इतिहास फाइल पढ़ी नहीं जा सकी। बैकअप कॉपी $backupPath पर रखी गई है।';
  }

  @override
  String get lostDataRecoveredNote =>
      'ऐप दोबारा शुरू होने पर आपकी पिछली फोटो वापस मिल गई।';

  @override
  String get listen => 'सुनें';

  @override
  String get stopListening => 'रोकें';

  @override
  String get repeatAudio => 'दोबारा सुनें';

  @override
  String get slowSpeech => 'धीमी आवाज़';

  @override
  String playLanguageSample(String languageName) {
    return '$languageName आवाज़ सुनें';
  }

  @override
  String get voiceUnavailableTitle => 'ऑफ़लाइन आवाज़ उपलब्ध नहीं है';

  @override
  String voiceUnavailableMessage(String languageName) {
    return '$languageName की ऑफ़लाइन आवाज़ इस फोन में नहीं है। फोन सेटिंग में एक्सेसिबिलिटी और फिर टेक्स्ट-टू-स्पीच आउटपुट में जाकर आवाज़ डाउनलोड करें। ऐप किसी दूसरी भाषा में नहीं बोलेगा।';
  }

  @override
  String get voiceErrorMessage =>
      'इस फोन पर आवाज़ शुरू नहीं हो सकी। कृपया टेक्स्ट-टू-स्पीच सेटिंग जांचें।';

  @override
  String get talkBackActiveNote =>
      'स्क्रीन रीडर चालू है। अतिरिक्त आवाज़ के लिए ही सुनें दबाएं।';

  @override
  String speechPercentWhole(String whole) {
    return '$whole प्रतिशत';
  }

  @override
  String speechPercentDecimal(String whole, String decimal) {
    return '$whole दशमलव $decimal प्रतिशत';
  }

  @override
  String get speechHomeSummary =>
      'स्प्रे कवरेज चेकर। पीले पेपर की फोटो लेने के लिए फोटो लें दबाएं। या गैलरी से चुनें दबाएं। आप इतिहास, उपयोग कैसे करें, या भाषा भी खोल सकते हैं।';

  @override
  String get speechHowToUseSummary =>
      'उपयोग कैसे करें। कदम 1: जहां स्प्रे गिरेगा वहां पीला पेपर सीधा रखें। कदम 2: सामान्य तरह से स्प्रे करें। कदम 3: पेपर को पूरी तरह सूखने दें। कदम 4: छाया और चमक के बिना बराबर रोशनी में फोटो लें। कदम 5: चारों कोने दिखें ऐसे फोन को स्थिर रखें।';

  @override
  String get speechPreviewSummary =>
      'फोटो देखें। दो उंगलियों से ज़ूम करें। देखें कि पूरा पेपर साफ और सीधा है। जांचें दबाएं, या दोबारा लें दबाएं।';

  @override
  String speechResultIntro(String percent) {
    return 'परिणाम। लगभग $percent पेपर ढका है। यह केवल परीक्षण अनुमान है। असली पेपर पर सटीकता अभी जांची नहीं गई है। बैंगनी या बहुत छोटी बूंदें छूट सकती हैं।';
  }

  @override
  String get speechResultDemoNote => 'यह डेमो डेटा है, असली माप नहीं।';

  @override
  String get speechResultWarningsIntro => 'ध्यान देने योग्य बातें।';

  @override
  String get speechResultNextAction =>
      'अब आप बराबर रोशनी में दोबारा फोटो ले सकते हैं, या किसी दूसरी पत्ती की जांच कर सकते हैं।';

  @override
  String get speechErrorPrefix => 'फोटो जांची नहीं जा सकी।';

  @override
  String get speechErrorNextAction =>
      'चारों कोने दिखें ऐसे साफ और बराबर रोशनी में दोबारा फोटो लें।';

  @override
  String get speechLanguageSample => 'यह हिन्दी है।';
}
