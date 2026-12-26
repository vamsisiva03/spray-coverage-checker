import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'l10n/supported_locales.dart';
import 'screens/home_screen.dart';
import 'screens/language_picker_screen.dart';
import 'services/coverage_analyzer.dart';
import 'services/history_repository.dart';
import 'services/image_selection_service.dart';
import 'services/locale_service.dart';
import 'services/opencv_coverage_analyzer.dart';
import 'services/speech_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    SprayCoverageApp(
      imageSelector: DeviceImageSelectionService(),
      analyzer: const OpenCvCoverageAnalyzer(),
      historyRepository: FileHistoryRepository(),
      localeService: const SharedPreferencesLocaleService(),
      speechService: AndroidTtsService(),
    ),
  );
}

/// Root widget wiring theme, localization, persisted language choice, and
/// injected services.
class SprayCoverageApp extends StatefulWidget {
  const SprayCoverageApp({
    required this.imageSelector,
    required this.analyzer,
    required this.historyRepository,
    required this.localeService,
    required this.speechService,
    super.key,
  });

  final ImageSelectionService imageSelector;
  final CoverageAnalyzer analyzer;
  final HistoryRepository historyRepository;
  final LocaleService localeService;
  final SpeechService speechService;

  @override
  State<SprayCoverageApp> createState() => _SprayCoverageAppState();
}

class _SprayCoverageAppState extends State<SprayCoverageApp> {
  Locale? _locale;
  bool _loaded = false;
  bool _needsFirstLaunchPicker = false;

  @override
  void initState() {
    super.initState();
    widget.speechService.init();
    _initLocale();
  }

  Future<void> _initLocale() async {
    final saved = await widget.localeService.loadSavedLocale();
    if (!mounted) {
      return;
    }
    setState(() {
      _locale = saved ?? kSupportedAppLanguages.first.locale;
      _needsFirstLaunchPicker = saved == null;
      _loaded = true;
    });
  }

  Future<void> _setLocale(Locale locale) async {
    await widget.localeService.saveLocale(locale);
    if (!mounted) {
      return;
    }
    setState(() {
      _locale = locale;
      _needsFirstLaunchPicker = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: _locale ?? kSupportedAppLanguages.first.locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: !_loaded
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _needsFirstLaunchPicker
              ? LanguagePickerScreen(
                  isFirstLaunch: true,
                  initialLocale: _locale,
                  onLocaleSelected: _setLocale,
                  speechService: widget.speechService,
                )
              : HomeScreen(
                  imageSelector: widget.imageSelector,
                  analyzer: widget.analyzer,
                  historyRepository: widget.historyRepository,
                  speechService: widget.speechService,
                  currentLocale: _locale ?? kSupportedAppLanguages.first.locale,
                  onLocaleChanged: _setLocale,
                ),
    );
  }
}
