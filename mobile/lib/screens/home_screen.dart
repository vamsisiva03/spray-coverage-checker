import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/analysis_exception.dart';
import '../models/history_entry.dart';
import '../services/coverage_analyzer.dart';
import '../services/history_repository.dart';
import '../services/image_selection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/error_state_view.dart';
import 'history_screen.dart';
import 'how_to_use_screen.dart';
import 'preview_screen.dart';

enum _PickSource { camera, gallery }

/// Main landing screen with large outdoor-friendly actions.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.imageSelector,
    required this.analyzer,
    required this.historyRepository,
    super.key,
  });

  final ImageSelectionService imageSelector;
  final CoverageAnalyzer analyzer;
  final HistoryRepository historyRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _errorMessage;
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.lostDataRecoveredNote)),
      );
      await _openPreview(recoveredPath, source: _PickSource.camera);
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = exc.message;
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
      _errorMessage = null;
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
        _errorMessage = exc.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _errorMessage = AppStrings.errorGenericPicker;
      });
    }
  }

  Future<void> _openPreview(String imagePath, {required _PickSource source}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PreviewScreen(
          imagePath: imagePath,
          analyzer: widget.analyzer,
          imageSelector: widget.imageSelector,
          historyRepository: widget.historyRepository,
          initialSourceIsCamera: source == _PickSource.camera,
        ),
      ),
    );
  }

  void _openHistory() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HistoryScreen(historyRepository: widget.historyRepository),
      ),
    );
  }

  void _openHowToUse() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const HowToUseScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.appTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppTheme.warningAmberLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.primaryBlue, width: 3),
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    color: AppTheme.primaryBlue,
                    size: 48,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                AppStrings.appTitle,
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.appTagline,
                style: textTheme.bodyLarge?.copyWith(color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: 20),
                ErrorStateView(
                  message: _errorMessage!,
                  onRetry: () {
                    final source = _lastSource ?? _PickSource.camera;
                    _selectImage(source);
                  },
                ),
              ],
              const SizedBox(height: 28),
              BigActionButton(
                label: AppStrings.takePhoto,
                icon: Icons.camera_alt,
                onPressed: _isBusy ? null : () => _selectImage(_PickSource.camera),
              ),
              const SizedBox(height: 14),
              BigActionButton(
                label: AppStrings.chooseFromGallery,
                icon: Icons.photo_library,
                isPrimary: false,
                onPressed: _isBusy ? null : () => _selectImage(_PickSource.gallery),
              ),
              const SizedBox(height: 22),
              const Divider(thickness: 1.2, color: AppTheme.borderColor),
              const SizedBox(height: 18),
              BigActionButton(
                label: AppStrings.history,
                icon: Icons.history,
                isPrimary: false,
                onPressed: _isBusy ? null : _openHistory,
              ),
              const SizedBox(height: 14),
              BigActionButton(
                label: AppStrings.howToUse,
                icon: Icons.help_outline,
                isPrimary: false,
                onPressed: _isBusy ? null : _openHowToUse,
              ),
              const SizedBox(height: 24),
              Text(
                '${AppStrings.appVersionLabel}: $kAppVersion',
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
