import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/localized_messages.dart';
import '../l10n/speech_formatter.dart';
import '../models/analysis_result.dart';
import '../models/history_entry.dart';
import '../models/warning_record.dart';
import '../services/history_repository.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';
import '../widgets/demo_banner.dart';
import '../widgets/voice_control_bar.dart';

/// Displays the coverage percentage (as a test estimate), highlighted overlay,
/// optional label, app version, voice guide, and warnings localized to the
/// active language.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    required this.result,
    required this.originalImagePath,
    required this.speechService,
    this.historyEntry,
    this.historyRepository,
    this.warningRecordsOverride,
    this.showDeleteAction = false,
    super.key,
  });

  final AnalysisResult result;
  final String originalImagePath;
  final SpeechService speechService;
  final HistoryEntry? historyEntry;
  final HistoryRepository? historyRepository;
  final List<WarningRecord>? warningRecordsOverride;
  final bool showDeleteAction;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  String? _label;
  String? _labelCode;
  String? _labelError;
  bool _isSavingLabel = false;

  @override
  void initState() {
    super.initState();
    _label = widget.historyEntry?.label;
    _labelCode = widget.historyEntry?.labelCode;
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
    final l10n = AppLocalizations.of(context);
    final initialText = _labelCode != null
        ? LocalizedMessages.leafLabel(l10n, _labelCode!)
        : (_label ?? '');

    final selection = await showDialog<_LabelSelection?>(
      context: context,
      builder: (_) => _LabelDialog(
        initialText: initialText,
        initialCode: _labelCode,
      ),
    );

    if (selection == null || !mounted) {
      return;
    }

    setState(() {
      _isSavingLabel = true;
      _labelError = null;
    });
    try {
      final updated = await repo.updateLabel(
        entry.id,
        label: selection.customText,
        labelCode: selection.labelCode,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _label = updated.label;
        _labelCode = updated.labelCode;
        _isSavingLabel = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSavingLabel = false;
        _labelError = l10n.historySaveFailedWarning;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    final entry = widget.historyEntry;
    final repo = widget.historyRepository;
    if (entry == null || repo == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.historyDeleteOneTitle),
        content: Text(l10n.historyDeleteOneBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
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
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final result = widget.result;
    final previewPath = result.overlayImagePath ?? widget.originalImagePath;
    final pixelLabel = result.isDemoData
        ? l10n.demoPixelsSummaryLabel
        : l10n.pixelsSummaryLabel;
    final coverageText = LocalizedMessages.formatPercent(
      l10n,
      result.coveragePercent,
      fractionDigits: result.isDemoData ? 1 : 2,
    );
    final stainedText = LocalizedMessages.formatInteger(l10n, result.stainedPixels);
    final totalText = LocalizedMessages.formatInteger(l10n, result.totalPaperPixels);
    final versionText =
        widget.historyEntry?.appVersion ?? (result.isDemoData ? null : kAppVersion);
    final canEditLabel = widget.historyEntry != null && widget.historyRepository != null;

    final String? shownLabel = _labelCode != null
        ? LocalizedMessages.leafLabel(l10n, _labelCode!)
        : _label;

    final List<String> displayWarnings;
    if (widget.warningRecordsOverride != null) {
      displayWarnings = widget.warningRecordsOverride!
          .map((r) => LocalizedMessages.warningText(l10n, r))
          .toList(growable: false);
    } else if (widget.historyEntry != null) {
      displayWarnings = widget.historyEntry!.effectiveWarningRecords
          .map((r) => LocalizedMessages.warningText(l10n, r))
          .toList(growable: false);
    } else {
      displayWarnings = result.warnings
          .map((raw) => LocalizedMessages.warningFromRawText(l10n, raw))
          .toList(growable: false);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.resultTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          if (widget.showDeleteAction && canEditLabel)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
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
            VoiceControlBar(
              speechService: widget.speechService,
              textBuilder: (loc) => SpeechFormatter.buildResultSpeech(
                loc,
                coveragePercent: result.coveragePercent,
                isDemoData: result.isDemoData,
                displayWarnings: displayWarnings,
              ),
            ),
            const SizedBox(height: 16),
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
                          shownLabel ?? l10n.labelHint,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: shownLabel != null ? FontWeight.w700 : FontWeight.w400,
                            color: shownLabel != null ? AppTheme.textDark : AppTheme.textMuted,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            AppTheme.minTouchTarget,
                            AppTheme.minTouchTarget,
                          ),
                        ),
                        onPressed: _isSavingLabel ? null : _editLabel,
                        child: Text(shownLabel == null ? l10n.addLabel : l10n.editLabel),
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
                      l10n.coverageLabel,
                      style: textTheme.titleMedium?.copyWith(color: AppTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        coverageText,
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primaryBlue,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$pixelLabel: ${l10n.pixelsRatio(stainedText, totalText)}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.detectionMethodLabel}: ${result.detectionMethod}',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (versionText != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        '${l10n.appVersionLabel}: $versionText',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      l10n.estimateDisclaimer,
                      style: textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: AppTheme.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(l10n.highlightedImageTitle, style: textTheme.titleLarge),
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
                              errorBuilder: (_, _, _) => Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.broken_image_outlined,
                                        size: 52,
                                        color: AppTheme.textMuted,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        l10n.savedImageMissing,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: AppTheme.textMuted,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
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
                                child: Text(
                                  l10n.highlightedImagePlaceholder,
                                  style: const TextStyle(fontSize: 14, color: Colors.white),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (result.overlayImagePath != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        l10n.overlayZoomHint,
                        style: const TextStyle(fontSize: 14, color: AppTheme.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(l10n.warningsTitle, style: textTheme.titleLarge),
            const SizedBox(height: 10),
            if (displayWarnings.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.noWarnings, style: textTheme.bodyLarge),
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
                      for (final warning in displayWarnings)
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
              label: l10n.newTest,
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

class _LabelSelection {
  const _LabelSelection({this.labelCode, this.customText});

  final String? labelCode;
  final String? customText;
}

/// Owns its [TextEditingController] so disposal happens strictly after the
/// dialog's closing animation finishes.
class _LabelDialog extends StatefulWidget {
  const _LabelDialog({required this.initialText, this.initialCode});

  final String initialText;
  final String? initialCode;

  @override
  State<_LabelDialog> createState() => _LabelDialogState();
}

class _LabelDialogState extends State<_LabelDialog> {
  late final TextEditingController _controller;
  String? _selectedCode;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.initialCode;
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.labelTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final code in LeafLabelCode.all)
                  ActionChip(
                    label: Text(LocalizedMessages.leafLabel(l10n, code)),
                    onPressed: () {
                      setState(() {
                        _selectedCode = code;
                        _controller.text = LocalizedMessages.leafLabel(l10n, code);
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 40,
              onChanged: (value) {
                if (_selectedCode != null &&
                    value != LocalizedMessages.leafLabel(l10n, _selectedCode!)) {
                  // Once the user edits the text manually, store it verbatim as custom.
                  setState(() => _selectedCode = null);
                }
              },
              decoration: InputDecoration(
                hintText: l10n.labelHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(const _LabelSelection()),
          child: Text(l10n.clearLabel),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              Navigator.of(context).pop(const _LabelSelection());
            } else if (_selectedCode != null) {
              Navigator.of(context).pop(_LabelSelection(labelCode: _selectedCode));
            } else {
              Navigator.of(context).pop(_LabelSelection(customText: text));
            }
          },
          child: Text(l10n.saveLabel),
        ),
      ],
    );
  }
}
