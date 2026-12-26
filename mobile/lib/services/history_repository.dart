import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/analysis_result.dart';
import '../models/history_entry.dart';

/// Raised when `history.json` is unreadable/corrupt and has been backed up
/// instead of silently overwritten.
class HistoryCorruptException implements Exception {
  const HistoryCorruptException(this.backupPath, this.message);

  final String backupPath;
  final String message;

  @override
  String toString() => 'HistoryCorruptException: $message (backup: $backupPath)';
}

/// Storage abstraction for saved test results (easy to swap for sqflite later).
abstract class HistoryRepository {
  /// Returns saved entries ordered newest first.
  Future<List<HistoryEntry>> listEntries();

  /// Saves a real analysis result once (idempotent if [entryId] already exists).
  Future<HistoryEntry> saveResult({
    required String entryId,
    required AnalysisResult result,
    required String originalImagePath,
    String? label,
    String? labelCode,
    DateTime? createdAt,
  });

  /// Updates the optional label on an existing entry in place.
  /// Preset leaf positions pass [labelCode] (translatable); user-typed custom
  /// text passes [label] with `labelCode: null` (never translated).
  Future<HistoryEntry> updateLabel(
    String entryId, {
    String? label,
    String? labelCode,
  });

  /// Deletes one entry and its copied image files. Missing files are ignored.
  Future<void> deleteEntry(String entryId);

  /// Deletes all saved entries and all copied image files.
  Future<void> deleteAll();

  /// Resolves a relative image filename stored inside a [HistoryEntry].
  Future<String?> resolveImagePath(String? relPath);
}

/// File-backed history store using an atomic `history.json` inside persistent
/// app storage (`<appDocumentsDir>/spray_history/`).
class FileHistoryRepository implements HistoryRepository {
  FileHistoryRepository({
    Future<Directory> Function()? baseDirProvider,
    this.appVersion = kAppVersion,
  }) : _baseDirProvider = baseDirProvider ?? _defaultBaseDir;

  final Future<Directory> Function() _baseDirProvider;
  final String appVersion;

  static const String historyFolderName = 'spray_history';
  static const String imagesFolderName = 'images';
  static const String indexFileName = 'history.json';
  static const String tempIndexFileName = 'history.json.tmp';

  // Serializes all reads/writes/deletes so concurrent calls never lose entries.
  Future<void> _queue = Future<void>.value();
  int _backupCounter = 0;

  static Future<Directory> _defaultBaseDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}${Platform.pathSeparator}$historyFolderName');
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (err, st) {
        completer.completeError(err, st);
      }
    });
    return completer.future;
  }

  Future<Directory> _ensureBaseDir() async {
    final dir = await _baseDirProvider();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _ensureImagesDir(Directory baseDir) async {
    final dir = Directory('${baseDir.path}${Platform.pathSeparator}$imagesFolderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  File _indexFile(Directory baseDir) =>
      File('${baseDir.path}${Platform.pathSeparator}$indexFileName');

  String _extensionOf(String path) {
    final sep = path.lastIndexOf(RegExp(r'[/\\]'));
    final name = sep >= 0 ? path.substring(sep + 1) : path;
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) {
      return '.jpg';
    }
    final ext = name.substring(dot).toLowerCase();
    return ext.length <= 6 ? ext : '.jpg';
  }

  /// Reads entries; if `history.json` is corrupt, saves a timestamped backup
  /// copy and throws [HistoryCorruptException] instead of silently overwriting.
  Future<List<HistoryEntry>> _readEntriesLocked(Directory baseDir) async {
    final file = _indexFile(baseDir);
    if (!await file.exists()) {
      return <HistoryEntry>[];
    }

    final rawText = await file.readAsString();
    if (rawText.trim().isEmpty) {
      return <HistoryEntry>[];
    }

    try {
      final decoded = jsonDecode(rawText);
      if (decoded is! List) {
        throw const FormatException('Root JSON value must be a list.');
      }
      final entries = decoded
          .map((item) => HistoryEntry.fromJson(Map<String, Object?>.from(item as Map)))
          .toList();
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return entries;
    } on Object {
      final backupPath = await _backupCorruptFile(baseDir, file);
      throw HistoryCorruptException(
        backupPath,
        'Saved history file could not be read. A backup copy was kept at $backupPath.',
      );
    }
  }

  Future<String> _backupCorruptFile(Directory baseDir, File corruptFile) async {
    _backupCounter += 1;
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    final backupName = 'history.corrupt.$stamp.$_backupCounter.json';
    final backupFile = File('${baseDir.path}${Platform.pathSeparator}$backupName');
    await corruptFile.copy(backupFile.path);
    // Move the corrupt original aside ONLY after the backup copy succeeds so
    // the file is never silently overwritten or lost.
    await corruptFile.delete();
    return backupFile.path;
  }

  Future<void> _writeEntriesLocked(Directory baseDir, List<HistoryEntry> entries) async {
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final tmpFile = File('${baseDir.path}${Platform.pathSeparator}$tempIndexFileName');
    final targetFile = _indexFile(baseDir);
    final payload = jsonEncode(entries.map((e) => e.toJson()).toList());

    await tmpFile.writeAsString(payload, flush: true);
    if (await targetFile.exists()) {
      // On Windows, File.rename can fail if target exists; remove temp first on error.
      try {
        await tmpFile.rename(targetFile.path);
      } on FileSystemException {
        await tmpFile.copy(targetFile.path);
        await tmpFile.delete();
      }
    } else {
      await tmpFile.rename(targetFile.path);
    }
  }

  Future<void> _safeDeleteFile(String? path) async {
    if (path == null || path.isEmpty) {
      return;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Missing/locked file should not crash history deletion.
    }
  }

  @override
  Future<List<HistoryEntry>> listEntries() {
    return _enqueue(() async {
      final baseDir = await _ensureBaseDir();
      return _readEntriesLocked(baseDir);
    });
  }

  @override
  Future<HistoryEntry> saveResult({
    required String entryId,
    required AnalysisResult result,
    required String originalImagePath,
    String? label,
    String? labelCode,
    DateTime? createdAt,
  }) {
    return _enqueue(() async {
      final baseDir = await _ensureBaseDir();
      final entries = await _readEntriesLocked(baseDir);

      // Idempotent guard: never save the same test ID twice.
      for (final existing in entries) {
        if (existing.id == entryId) {
          return existing;
        }
      }

      final imagesDir = await _ensureImagesDir(baseDir);
      final origExt = _extensionOf(originalImagePath);
      final origRel = '$imagesFolderName/${entryId}_orig$origExt';
      final origDest = '${imagesDir.path}${Platform.pathSeparator}${entryId}_orig$origExt';

      String? overlayRel;
      String? overlayDest;
      File? copiedOrig;
      File? copiedOverlay;

      try {
        final origSrc = File(originalImagePath);
        if (!await origSrc.exists()) {
          throw FileSystemException('Original image file not found.', originalImagePath);
        }
        copiedOrig = await origSrc.copy(origDest);

        final srcOverlayPath = result.overlayImagePath;
        if (srcOverlayPath != null && srcOverlayPath.isNotEmpty) {
          final overlaySrc = File(srcOverlayPath);
          if (await overlaySrc.exists()) {
            final ovExt = _extensionOf(srcOverlayPath);
            overlayRel = '$imagesFolderName/${entryId}_overlay$ovExt';
            overlayDest =
                '${imagesDir.path}${Platform.pathSeparator}${entryId}_overlay$ovExt';
            copiedOverlay = await overlaySrc.copy(overlayDest);
          }
        }

        final cleanCode =
            (labelCode == null || labelCode.trim().isEmpty) ? null : labelCode.trim();
        final cleanLabel = cleanCode != null ? null : _normalizeLabel(label);
        final entry = HistoryEntry.fromResult(
          id: entryId,
          createdAt: createdAt ?? DateTime.now(),
          appVersion: appVersion,
          result: result,
          originalImageRelPath: origRel,
          overlayImageRelPath: overlayRel,
          label: cleanLabel,
          labelCode: cleanCode,
        );

        entries.insert(0, entry);
        await _writeEntriesLocked(baseDir, entries);
        return entry;
      } catch (_) {
        // Clean up any partial copies if saving failed (e.g., low storage).
        await _safeDeleteFile(copiedOrig?.path);
        await _safeDeleteFile(copiedOverlay?.path);
        rethrow;
      }
    });
  }

  @override
  Future<HistoryEntry> updateLabel(
    String entryId, {
    String? label,
    String? labelCode,
  }) {
    return _enqueue(() async {
      final baseDir = await _ensureBaseDir();
      final entries = await _readEntriesLocked(baseDir);
      final index = entries.indexWhere((e) => e.id == entryId);
      if (index < 0) {
        throw StateError('History entry not found: $entryId');
      }
      final cleanCode = (labelCode == null || labelCode.trim().isEmpty)
          ? null
          : labelCode.trim();
      final cleanLabel = cleanCode != null ? null : _normalizeLabel(label);
      final updated = entries[index].copyWith(
        label: cleanLabel,
        clearLabel: cleanLabel == null,
        labelCode: cleanCode,
        clearLabelCode: cleanCode == null,
      );
      entries[index] = updated;
      await _writeEntriesLocked(baseDir, entries);
      return updated;
    });
  }

  @override
  Future<void> deleteEntry(String entryId) {
    return _enqueue(() async {
      final baseDir = await _ensureBaseDir();
      final entries = await _readEntriesLocked(baseDir);
      final index = entries.indexWhere((e) => e.id == entryId);
      if (index < 0) {
        return;
      }
      final removed = entries.removeAt(index);
      await _writeEntriesLocked(baseDir, entries);

      final origPath = _resolveSync(baseDir, removed.originalImageRelPath);
      final overlayPath = _resolveSync(baseDir, removed.overlayImageRelPath);
      await _safeDeleteFile(origPath);
      await _safeDeleteFile(overlayPath);
    });
  }

  @override
  Future<void> deleteAll() {
    return _enqueue(() async {
      final baseDir = await _ensureBaseDir();
      final entries = await _readEntriesLocked(baseDir);
      await _writeEntriesLocked(baseDir, <HistoryEntry>[]);

      for (final entry in entries) {
        await _safeDeleteFile(_resolveSync(baseDir, entry.originalImageRelPath));
        await _safeDeleteFile(_resolveSync(baseDir, entry.overlayImageRelPath));
      }

      // Also remove any orphaned files left in images/.
      final imagesDir = Directory('${baseDir.path}${Platform.pathSeparator}$imagesFolderName');
      if (await imagesDir.exists()) {
        await for (final entity in imagesDir.list(followLinks: false)) {
          if (entity is File) {
            await _safeDeleteFile(entity.path);
          }
        }
      }
    });
  }

  @override
  Future<String?> resolveImagePath(String? relPath) async {
    if (relPath == null || relPath.isEmpty) {
      return null;
    }
    final baseDir = await _ensureBaseDir();
    return _resolveSync(baseDir, relPath);
  }

  String? _resolveSync(Directory baseDir, String? relPath) {
    if (relPath == null || relPath.isEmpty) {
      return null;
    }
    final normalized = relPath.replaceAll('/', Platform.pathSeparator);
    return '${baseDir.path}${Platform.pathSeparator}$normalized';
  }

  String? _normalizeLabel(String? label) {
    if (label == null) {
      return null;
    }
    final trimmed = label.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
