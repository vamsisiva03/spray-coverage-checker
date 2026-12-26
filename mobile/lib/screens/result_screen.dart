import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/analysis_result.dart';
import '../models/history_entry.dart';
import '../services/history_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/demo_banner.dart';

/// Displays the coverage percentage, highlighted-image area, optional label,
/// app version, and warnings for either a fresh result or a saved history entry.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    required this.result,
    required this.originalImagePath,
    this.historyEntry,
    this.historyRepository,
    this.showDeleteAction = false,
    super.key,
  });

  final AnalysisResult result;
  final String originalImagePath;
  final HistoryEntry? historyEntry;
  final HistoryRepository? historyRepository;
  final bool showDeleteAction;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  String? _label;
  String? _labelError;
  bool _isSavingLabel = false;

  @override
  void initState() {
    super.initState();
    _label = widget.historyEntry?.label;
  }

  void _startNewTest(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _editLabel() async {
    final entry = widget.historyEntry;
    final repo = widget.historyRepository;
    if (entry == null || repo == null || _isSavingLabel) {
      return;
    }

    final chosen = await showDialog<String?>(
      context: context,
      builder: (_) => _LabelDialog(initialText: _label ?? ''),
    );

    if (chosen == null || !mounted) {
      return;
    }

    setState(() {
      _isSavingLabel = true;
      _labelError = null;
    });
    try {
      final updated = await repo.updateLabel(entry.id, chosen.isEmpty ? null : chosen);
      if (!mounted) {
        return;
      }
      setState(() {
        _label = updated.label;
        _isSavingLabel = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSavingLabel = false;
        _labelError = AppStrings.historySaveFailedWarning;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    final entry = widget.historyEntry;
    final repo = widget.historyRepository;
    if (entry == null || repo == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.historyDeleteOneTitle),
        content: const Text(AppStrings.historyDeleteOneBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await repo.deleteEntry(entry.id);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final result = widget.result;
    final previewPath = result.overlayImagePath ?? widget.originalImagePath;
    final pixelLabel = result.isDemoData
        ? AppStrings.demoPixelsSummaryLabel
        : AppStrings.pixelsSummaryLabel;
    final coverageText = result.isDemoData
        ? '${result.coveragePercent.toStringAsFixed(1)}%'
        : '${result.coveragePercent.toStringAsFixed(2)}%';
    final versionText = widget.historyEntry?.appVersion ?? (result.isDemoData ? null : kAppVersion);
    final canEditLabel = widget.historyEntry != null && widget.historyRepository != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.resultTitle),
        actions: <Widget>[
          if (widget.showDeleteAction && canEditLabel)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: AppStrings.delete,
              onPressed: _confirmAndDelete,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            if (result.isDemoData) ...<Widget>[
              const DemoBanner(),
              const SizedBox(height: 18),
            ],
            if (canEditLabel) ...<Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.label_outline, color: AppTheme.primaryBlue, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _label ?? AppStrings.labelHint,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: _label != null ? FontWeight.w700 : FontWeight.w400,
                            color: _label != null ? AppTheme.textDark : AppTheme.textMuted,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                        ),
                        onPressed: _isSavingLabel ? null : _editLabel,
                        child: Text(_label == null ? AppStrings.addLabel : AppStrings.editLabel),
                      ),
                    ],
                  ),
                ),
              ),
              if (_labelError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _labelError!,
                    style: const TextStyle(color: AppTheme.errorRed, fontSize: 14),
                  ),
                ),
              const SizedBox(height: 14),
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
                      coverageText,
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryBlue,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$pixelLabel: ${result.stainedPixels} / ${result.totalPaperPixels}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppStrings.detectionMethodLabel}: ${result.detectionMethod}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (versionText != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.appVersionLabel}: $versionText',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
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
                    height: 240,
                    child: Container(
                      color: const Color(0xFFE5E7EB),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 5.0,
                            child: Image.file(
                              File(previewPath),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.broken_image_outlined,
                                      size: 56,
                                      color: AppTheme.textMuted,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      AppStrings.savedImageMissing,
                                      style: TextStyle(fontSize: 15, color: AppTheme.textMuted),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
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
                  if (result.overlayImagePath != null)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        AppStrings.overlayZoomHint,
                        style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
                        textAlign: TextAlign.center,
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

/// Owns its [TextEditingController] so disposal happens strictly after the
/// dialog's closing animation finishes.
class _LabelDialog extends StatefulWidget {
  const _LabelDialog({required this.initialText});

  final String initialText;

  @override
  State<_LabelDialog> createState() => _LabelDialogState();
}

class _LabelDialogState extends State<_LabelDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.labelTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final preset in AppStrings.quickLabels)
                  ActionChip(
                    label: Text(preset),
                    onPressed: () {
                      _controller.text = preset;
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 40,
              decoration: const InputDecoration(
                hintText: AppStrings.labelHint,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text(AppStrings.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(''),
          child: const Text(AppStrings.clearLabel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text(AppStrings.saveLabel),
        ),
      ],
    );
  }
}
