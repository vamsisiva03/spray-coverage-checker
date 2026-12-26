import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/localized_messages.dart';
import '../l10n/speech_formatter.dart';
import '../models/analysis_exception.dart';
import '../models/history_entry.dart';
import '../services/coverage_analyzer.dart';
import '../services/history_repository.dart';
import '../services/image_selection_service.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/error_state_view.dart';
import '../widgets/voice_control_bar.dart';
import 'history_screen.dart';
import 'how_to_use_screen.dart';
import 'language_picker_screen.dart';
import 'preview_screen.dart';

enum _PickSource { camera, gallery }

/// Main landing screen with large outdoor-friendly actions.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.imageSelector,
    required this.analyzer,
    required this.historyRepository,
    required this.speechService,
    required this.currentLocale,
    required this.onLocaleChanged,
    super.key,
  });

  final ImageSelectionService imageSelector;
  final CoverageAnalyzer analyzer;
  final HistoryRepository historyRepository;
  final SpeechService speechService;
  final Locale currentLocale;
  final Future<void> Function(Locale locale) onLocaleChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AnalysisException? _error;
  _PickSource? _lastSource;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _recoverLostPhotoIfAny();
  }

  Future<void> _recoverLostPhotoIfAny() async {
    try {
      final recoveredPath = await widget.imageSelector.retrieveLostImage();
      if (!mounted || recoveredPath == null) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.lostDataRecoveredNote)),
      );
      await _openPreview(recoveredPath, source: _PickSource.camera);
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = exc;
        _lastSource = _PickSource.camera;
      });
    }
  }

  Future<void> _selectImage(_PickSource source) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _error = null;
      _lastSource = source;
    });

    try {
      final String? path = source == _PickSource.camera
          ? await widget.imageSelector.pickFromCamera()
          : await widget.imageSelector.pickFromGallery();

      if (!mounted) {
        return;
      }
      setState(() => _isBusy = false);

      // Cancelled selection returns quietly with no error banner.
      if (path == null) {
        return;
      }
      await _openPreview(path, source: source);
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _error = exc;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _error = const AnalysisException(AppErrorKind.pickerFailed, '');
      });
    }
  }

  Future<void> _openPreview(String imagePath, {required _PickSource source}) async {
    await widget.speechService.stop();
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PreviewScreen(
          imagePath: imagePath,
          analyzer: widget.analyzer,
          imageSelector: widget.imageSelector,
          historyRepository: widget.historyRepository,
          speechService: widget.speechService,
          initialSourceIsCamera: source == _PickSource.camera,
        ),
      ),
    );
  }

  void _openHistory() {
    widget.speechService.stop();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HistoryScreen(
          historyRepository: widget.historyRepository,
          speechService: widget.speechService,
        ),
      ),
    );
  }

  void _openHowToUse() {
    widget.speechService.stop();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HowToUseScreen(speechService: widget.speechService),
      ),
    );
  }

  void _openLanguagePicker() {
    widget.speechService.stop();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LanguagePickerScreen(
          initialLocale: widget.currentLocale,
          isFirstLaunch: false,
          onLocaleSelected: widget.onLocaleChanged,
          speechService: widget.speechService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.appTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.warningAmberLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.primaryBlue, width: 3),
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    color: AppTheme.primaryBlue,
                    size: 46,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.appTitle,
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                l10n.appTagline,
                style: textTheme.bodyLarge?.copyWith(color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              VoiceControlBar(
                speechService: widget.speechService,
                textBuilder: (loc) => loc.speechHomeSummary,
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 20),
                ErrorStateView(
                  message: LocalizedMessages.errorText(l10n, _error!),
                  speechService: widget.speechService,
                  speechText: SpeechFormatter.buildErrorSpeech(l10n, _error!),
                  onRetry: () {
                    final source = _lastSource ?? _PickSource.camera;
                    _selectImage(source);
                  },
                ),
              ],
              const SizedBox(height: 24),
              BigActionButton(
                label: l10n.takePhoto,
                icon: Icons.camera_alt,
                onPressed: _isBusy ? null : () => _selectImage(_PickSource.camera),
              ),
              const SizedBox(height: 14),
              BigActionButton(
                label: l10n.chooseFromGallery,
                icon: Icons.photo_library,
                isPrimary: false,
                onPressed: _isBusy ? null : () => _selectImage(_PickSource.gallery),
              ),
              const SizedBox(height: 20),
              const Divider(thickness: 1.2, color: AppTheme.borderColor),
              const SizedBox(height: 16),
              BigActionButton(
                label: l10n.history,
                icon: Icons.history,
                isPrimary: false,
                onPressed: _isBusy ? null : _openHistory,
              ),
              const SizedBox(height: 14),
              BigActionButton(
                label: l10n.howToUse,
                icon: Icons.help_outline,
                isPrimary: false,
                onPressed: _isBusy ? null : _openHowToUse,
              ),
              const SizedBox(height: 14),
              BigActionButton(
                label: l10n.language,
                icon: Icons.language,
                isPrimary: false,
                onPressed: _isBusy ? null : _openLanguagePicker,
              ),
              const SizedBox(height: 22),
              Text(
                '${l10n.appVersionLabel}: $kAppVersion',
                style: textTheme.bodyMedium?.copyWith(color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
