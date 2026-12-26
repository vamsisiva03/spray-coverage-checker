import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/analysis_exception.dart';

/// Abstraction over image picking so screens are easy to widget-test.
abstract class ImageSelectionService {
  /// Returns the local file path, or `null` if the user cancelled.
  Future<String?> pickFromCamera();

  /// Returns the local file path, or `null` if the user cancelled.
  Future<String?> pickFromGallery();

  /// Recovers a photo on Android if the OS closed the app while the camera
  /// was open. Returns `null` when nothing is waiting to be recovered.
  Future<String?> retrieveLostImage();
}

/// Real implementation backed by `image_picker`.
///
/// Important: `maxWidth`, `maxHeight`, and `imageQuality` are intentionally
/// left unset so the full original image is kept without resizing or
/// compression (which would lose tiny 1-2 px droplets).
///
/// Note: User-visible error messages are rendered in the active language via
/// `LocalizedMessages.errorText(l10n, exc)` using [AnalysisException.kind].
class DeviceImageSelectionService implements ImageSelectionService {
  DeviceImageSelectionService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pickFromCamera() => _pick(ImageSource.camera);

  @override
  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<String?> _pick(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source);
      if (file == null) {
        // User backed out or cancelled selection.
        return null;
      }
      await _validateReadableFile(file.path);
      return file.path;
    } on AnalysisException {
      rethrow;
    } on PlatformException catch (exc) {
      throw _mapPlatformException(exc);
    } catch (exc) {
      throw AnalysisException(
        AppErrorKind.pickerFailed,
        'Picker error',
        details: exc.toString(),
      );
    }
  }

  @override
  Future<String?> retrieveLostImage() async {
    if (kIsWeb || !Platform.isAndroid) {
      return null;
    }

    try {
      final LostDataResponse response = await _picker.retrieveLostData();
      if (response.isEmpty) {
        return null;
      }
      final XFile? file = response.file;
      if (file != null) {
        await _validateReadableFile(file.path);
        return file.path;
      }
      if (response.exception != null) {
        throw _mapPlatformException(response.exception!);
      }
      return null;
    } on AnalysisException {
      rethrow;
    } on PlatformException catch (exc) {
      throw _mapPlatformException(exc);
    } catch (_) {
      return null;
    }
  }

  Future<void> _validateReadableFile(String path) async {
    if (path.isEmpty) {
      throw const AnalysisException(
        AppErrorKind.unreadableFile,
        'Empty file path',
      );
    }
    final file = File(path);
    final bool exists = await file.exists();
    if (!exists) {
      throw const AnalysisException(
        AppErrorKind.unreadableFile,
        'File does not exist',
      );
    }
    final int size = await file.length();
    if (size <= 0) {
      throw const AnalysisException(
        AppErrorKind.unreadableFile,
        'File is empty',
      );
    }
  }

  AnalysisException _mapPlatformException(PlatformException exc) {
    final code = exc.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      return AnalysisException(
        AppErrorKind.permissionDenied,
        'Permission denied',
        details: exc.code,
      );
    }
    if (code.contains('camera') || code.contains('no_available_camera')) {
      return AnalysisException(
        AppErrorKind.cameraUnavailable,
        'Camera unavailable',
        details: exc.code,
      );
    }
    return AnalysisException(
      AppErrorKind.pickerFailed,
      'Picker error',
      details: exc.code,
    );
  }
}
