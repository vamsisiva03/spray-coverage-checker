import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/analysis_exception.dart';
import '../models/analysis_result.dart';
import '../models/history_entry.dart';
import '../services/coverage_analyzer.dart';
import '../services/history_repository.dart';
import '../services/image_selection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/error_state_view.dart';
import '../widgets/loading_overlay.dart';
import 'result_screen.dart';

/// Shows the selected photo with pinch-to-zoom plus Analyze and Retake actions.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    required this.imagePath,
    required this.analyzer,
    required this.imageSelector,
    required this.historyRepository,
    this.initialSourceIsCamera = true,
    super.key,
  });

  final String imagePath;
  final CoverageAnalyzer analyzer;
  final ImageSelectionService imageSelector;
  final HistoryRepository historyRepository;
  final bool initialSourceIsCamera;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late String _currentImagePath;
  bool _isAnalyzing = false;
  bool _imageLoadFailed = false;
  String? _errorMessage;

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
      _errorMessage = null;
    });

    try {
      final result = await widget.analyzer.analyze(_currentImagePath);
      AnalysisResult displayResult = result;
      HistoryEntry? savedEntry;
      String displayOriginalPath = _currentImagePath;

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
          displayResult = AnalysisResult(
            coveragePercent: result.coveragePercent,
            stainedPixels: result.stainedPixels,
            totalPaperPixels: result.totalPaperPixels,
            blurScore: result.blurScore,
            globalBrightness: result.globalBrightness,
            paperBrightness: result.paperBrightness,
            paperAreaPx: result.paperAreaPx,
            paperMinSidePx: result.paperMinSidePx,
            paperMaxSidePx: result.paperMaxSidePx,
            paperCorners: result.paperCorners,
            warpedWidth: result.warpedWidth,
            warpedHeight: result.warpedHeight,
            overlayImagePath: result.overlayImagePath,
            detectionMethod: result.detectionMethod,
            paperBlurScore: result.paperBlurScore,
            whiteBalanceApplied: result.whiteBalanceApplied,
            warnings: <String>[...result.warnings, exc.message],
            isDemoData: false,
          );
        } on Object {
          // Low storage or write error must never discard or crash the result view.
          displayResult = AnalysisResult(
            coveragePercent: result.coveragePercent,
            stainedPixels: result.stainedPixels,
            totalPaperPixels: result.totalPaperPixels,
            blurScore: result.blurScore,
            globalBrightness: result.globalBrightness,
            paperBrightness: result.paperBrightness,
            paperAreaPx: result.paperAreaPx,
            paperMinSidePx: result.paperMinSidePx,
            paperMaxSidePx: result.paperMaxSidePx,
            paperCorners: result.paperCorners,
            warpedWidth: result.warpedWidth,
            warpedHeight: result.warpedHeight,
            overlayImagePath: result.overlayImagePath,
            detectionMethod: result.detectionMethod,
            paperBlurScore: result.paperBlurScore,
            whiteBalanceApplied: result.whiteBalanceApplied,
            warnings: <String>[
              ...result.warnings,
              AppStrings.historySaveFailedWarning,
            ],
            isDemoData: false,
          );
        }
      }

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
          ),
        ),
      );
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalyzing = false;
        _errorMessage = exc.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalyzing = false;
        _errorMessage = AppStrings.errorAnalysisFailed;
      });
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
        _errorMessage = null;
      });
    } on AnalysisException catch (exc) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = exc.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = AppStrings.errorGenericPicker);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Scaffold(
          appBar: AppBar(title: const Text(AppStrings.previewTitle)),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: AppTheme.surfaceWhite,
                  child: const Text(
                    AppStrings.previewHint,
                    style: TextStyle(fontSize: 16, color: AppTheme.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    color: Colors.black,
                    child: _imageLoadFailed
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: ErrorStateView(
                                title: AppStrings.unreadableImageTitle,
                                message: AppStrings.unreadableImageMessage,
                                retryLabel: AppStrings.retake,
                                onRetry: _retake,
                                secondaryLabel: AppStrings.back,
                                onSecondary: () => Navigator.of(context).pop(),
                              ),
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
                ),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: ErrorStateView(
                      message: _errorMessage!,
                      onRetry: _analyze,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      BigActionButton(
                        label: AppStrings.analyze,
                        icon: Icons.analytics_outlined,
                        onPressed: (_isAnalyzing || _imageLoadFailed) ? null : _analyze,
                      ),
                      const SizedBox(height: 12),
                      BigActionButton(
                        label: AppStrings.retake,
                        icon: Icons.camera_alt_outlined,
                        isPrimary: false,
                        onPressed: _isAnalyzing ? null : _retake,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isAnalyzing) const LoadingOverlay(),
      ],
    );
  }
}
