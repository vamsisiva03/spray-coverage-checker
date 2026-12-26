import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/history_entry.dart';
import '../services/history_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/error_state_view.dart';
import 'result_screen.dart';

String _formatDateTime(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)}  ${two(dt.hour)}:${two(dt.minute)}';
}

/// Lists saved spray coverage tests newest first with thumbnail, date, and %.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.historyRepository,
    super.key,
  });

  final HistoryRepository historyRepository;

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
      setState(() {
        _entries = const <HistoryEntry>[];
        _errorMessage = '${AppStrings.historyCorruptNote}\n${exc.backupPath}';
        _loading = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = const <HistoryEntry>[];
        _errorMessage = AppStrings.historyLoadError;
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

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResultScreen(
          result: entry.toAnalysisResult(resolvedOverlayPath: overlayPath),
          originalImagePath: origPath ?? '',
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

    await widget.historyRepository.deleteEntry(entry.id);
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _confirmDeleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.historyDeleteAllTitle),
        content: const Text(AppStrings.historyDeleteAllBody),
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
            child: const Text(AppStrings.deleteAll),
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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.historyTitle),
        actions: <Widget>[
          if (_entries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: AppStrings.deleteAll,
              onPressed: _confirmDeleteAll,
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: ErrorStateView(
                        message: _errorMessage!,
                        onRetry: _load,
                      ),
                    ),
                  )
                : _entries.isEmpty
                    ? Center(
                        child: Padding(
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
                                AppStrings.historyEmptyTitle,
                                style: textTheme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.historyEmptyMessage,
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
                                            '${entry.coveragePercent.toStringAsFixed(2)}%',
                                            style: const TextStyle(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.primaryBlue,
                                              height: 1.1,
                                            ),
                                          ),
                                          if (entry.label != null) ...<Widget>[
                                            const SizedBox(height: 2),
                                            Text(
                                              entry.label!,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textDark,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          const SizedBox(height: 2),
                                          Text(
                                            _formatDateTime(entry.createdAt),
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
                                      tooltip: AppStrings.delete,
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
