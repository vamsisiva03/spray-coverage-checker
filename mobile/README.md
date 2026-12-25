# Spray Coverage Checker — Mobile App (Phase 2, Step 1)

An offline Android Flutter app designed for farmers to photograph yellow water-sensitive paper (WSP) outdoors in bright sunlight and check spray coverage.

> **Current status (Phase 2, Step 1):** UI, navigation, and full-resolution image selection **only**. Analysis currently uses `FakeCoverageAnalyzer`, so the Result screen displays a prominent **`DEMO DATA - not a real measurement`** banner. Real on-device analysis will be connected in a later step.

---

## Architecture

```text
mobile/
├── android/app/src/main/AndroidManifest.xml  # No CAMERA, INTERNET, or storage permissions
├── lib/
│   ├── main.dart                      # App entry & dependency injection
│   ├── l10n/
│   │   └── app_strings.dart           # ALL user-facing text (Tamil/Telugu-ready)
│   ├── theme/
│   │   └── app_theme.dart             # High-contrast sunlight theme, >= 48 dp targets
│   ├── models/
│   │   ├── analysis_result.dart       # Mirrors Python src/spray_coverage/models.py
│   │   └── analysis_exception.dart    # Clear error types for picker & analyzer
│   ├── services/
│   │   ├── coverage_analyzer.dart     # Abstract CoverageAnalyzer interface
│   │   ├── fake_coverage_analyzer.dart# Demo placeholder implementation
│   │   └── image_selection_service.dart # image_picker wrapper (no resize/compress + retrieveLostData)
│   ├── widgets/
│   │   ├── big_action_button.dart     # Large 60 dp outdoor button
│   │   ├── demo_banner.dart           # "DEMO DATA - not a real measurement" banner
│   │   ├── error_state_view.dart      # Friendly error card + Retry button
│   │   └── loading_overlay.dart       # Analysis progress indicator
│   └── screens/
│       ├── home_screen.dart           # Title, tagline, Take Photo / Gallery / History / How to Use
│       ├── how_to_use_screen.dart     # 5 short numbered outdoor steps
│       ├── preview_screen.dart        # Pinch-to-zoom preview + Analyze / Retake
│       ├── result_screen.dart         # Large %, stain overlay area, warnings, New Test
│       └── history_screen.dart        # Empty state message only for now
└── test/
    ├── fakes/test_doubles.dart        # Mock image selector & flaky analyzer
    └── widget_test.dart               # Navigation, demo result, error/retry, lost-data tests
```

### Key Design Choices
- **No `CAMERA` permission declared:** `image_picker` delegates camera capture to the Android system camera app via intent, so declaring `CAMERA` would trigger an unnecessary runtime permission prompt. Gallery selection uses the Android Photo Picker (no storage permission required).
- **No resizing or compression:** `pickImage(source: ...)` leaves `maxWidth`, `maxHeight`, and `imageQuality` unset so tiny spray droplets are preserved in full resolution.
- **Process-death recovery:** On Android, `HomeScreen` calls `retrieveLostData()` at startup in case the OS closed the app while the camera was open.
- **Offline by design:** No `INTERNET` permission in the main manifest, no login, no analytics, no heavy libraries.
- **Localization-ready:** All visible text lives in `lib/l10n/app_strings.dart` so Tamil and Telugu ARB files can replace it later.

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
