# Spray Coverage Checker — Mobile App (Phase 2, Step 2)

An offline Android Flutter app designed for farmers to photograph yellow water-sensitive paper (WSP) outdoors in bright sunlight and measure spray coverage directly on the device using **OpenCV (`opencv_dart` / `dartcv4`)**.

> **Current status (Phase 2, Step 3):** Real offline OpenCV engine (`OpenCvCoverageAnalyzer` inside `Isolate.run`) + persistent offline **Test History** (`history.json` + copied images in `app_flutter/spray_history/`). Demo banner and demo warnings are hidden on real results.
> **Important:** Accuracy on **real** water-sensitive paper photos has **not** yet been validated.

---

## Architecture

```text
mobile/
├── android/app/src/main/AndroidManifest.xml  # No CAMERA, INTERNET, or storage permissions
├── lib/
│   ├── main.dart                      # Wires OpenCvCoverageAnalyzer (offline, background isolate)
│   ├── l10n/app_strings.dart          # ALL user-facing text (Tamil/Telugu-ready)
│   ├── theme/app_theme.dart           # High-contrast sunlight theme, >= 48 dp targets
│   ├── models/
│   │   ├── analysis_result.dart       # Mirrors Python src/spray_coverage/models.py
│   │   └── analysis_exception.dart    # Same error types as Python
│   ├── services/
│   │   ├── coverage_analyzer.dart     # Abstract CoverageAnalyzer interface
│   │   ├── opencv_coverage_analyzer.dart # Real pipeline inside Isolate.run()
│   │   ├── cv_config.dart             # Exact mirror of Python config.py thresholds
│   │   ├── cv_quality.dart            # Brightness, blur & normalized paper blur
│   │   ├── cv_paper_detector.dart     # 4-proposal quad detector, warp & 2% trim
│   │   ├── cv_lighting.dart           # LAB L-channel normalization + CLAHE + optional WB
│   │   ├── cv_segmentation.dart       # LAB b <= 138 + HSV guard (morph OFF by default)
│   │   ├── cv_coverage.dart           # stained / total * 100
│   │   ├── cv_visualize.dart          # Side-by-side highlighted overlay PNG
│   │   ├── fake_coverage_analyzer.dart# Kept ONLY for widget tests
│   │   └── image_selection_service.dart # image_picker wrapper (no resize/compress + retrieveLostData)
│   ├── widgets/                       # BigActionButton, DemoBanner, ErrorStateView, LoadingOverlay
│   └── screens/                       # Home, How to Use, Preview, Result (pinch-to-zoom overlay), History
└── test/
    ├── fakes/test_doubles.dart        # Mock selector & flaky analyzer
    ├── widget_test.dart               # UI, navigation, real/demo result & error tests
    └── opencv_parity_test.dart        # Dart-vs-Python parity, EXIF rotation & 50+ MP test
```

### Key Design Choices
- **Minimal OpenCV modules:** `pubspec.yaml` configures `dartcv4` hooks to include only `core`, `imgcodecs`, and `imgproc`.
- **Off the UI thread safely:** Native OpenCV `cv.Mat` pointers never cross isolates; `Isolate.run` receives plain file paths/config, disposes every `Mat`, saves the overlay PNG, and returns a plain `AnalysisResult`.
- **No `CAMERA` permission, no `INTERNET`, no resizing/compression:** Uses Android's system camera intent and Photo Picker with full-resolution images preserved.
- **Persistent offline History (`history.json`):** Stores relative image filenames (`images/<id>_orig.<ext>`, `images/<id>_overlay.png`), app version (`1.0.0+1`), and optional test labels inside `getApplicationDocumentsDirectory()/spray_history/` — excluded from Android cloud backup via `backup_rules.xml` and `data_extraction_rules.xml`. Corrupt `history.json` is backed up before anything new is written. Mutating operations are serialized via an async queue to avoid lost writes.

---

## Build Note (Windows `python3.exe` Stub)

If CMake fails inside `OpenCVDetectPython.cmake` due to a broken `python3.exe` stub at `C:\Users\kavet\AppData\Local\Python\bin\python3.exe`, run the build/test command with that folder removed from your **session-local** `PATH`:

```powershell
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -and ($_ -notmatch 'AppData\\Local\\Python\\bin') }) -join ';'
flutter test -r expanded
flutter build apk --debug
```

*(Subsequent builds reuse the cached OpenCV build and are much faster.)*

---

## Commands

Run from `d:\Projects\spray-coverage-checker\mobile`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

---

## Run on Your Android Phone

1. Enable **Developer options** on your phone: **Settings → About phone → tap "Build number" 7 times**.
2. Enable **USB debugging**: **Settings → System → Developer options → USB debugging**.
3. Connect the phone to your PC with a USB data cable and tap **Allow** on the USB debugging prompt.
4. Check that Flutter sees the device:
   ```powershell
   flutter devices
   ```
5. Run the app:
   ```powershell
   cd d:\Projects\spray-coverage-checker\mobile
   flutter run
   ```
6. **Optional — install the debug APK directly:**
   ```powershell
   flutter build apk --debug
   ```
   Then copy `build\app\outputs\flutter-apk\app-debug.apk` to your phone and install it (or install over USB with `flutter install`).
