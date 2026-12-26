import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/localized_messages.dart';
import '../models/history_entry.dart';
import '../services/history_repository.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/error_state_view.dart';
import 'result_screen.dart';

/// Lists saved spray coverage tests newest first with thumbnail, date, and %.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.historyRepository,
    required this.speechService,
    super.key,
  });

  final HistoryRepository historyRepository;
  final SpeechService speechService;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  String? _errorMessage;
  List<HistoryEntry> _entries = const <HistoryEntry>[];
  Map<String, String?> _thumbnailPaths = const <String, String?>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final entries = await widget.historyRepository.listEntries();
      final thumbs = <String, String?>{};
      for (final e in entries) {
        final rel = e.overlayImageRelPath ?? e.originalImageRelPath;
        thumbs[e.id] = await widget.historyRepository.resolveImagePath(rel);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = entries;
        _thumbnailPaths = thumbs;
        _loading = false;
      });
    } on HistoryCorruptException catch (exc) {
      if (!mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      setState(() {
        _entries = const <HistoryEntry>[];
        _errorMessage = '${l10n.historyCorruptNote}\n${exc.backupPath}';
        _loading = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      setState(() {
        _entries = const <HistoryEntry>[];
        _errorMessage = l10n.historyLoadError;
        _loading = false;
      });
    }
  }

  Future<void> _openEntry(HistoryEntry entry) async {
    final origPath = await widget.historyRepository.resolveImagePath(entry.originalImageRelPath);
    final overlayPath = await widget.historyRepository.resolveImagePath(entry.overlayImageRelPath);
    if (!mounted) {
      return;
    }

    await widget.speechService.stop();
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResultScreen(
          result: entry.toAnalysisResult(resolvedOverlayPath: overlayPath),
          originalImagePath: origPath ?? '',
          speechService: widget.speechService,
          historyEntry: entry,
          historyRepository: widget.historyRepository,
          showDeleteAction: true,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _confirmDeleteOne(HistoryEntry entry) async {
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

    await widget.historyRepository.deleteEntry(entry.id);
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _confirmDeleteAll() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.historyDeleteAllTitle),
        content: Text(l10n.historyDeleteAllBody),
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
            child: Text(l10n.deleteAll),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await widget.historyRepository.deleteAll();
    if (!mounted) {
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.historyTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          if (_entries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: l10n.deleteAll,
              onPressed: _confirmDeleteAll,
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ErrorStateView(
                      message: _errorMessage!,
                      speechService: widget.speechService,
                      onRetry: _load,
                    ),
                  )
                : _entries.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.history,
                                size: 72,
                                color: AppTheme.textMuted,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l10n.historyEmptyTitle,
                                style: textTheme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l10n.historyEmptyMessage,
                                style: textTheme.bodyLarge?.copyWith(color: AppTheme.textMuted),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final entry = _entries[index];
                          final thumbPath = _thumbnailPaths[entry.id];
                          final displayLabel =
                              LocalizedMessages.displayEntryLabel(l10n, entry);

                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openEntry(entry),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: <Widget>[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        width: 68,
                                        height: 68,
                                        child: Container(
                                          color: const Color(0xFFE5E7EB),
                                          child: thumbPath == null
                                              ? const Icon(
                                                  Icons.image_not_supported_outlined,
                                                  color: AppTheme.textMuted,
                                                )
                                              : Image.file(
                                                  File(thumbPath),
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => const Icon(
                                                    Icons.broken_image_outlined,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            LocalizedMessages.formatPercent(
                                              l10n,
                                              entry.coveragePercent,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.primaryBlue,
                                              height: 1.1,
                                            ),
                                          ),
                                          if (displayLabel != null) ...<Widget>[
                                            const SizedBox(height: 2),
                                            Text(
                                              displayLabel,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textDark,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          const SizedBox(height: 2),
                                          Text(
                                            LocalizedMessages.formatDateTime(
                                              l10n,
                                              entry.createdAt,
                                            ),
                                            style: textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      constraints: const BoxConstraints(
                                        minWidth: AppTheme.minTouchTarget,
                                        minHeight: AppTheme.minTouchTarget,
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: AppTheme.errorRed,
                                        size: 26,
                                      ),
                                      tooltip: l10n.delete,
                                      onPressed: () => _confirmDeleteOne(entry),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
