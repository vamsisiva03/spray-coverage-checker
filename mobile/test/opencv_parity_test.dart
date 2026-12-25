// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/services/opencv_coverage_analyzer.dart';

const double maxDiffPp = 0.5;

Map<String, dynamic> _runPythonAnalyze(String imagePath, {bool fullFrame = false}) {
  final repoRoot = Directory.current.parent.path;
  final script = '''
import json, sys
sys.path.insert(0, r"$repoRoot/src")
from spray_coverage import analyze_image, SprayCoverageError
path = sys.argv[1]
full_frame = sys.argv[2] == "1"
try:
    res = analyze_image(path, save_output=False, full_frame=full_frame)
    print(json.dumps({
        "ok": True,
        "coverage_percent": res.coverage_percent,
        "stained_pixels": res.stained_pixels,
        "total_paper_pixels": res.total_paper_pixels,
        "detection_method": res.detection_method,
        "warped_h": int(res.warped_shape[0]),
        "warped_w": int(res.warped_shape[1]),
        "blur_score": res.blur_score,
        "paper_blur_score": res.paper_blur_score,
    }))
except SprayCoverageError as exc:
    print(json.dumps({
        "ok": False,
        "error_type": type(exc).__name__,
        "reason": getattr(exc, "reason", None),
        "message": str(exc),
    }))
''';
  final proc = Process.runSync('python', <String>['-c', script, imagePath, fullFrame ? '1' : '0']);
  if (proc.exitCode != 0) {
    throw StateError('Python call failed: ${proc.stderr}');
  }
  return jsonDecode((proc.stdout as String).trim()) as Map<String, dynamic>;
}

void _prepareExtraImages(Directory tempDir) {
  final repoRoot = Directory.current.parent.path;
  final script = '''
import sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
sys.path.insert(0, r"$repoRoot/tests")
from generate_synthetic import build_sample, generate_stain_mask, make_background, render_card

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)

# Full-frame cropped card
mask = generate_stain_mask(380, 560, target_coverage_percent=25.0, seed=91)
cv2.imwrite(str(out / "full_frame_25pct.png"), render_card(mask, seed=91))

# Error test cases
s = build_sample("err_base", 25.0, seed=62)
cv2.imwrite(str(out / "err_blurry.png"), cv2.GaussianBlur(s.image_bgr, (31, 31), 9.0))
cv2.imwrite(str(out / "err_dark.png"), np.clip(s.image_bgr.astype(np.float32) * 0.12, 0, 255).astype(np.uint8))
cv2.imwrite(str(out / "err_no_paper.png"), make_background(720, 960, kind="no_paper", seed=61))
cv2.imwrite(str(out / "err_too_small.png"), build_sample("small", 25.0, small_card=True, seed=64).image_bgr)

# EXIF-rotated phone JPEGs (orientations 6=90 CW, 3=180, 8=270 CW)
tilted = build_sample("exif_src", 25.0, perspective_tilt=True, seed=3).image_bgr
rgb = cv2.cvtColor(tilted, cv2.COLOR_BGR2RGB)
pil_img = Image.fromarray(rgb)
for orientation in (3, 6, 8):
    exif = pil_img.getexif()
    exif[274] = orientation
    pil_img.save(out / f"exif_orient_{orientation}.jpg", format="JPEG", quality=95, exif=exif)

# Native sharp 50+ megapixel image (8160 x 6144 = 50,135,040 px)
# Rendered natively (not upscaled) so edges are sharp like a real 50 MP camera.
mask_50 = generate_stain_mask(4200, 6200, target_coverage_percent=25.0, seed=50, radius_range=(35, 140))
card_50 = render_card(mask_50, noise_std=3.5, seed=50)
canvas_50 = make_background(6144, 8160, kind="neutral", seed=50)
y0, x0 = (6144 - 4200) // 2, (8160 - 6200) // 2
canvas_50[y0:y0 + 4200, x0:x0 + 6200] = card_50
cv2.imwrite(str(out / "stress_50mp.jpg"), canvas_50, [int(cv2.IMWRITE_JPEG_QUALITY), 90])
''';
  final proc = Process.runSync('python', <String>['-c', script, tempDir.path]);
  if (proc.exitCode != 0) {
    throw StateError('Failed to generate parity images: ${proc.stderr}');
  }
}

void main() {
  final tempDir = Directory.systemTemp.createTempSync('wsp_dart_parity_');

  setUpAll(() {
    _prepareExtraImages(tempDir);
  });

  tearDownAll(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('Dart vs Python parity on synthetic samples (<= 0.5 pp)', () async {
    final samplesDir = Directory('${Directory.current.parent.path}/outputs/synthetic_samples');
    final files = samplesDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.png'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    // Also include full_frame_25pct.png.
    final testCases = <(String, String, bool)>[
      for (final f in files) (f.uri.pathSegments.last, f.path, false),
      ('full_frame_25pct.png', '${tempDir.path}/full_frame_25pct.png', true),
    ];

    print('\nDART VS PYTHON PARITY TABLE');
    print('image                         py%      dart%    diff(pp)  py_method          dart_method');
    print('-----------------------------------------------------------------------------------------');

    final failures = <String>[];
    for (final (label, path, isFullFrame) in testCases) {
      final py = _runPythonAnalyze(path, fullFrame: isFullFrame);
      final analyzer = OpenCvCoverageAnalyzer(fullFrame: isFullFrame, saveOverlay: true);
      final dart = await analyzer.analyze(path);

      expect(dart.isDemoData, isFalse);
      expect(dart.overlayImagePath, isNotNull);
      expect(File(dart.overlayImagePath!).existsSync(), isTrue);
      // Clean up temporary overlay.
      File(dart.overlayImagePath!).deleteSync();

      final pyCov = (py['coverage_percent'] as num).toDouble();
      final diff = (dart.coveragePercent - pyCov).abs();
      print(
        '${label.padRight(28)} '
        '${pyCov.toStringAsFixed(2).padLeft(6)}   '
        '${dart.coveragePercent.toStringAsFixed(2).padLeft(6)}   '
        '${diff.toStringAsFixed(2).padLeft(8)}  '
        '${(py['detection_method'] as String).padRight(18)} '
        '${dart.detectionMethod}',
      );
      if (diff > maxDiffPp) {
        failures.add('$label: py=${pyCov.toStringAsFixed(2)}%, dart=${dart.coveragePercent.toStringAsFixed(2)}%, diff=${diff.toStringAsFixed(2)} pp');
      }
    }

    expect(failures, isEmpty, reason: 'Exceeded $maxDiffPp pp diff:\n${failures.join('\n')}');
  });

  test('Dart vs Python error parity', () async {
    const analyzer = OpenCvCoverageAnalyzer(saveOverlay: false);
    final cases = <(String, String, AppErrorKind)>[
      ('missing.png', '${tempDir.path}/missing.png', AppErrorKind.unreadableFile),
      ('err_dark.png', '${tempDir.path}/err_dark.png', AppErrorKind.tooDark),
      ('err_blurry.png', '${tempDir.path}/err_blurry.png', AppErrorKind.tooBlurry),
      ('err_no_paper.png', '${tempDir.path}/err_no_paper.png', AppErrorKind.paperNotFound),
      ('err_too_small.png', '${tempDir.path}/err_too_small.png', AppErrorKind.paperTooSmall),
    ];

    for (final (label, path, expectedKind) in cases) {
      final py = _runPythonAnalyze(path);
      expect(py['ok'], isFalse, reason: '$label should fail in Python');

      AnalysisException? caught;
      try {
        await analyzer.analyze(path);
      } on AnalysisException catch (exc) {
        caught = exc;
      }
      expect(caught, isNotNull, reason: '$label should fail in Dart');
      expect(caught!.kind, expectedKind, reason: '$label error kind mismatch');
      print('[ERROR PARITY] $label -> py=${py['error_type']} | dart=${caught.kind}');
    }
  });

  test('EXIF-rotated phone JPEGs match Python', () async {
    const analyzer = OpenCvCoverageAnalyzer(saveOverlay: false);
    for (final orientation in <int>[3, 6, 8]) {
      final path = '${tempDir.path}/exif_orient_$orientation.jpg';
      final py = _runPythonAnalyze(path);
      final dart = await analyzer.analyze(path);
      final pyCov = (py['coverage_percent'] as num).toDouble();
      final diff = (dart.coveragePercent - pyCov).abs();
      print(
        '[EXIF $orientation] py=${pyCov.toStringAsFixed(2)}% '
        '(${py['warped_w']}x${py['warped_h']}) | '
        'dart=${dart.coveragePercent.toStringAsFixed(2)}% '
        '(${dart.warpedWidth}x${dart.warpedHeight}) | diff=${diff.toStringAsFixed(2)} pp',
      );
      expect(diff, lessThanOrEqualTo(maxDiffPp));
      expect(dart.warpedWidth, py['warped_w']);
      expect(dart.warpedHeight, py['warped_h']);
    }
  });

  test('50+ megapixel sharp photo (8160x6144) completes without crashing', () async {
    final path = '${tempDir.path}/stress_50mp.jpg';
    final fileSizeMb = File(path).lengthSync() / (1024 * 1024);

    // 1) Default detection mode (measure Dart time and memory, compare to Python).
    final rssBeforeMb = ProcessInfo.currentRss / (1024 * 1024);
    final peakBeforeMb = ProcessInfo.maxRss / (1024 * 1024);
    final swDart = Stopwatch()..start();
    final dartRes = await const OpenCvCoverageAnalyzer(saveOverlay: true).analyze(path);
    swDart.stop();
    final rssAfterMb = ProcessInfo.currentRss / (1024 * 1024);
    final peakAfterMb = ProcessInfo.maxRss / (1024 * 1024);

    if (dartRes.overlayImagePath != null && File(dartRes.overlayImagePath!).existsSync()) {
      File(dartRes.overlayImagePath!).deleteSync();
    }

    final pyRes = _runPythonAnalyze(path);
    final pyCov = pyRes['ok'] == true ? (pyRes['coverage_percent'] as num).toDouble() : double.nan;
    final diff = pyCov.isNaN ? double.nan : (dartRes.coveragePercent - pyCov).abs();

    print(
      '[50MP SHARP] file=${fileSizeMb.toStringAsFixed(1)} MB  '
      'py=${pyRes['ok'] == true ? '${pyCov.toStringAsFixed(2)}%' : 'err:${pyRes['error_type']}'}  '
      'dart=${dartRes.coveragePercent.toStringAsFixed(2)}%  '
      'diff=${diff.isNaN ? 'n/a' : '${diff.toStringAsFixed(2)} pp'}  '
      'warped=${dartRes.warpedWidth}x${dartRes.warpedHeight}  '
      'dart_elapsed=${swDart.elapsedMilliseconds} ms  '
      'rss_before=${rssBeforeMb.toStringAsFixed(1)} MB  '
      'rss_after=${rssAfterMb.toStringAsFixed(1)} MB  '
      'peak_before=${peakBeforeMb.toStringAsFixed(1)} MB  '
      'peak_after=${peakAfterMb.toStringAsFixed(1)} MB',
    );
    expect(dartRes.isDemoData, isFalse);
    if (!diff.isNaN) {
      expect(diff, lessThanOrEqualTo(maxDiffPp));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
