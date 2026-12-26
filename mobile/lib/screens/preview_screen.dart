import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/localized_messages.dart';
import '../l10n/speech_formatter.dart';
import '../models/analysis_exception.dart';
import '../models/analysis_result.dart';
import '../models/history_entry.dart';
import '../models/warning_record.dart';
import '../services/coverage_analyzer.dart';
import '../services/history_repository.dart';
import '../services/image_selection_service.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/error_state_view.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/voice_control_bar.dart';
import 'result_screen.dart';

/// Shows the selected photo with pinch-to-zoom plus Analyze and Retake actions.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    required this.imagePath,
    required this.analyzer,
    required this.imageSelector,
    required this.historyRepository,
    required this.speechService,
    this.initialSourceIsCamera = true,
    super.key,
  });

  final String imagePath;
  final CoverageAnalyzer analyzer;
  final ImageSelectionService imageSelector;
  final HistoryRepository historyRepository;
  final SpeechService speechService;
  final bool initialSourceIsCamera;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final GlobalKey _errorKey = GlobalKey();
  late String _currentImagePath;
  bool _isAnalyzing = false;
  bool _imageLoadFailed = false;
  AnalysisException? _error;

  void _scrollToError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _errorKey.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _currentImagePath = widget.imagePath;
  }

  Future<void> _analyze() async {
    if (_isAnalyzing) {
      return;
    }
    setState(() {
      _isAnalyzing = true;
      _error = null;
    });

    try {
      final result = await widget.analyzer.analyze(_currentImagePath);
      AnalysisResult displayResult = result;
      HistoryEntry? savedEntry;
      String displayOriginalPath = _currentImagePath;
      List<WarningRecord>? extraWarnings;

      // Save real measurements ONCE right after analysis completes (never in build()).
      if (!result.isDemoData) {
        final entryId = DateTime.now().microsecondsSinceEpoch.toString();
        try {
          savedEntry = await widget.historyRepository.saveResult(
            entryId: entryId,
            result: result,
            originalImagePath: _currentImagePath,
          );
          final resolvedOrig = await widget.historyRepository.resolveImagePath(
            savedEntry.originalImageRelPath,
          );
          final resolvedOverlay = await widget.historyRepository.resolveImagePath(
            savedEntry.overlayImageRelPath,
          );
          if (resolvedOrig != null) {
            displayOriginalPath = resolvedOrig;
          }
          displayResult = savedEntry.toAnalysisResult(
            resolvedOverlayPath: resolvedOverlay ?? result.overlayImagePath,
          );
        } on HistoryCorruptException catch (exc) {
          extraWarnings = <WarningRecord>[
            ...result.warnings.map(WarningRecord.fromLegacyText),
            WarningRecord(
              code: WarningRecord.codeHistoryCorrupt,
              params: <String, String>{'backupPath': exc.backupPath},
            ),
          ];
        } on Object {
          // Low storage or write error must never discard or crash the result view.
          extraWarnings = <WarningRecord>[
            ...result.warnings.map(WarningRecord.fromLegacyText),
            const WarningRecord(code: WarningRecord.codeHistorySaveFailed),
          ];
        }
      }

      if (!mounted) {
        return;
      }
      await widget.speechService.stop();
      if (!mounted) {
        return;
      }
      setState(() => _isAnalyzing = false);
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            result: displayResult,
            originalImagePath: displayOriginalPath,
            historyEntry: savedEntry,
            historyRepository: widget.historyRepository,
            speechService: widget.speechService,
            warningRecordsOverride: extraWarnings,
          ),
        ),
      );
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalyzing = false;
        _error = exc;
      });
      _scrollToError();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalyzing = false;
        _error = const AnalysisException(AppErrorKind.analysisFailed, '');
      });
      _scrollToError();
    }
  }

  Future<void> _retake() async {
    if (_isAnalyzing) {
      return;
    }
    try {
      final String? newPath = widget.initialSourceIsCamera
          ? await widget.imageSelector.pickFromCamera()
          : await widget.imageSelector.pickFromGallery();

      if (!mounted || newPath == null) {
        return;
      }
      setState(() {
        _currentImagePath = newPath;
        _imageLoadFailed = false;
        _error = null;
      });
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() => _error = exc);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _error = const AnalysisException(AppErrorKind.pickerFailed, ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Stack(
      children: <Widget>[
        Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.previewTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double imageHeight = _error != null
                    ? 160.0
                    : (constraints.maxHeight * 0.42).clamp(200.0, 420.0);

                return ListView(
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: AppTheme.surfaceWhite,
                      child: Column(
                        children: <Widget>[
                          Text(
                            l10n.previewHint,
                            style: const TextStyle(fontSize: 16, color: AppTheme.textMuted),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          VoiceControlBar(
                            speechService: widget.speechService,
                            compact: true,
                            textBuilder: (loc) => loc.speechPreviewSummary,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      height: _imageLoadFailed ? null : imageHeight,
                      color: Colors.black,
                      child: _imageLoadFailed
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: ErrorStateView(
                                title: l10n.unreadableImageTitle,
                                message: l10n.unreadableImageMessage,
                                speechService: widget.speechService,
                                speechText: SpeechFormatter.buildErrorSpeechFromText(
                                  l10n,
                                  l10n.unreadableImageMessage,
                                ),
                                retryLabel: l10n.retake,
                                onRetry: _retake,
                                secondaryLabel: l10n.back,
                                onSecondary: () => Navigator.of(context).pop(),
                              ),
                            )
                          : InteractiveViewer(
                              minScale: 1.0,
                              maxScale: 5.0,
                              child: Center(
                                child: Image.file(
                                  File(_currentImagePath),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) {
                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                      if (mounted && !_imageLoadFailed) {
                                        setState(() => _imageLoadFailed = true);
                                      }
                                    });
                                    return const SizedBox.shrink();
                                  },
                                ),
                              ),
                            ),
                    ),
                    if (_error != null)
                      Padding(
                        key: _errorKey,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: ErrorStateView(
                          message: LocalizedMessages.errorText(l10n, _error!),
                          speechService: widget.speechService,
                          speechText: SpeechFormatter.buildErrorSpeech(l10n, _error!),
                          onRetry: _analyze,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          BigActionButton(
                            label: l10n.analyze,
                            icon: Icons.analytics_outlined,
                            onPressed: (_isAnalyzing || _imageLoadFailed) ? null : _analyze,
                          ),
                          const SizedBox(height: 12),
                          BigActionButton(
                            label: l10n.retake,
                            icon: Icons.camera_alt_outlined,
                            isPrimary: false,
                            onPressed: _isAnalyzing ? null : _retake,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        if (_isAnalyzing) const LoadingOverlay(),
      ],
    );
  }
}
