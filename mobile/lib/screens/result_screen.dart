import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/analysis_result.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/demo_banner.dart';

/// Displays the coverage percentage, highlighted-image area, and warnings.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    required this.result,
    required this.originalImagePath,
    super.key,
  });

  final AnalysisResult result;
  final String originalImagePath;

  void _startNewTest(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final previewPath = result.overlayImagePath ?? originalImagePath;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.resultTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            if (result.isDemoData) ...<Widget>[
              const DemoBanner(),
              const SizedBox(height: 18),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  children: <Widget>[
                    Text(
                      AppStrings.coverageLabel,
                      style: textTheme.titleMedium?.copyWith(color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${result.coveragePercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryBlue,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${AppStrings.pixelsSummaryLabel}: '
                      '${result.stainedPixels} / ${result.totalPaperPixels}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppStrings.detectionMethodLabel}: ${result.detectionMethod}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(AppStrings.highlightedImageTitle, style: textTheme.titleLarge),
            const SizedBox(height: 10),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    height: 220,
                    child: Container(
                      color: const Color(0xFFE5E7EB),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Image.file(
                            File(previewPath),
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.image_outlined,
                                size: 64,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ),
                          if (result.overlayImagePath == null)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: double.infinity,
                                color: Colors.black87,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: const Text(
                                  AppStrings.highlightedImagePlaceholder,
                                  style: TextStyle(fontSize: 14, color: Colors.white),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(AppStrings.warningsTitle, style: textTheme.titleLarge),
            const SizedBox(height: 10),
            if (result.warnings.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(AppStrings.noWarnings, style: textTheme.bodyLarge),
                ),
              )
            else
              Card(
                color: AppTheme.warningAmberLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppTheme.warningBorder, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final warning in result.warnings)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(
                                Icons.info_outline,
                                color: AppTheme.warningBorder,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  warning,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: AppTheme.textDark,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 22),
            BigActionButton(
              label: AppStrings.newTest,
              icon: Icons.add_a_photo,
              onPressed: () => _startNewTest(context),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
