# Project Log — Spray Coverage Checker

## Phase 1: Python + OpenCV Measurement Engine Prototype

### What Was Built
- Central immutable configuration (`src/spray_coverage/config.py`) containing all thresholds, color bounds, kernel sizes, and visualization styling.
- Clear error hierarchy (`src/spray_coverage/errors.py`): `ImageLoadError`, `ImageQualityError` (`too_dark`, `too_blurry`, `paper_too_dark`), `PaperNotFoundError`, and `PaperTooSmallError`.
- Image quality checks (`src/spray_coverage/quality.py`): global + paper brightness gates, and full-scene Laplacian variance blur check.
- Multi-proposal paper detector (`src/spray_coverage/paper_detector.py`): yellow+blue HSV, yellow-only HSV, blue-only HSV, and multi-channel LAB Canny edge proposals; geometric + WSP color + border contrast validation; pre-warp minimum pixel check; 4-point perspective warp + 2% border trim.
- Lighting normalization (`src/spray_coverage/lighting.py`): LAB `L`-channel illumination division + mild CLAHE (preserving `a` and `b`), plus optional neutral reference-card white balance (`apply_reference_white_balance`).
- Segmentation (`src/spray_coverage/segmentation.py`): LAB `b` channel threshold (`b <= 138`) combined with an HSV blue hue/saturation guard (`H` in `[80, 148]`, `S >= 35`, `V >= 12`), with configurable morphological opening.
- Coverage calculation (`src/spray_coverage/coverage.py`) and side-by-side overlay visualization (`src/spray_coverage/visualize.py`).
- CLI (`analyze.py`) saving to `outputs/` by default (`--output` override, `--no-morph`, `--ref-card`).
- Batch runner (`run_real_images.py`) and `tests/real_images/` directory.
- Synthetic generator (`tests/generate_synthetic.py`) computing exact ground truth directly from each generated binary stain mask, plus `tests/test_pipeline.py` with a fixed `<= 2.0 pp` absolute error target.

### Key Engineering Decisions
1. **LAB `b` channel + HSV guard instead of HSV alone or relative-to-median `b`:**
   - LAB `b` directly matches the yellow-to-blue axis of water-sensitive paper.
   - Avoiding a paper-median-based threshold keeps **near-100%** blue coverage accurate (where the median pixel is blue, not yellow) while still scoring **0.00%** on spotless cards.
   - The HSV guard blocks neutral dark-grey shadows from triggering false positives.
2. **Blur measured on the full scene, not strictly inside the paper:**
   - A clean 0% yellow card has almost no internal texture; checking Laplacian variance only on the inside would falsely reject sharp blank cards.
3. **Paper pixel-count check done *before* perspective warping:**
   - Warping upscales tiny ROIs to 800 px long side, which would otherwise hide low-resolution captures.
4. **No grey-world auto white balance:**
   - Because WSP is intentionally dominated by yellow and blue, grey-world would wrongly try to turn yellow paper neutral grey. A neutral reference card is recommended instead.
5. **Fixed 2.0 pp test target without per-image tuning:**
   - The failing tiny-droplets test is intentionally kept failing so the limitation stays visible.

### Actual Test Results — Before vs. After (2026-12-25)
Command: `pytest -v -s tests/test_pipeline.py` (Python 3.10.11, OpenCV 4.12.0, NumPy 2.2.6, pytest 9.2.0)

**Before** (`warp_max_side_px=800`, `enable_morph_cleanup=True`, no paper-region blur check): `20 passed, 1 failed` (9.29s).
**After** (`preserve_source_resolution=True`, `enable_morph_cleanup=False`, normalized paper-region blur check `min_paper_blur_ratio=0.03`): `26 passed, 3 failed` (7.11s).

*(Target `<= 2.00 pp` was NOT loosened and no test was removed. The 3 failures are strictly the 1–2 px micro-droplet cases.)*

| Test Case | True (%) | Before (%) | Before Err (pp) | After (%) | After Err (pp) | After Status |
|---|---:|---:|---:|---:|---:|---|
| `clean_0pct` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | PASS |
| `very_low_1pct` | 1.18 | 1.21 | 0.03 | 1.21 | 0.03 | PASS |
| `light_5pct` | 5.21 | 5.29 | 0.08 | 5.30 | 0.09 | PASS |
| `medium_25pct` | 25.10 | 25.60 | 0.50 | 26.15 | 1.04 | PASS |
| `heavy_60pct` | 60.03 | 59.88 | 0.15 | 60.75 | 0.72 | PASS |
| `near_100pct` | 96.96 | 96.61 | 0.34 | 96.71 | 0.24 | PASS |
| `tilted_25pct` | 25.07 | 24.39 | 0.68 | 24.43 | 0.64 | PASS |
| `shadow_25pct` | 25.06 | 25.53 | 0.47 | 25.56 | 0.49 | PASS |
| `warm_cast_no_wb` | 25.10 | 23.43 | 1.67 | 23.29 | 1.81 | PASS |
| `cool_cast_no_wb` | 25.05 | 25.68 | 0.63 | 25.52 | 0.48 | PASS |
| `warm_cast_with_wb` | 25.33 | 25.58 | 0.26 | 25.61 | 0.29 | PASS |
| `cool_cast_with_wb` | 25.33 | 25.76 | 0.44 | 26.27 | 0.94 | PASS |
| `clean_0pct_blur_check` *(new)* | 0.00 | — | — | 0.00 | 0.00 | PASS (`paper_blur_score=None`) |
| `tiny_droplets` (default) | 8.00 | 1.52 | 6.48 | 3.56 | 4.44 | **FAIL** |
| `tiny_droplets` (`with_morph`) | 8.00 | 1.52 | 6.48 | 1.06 | 6.94 | *(lost 2.51 pp to morph)* |
| `tiny_droplets` (`old_warp_800`, no morph) | 8.00 | 3.42 | 4.58 | 3.42 | 4.58 | *(src_res gained +0.14 pp)* |
| `diameter_1px` *(new)* | 8.00 | — | — | 1.17 | 6.83 | **FAIL** |
| `diameter_2px` *(new)* | 8.00 | — | — | 5.30 | 2.70 | **FAIL** |
| `diameter_3px` *(new)* | 8.00 | — | — | 7.22 | 0.78 | PASS *(smallest passing)* |
| `diameter_4px` *(new)* | 8.00 | — | — | 7.94 | 0.07 | PASS |
| `diameter_6px` *(new)* | 8.01 | — | — | 8.09 | 0.08 | PASS |
| `diameter_8px` *(new)* | 8.01 | — | — | 8.26 | 0.24 | PASS |
| `blurred_paper_sharp_bg` *(new)* | — | — | — | rejected | — | PASS (`0.0014 < 0.0300`) |
| `bg_blue` (`edges`) | 25.02 | 24.56 | 0.47 | 24.81 | 0.22 | PASS |
| `bg_yellow` (`edges`) | 25.02 | 24.56 | 0.47 | 24.57 | 0.46 | PASS |
| `bg_cluttered` (`edges`) | 25.02 | 24.02 | 1.00 | 24.06 | 0.96 | PASS |
| Error / save tests (6 tests) | — | — | — | — | — | PASS |

**High-res downscaling check (`1200×800` card, `8.00%` true coverage):**
- `d = 2 px`: `src_res` = `4.88%` (`3.12 pp` err) vs `old_800` = `4.33%` (`3.67 pp` err) — saved `0.55 pp`.
- `d = 3 px`: `src_res` = `6.52%` (`1.48 pp` err, PASS) vs `old_800` = `5.77%` (`2.23 pp` err, FAIL) — saved `0.75 pp`.

**Trade-off observed when turning morphological cleanup OFF:**
- Greatly improved tiny-droplet retention (`+2.51 pp` at source resolution), while slightly raising anti-aliased edge-fringe detection on dense cards (`medium_25pct`: `0.50 -> 1.04 pp`, `heavy_60pct`: `0.15 -> 0.72 pp`), still well within `<= 2.00 pp`.

### Iteration 2 Decisions
1. **Preserve source resolution on perspective warp (`preserve_source_resolution = True`):** Prevents downscaling high-res phone photos and avoids unnecessary upscaling blur on smaller synthetic cards.
2. **Default `enable_morph_cleanup = False`:** Confirmed morphological opening removes `2.51 pp` of genuine tiny droplets at native resolution. Retained behind `--morph` for noisy real photos if needed.
3. **Normalized paper-region blur check (`Laplacian.var() / gray.var() >= 0.03`):** First tried raw `Laplacian.var() >= 45.0` inside the paper crop, which falsely rejected sharp `very_low_1pct` (`31.76 < 45.0`) because 99% flat yellow diluted the average. Normalizing by grayscale variance kept sharp 1%–97% cards in `[0.0889, 0.2685]` while blurred cards dropped to `[0.0014, 0.0040]`. Cards with `std < 12.0` (clean 0% yellow paper) skip the check so sharp blank cards are never rejected.

### Real-Paper Validation Prep (No Further Synthetic Tuning)
- Added `min_recommended_long_side_px: float = 1500.0` to `PaperDetectionConfig` (`src/spray_coverage/config.py`). The engine now records `paper_max_side_px` and emits a **warning** (not a rejection) whenever the detected paper's long side is under `1500 px`.
- Upgraded `run_real_images.py` to save:
  - each binary stain mask to `<output-dir>/masks/<stem>_mask.png`
  - each annotated overlay to `<output-dir>/<stem>_result.png`
  - a full CSV report (`<output-dir>/results.csv`) with filename, status, coverage %, image/paper/warped resolutions, global & paper blur scores, detection method, paths, errors, and warnings.
- Added `compare_reference.py` to compare `results.csv` against a user-supplied reference CSV (`filename`, `reference_coverage_percent`, `lighting_condition`), reporting per-image error and per-lighting-condition bias, MAE, RMSE, and max absolute error.
- Added header-only template `tests/real_images/reference_template.csv` (no invented reference values).

### Honest Limitations
- **Real-paper accuracy is NOT validated yet.** All numbers above are synthetic.
- **Tiny droplets (1–2 px):** Still fail the `<= 2.00 pp` target (`1 px`: `6.83 pp`, `2 px`: `2.70 pp`, mixed 1–2 px `tiny_droplets`: `4.44 pp`). Smallest exact droplet diameter meeting `<= 2.00 pp` is **3 px** (`0.78 pp` error). Sub-pixel corner detection plus `INTER_LINEAR` perspective warping blends 1–2 px blue dots into surrounding yellow pixels.
- **Uncontrolled lighting casts:** Without a neutral reference card, warm casts drift downward (`-1.81 pp` without morph) and stronger casts will exceed `2.00 pp`.
- **Untested real-world factors:** Glossy glare, wet/freshly drying stains, light-blue partial halos, folded/bent cards, motion blur patterns, JPEG compression artifacts, and identical-luminance same-color backgrounds.

### Next Steps (Before / During Phase 2)
1. Collect 20–50 real WSP photos across lighting conditions (sun, shade, cloudy, indoor), spray levels, and backgrounds into `tests/real_images/`.
2. Run `python run_real_images.py`, visually inspect overlays in `outputs/real_images/`, and measure against an independent reference (e.g., flatbed scanner or DepositScan/ImageJ).
3. Improve micro-droplet preservation: evaluate higher warp resolution (`warp_max_side_px`), `INTER_CUBIC`/area-aware resampling, and adaptive/smaller noise filtering (e.g., connected-component area checks or optional morph-off mode for high-res photos).
4. Add automatic neutral reference card detection (e.g., QR/gray-card template) for field photos.
5. Evaluate glare detection (saturated white specular patches inside the paper) and curved/folded paper warning.
6. Port the calibrated pipeline to Phase 2 (Flutter mobile app via OpenCV FFI / platform channel or server endpoint).

---

## Phase 2, Step 1: Flutter Android App Shell (`mobile/`)

*(No Python code or Phase 1 tests were modified.)*

### What Was Built
- Generated `mobile/` with `flutter create --platforms=android --org com.spraycoverage --project-name spray_coverage_checker` (`Flutter 3.50.4`, `Dart 3.14.4`).
- Added `image_picker: ^1.2.4` (no state-management libraries, no network/auth/analytics libraries).
- Kept `mobile/android/app/src/main/AndroidManifest.xml` minimal: **no `CAMERA` permission**, **no `INTERNET` permission**, and **no storage/media permissions** (`image_picker` uses the system camera intent and Android Photo Picker).
- Implemented architecture:
  - `lib/l10n/app_strings.dart` — all user-facing text in one place (ready for Tamil and Telugu localization later).
  - `lib/theme/app_theme.dart` — high-contrast outdoor theme (`>= 48 dp` touch targets, `60 dp` primary buttons).
  - `lib/models/analysis_result.dart` & `analysis_exception.dart` — mirrors Python `src/spray_coverage/models.py` plus `isDemoData`.
  - `lib/services/coverage_analyzer.dart`, `fake_coverage_analyzer.dart` (demo placeholder only), and `image_selection_service.dart` (full-resolution `pickImage` with no resize/compression, `retrieveLostData()` recovery on Android, friendly error mapping).
  - `lib/widgets/` — `big_action_button.dart`, `demo_banner.dart`, `error_state_view.dart`, `loading_overlay.dart`.
  - `lib/screens/` — `home_screen.dart`, `how_to_use_screen.dart`, `preview_screen.dart` (pinch-to-zoom `InteractiveViewer`, Analyze/Retake, loading overlay, inline error + Retry), `result_screen.dart` (large coverage %, highlighted-image area, warnings, `"New Test"`, prominent **`DEMO DATA - not a real measurement`** banner), `history_screen.dart` (empty state).
  - `test/fakes/test_doubles.dart` & `test/widget_test.dart` — 7 widget tests.
  - `mobile/README.md` — setup, architecture, and Android phone run steps.

### Build Issues Encountered & Fixed
1. `flutter analyze` flagged 12 deprecation infos for `package:flutter/material.dart` (Flutter 3.50.4 template already includes `material_ui: ^1.1.0`). Switched imports to `package:material_ui/material_ui.dart`.
2. Initial `flutter build apk --debug` failed because the new Android CLI wrapper split Gradle's `ndk;28.2.13676358` argument at the semicolon. Installed `ndk/28.2.13676358` directly via `android.exe sdk install --sdk="C:\Users\kavet\AppData\Local\Android\sdk" ndk/28.2.13676358`.
3. Retry failed in `:image_picker_android:compileDebugKotlin` with Kotlin's Windows cross-drive incremental cache error (pub cache on `C:`, project build folder on `D:`). Added `kotlin.incremental=false` in `mobile/android/gradle.properties`.

### Actual Verification Output (2026-12-25)
- `flutter analyze`: **`No issues found! (ran in 13.3s)`**
- `flutter test`: **`00:03 +7: All tests passed!`**
- `flutter build apk --debug`: **`Running Gradle task 'assembleDebug'... 79.1s`** / **`√ Built build\app\outputs\flutter-apk\app-debug.apk`**

### Not Yet Tested
- Real camera capture, Android Photo Picker, permission denials, and Android OS process-death (`retrieveLostData()`) on a physical Android phone.
- Real on-device image analysis (Result screen currently shows demo placeholder data from `FakeCoverageAnalyzer`).
- Screen readability outdoors in direct sunlight on an actual phone.
- History persistence, Tamil/Telugu translations, and release-signed APK builds.

---

## Phase 2, Step 2: Real Offline OpenCV Engine in Flutter (`opencv_dart` / `dartcv4`)

*(No Python code or Phase 1 tests were modified.)*

### What Was Built
- Installed Android SDK `cmake/3.31.6` via `android.exe sdk install`.
- Added `opencv_dart: ^2.3.3` (`dartcv4: 2.3.3`, requires Dart `>= 3.10`, Flutter `>= 3.38` — compatible with Flutter `3.50.4` / Dart `3.14.4`).
- Configured `hooks.user_defines.dartcv4.include_modules: [imgcodecs, imgproc]` in `mobile/pubspec.yaml` (`core` is always included) — verified in CMake logs: `To be built: core imgcodecs imgproc`.
- Ported all modules from `src/spray_coverage/` into `mobile/lib/services/` with identical thresholds, logic, warnings, and error messages:
  - `cv_config.dart`, `cv_quality.dart`, `cv_paper_detector.dart`, `cv_lighting.dart`, `cv_segmentation.dart`, `cv_coverage.dart`, `cv_visualize.dart`, and `opencv_coverage_analyzer.dart`.
- Runs the entire pipeline inside `Isolate.run(...)` so native OpenCV never blocks the UI thread and no native `cv.Mat` pointers cross isolates. Every `Mat` / `Vec*` is disposed explicitly.
- Updated `mobile/lib/main.dart` to use `OpenCvCoverageAnalyzer` (kept `FakeCoverageAnalyzer` only for widget tests).
- Updated `mobile/lib/screens/result_screen.dart` to hide `DemoBanner` and demo wording on real results (`isDemoData == false`), show `"Stained pixels"`, display coverage to 2 decimal places, and render the real side-by-side overlay PNG with pinch-to-zoom (`InteractiveViewer`).
- Added `mobile/test/opencv_parity_test.dart` (Dart vs. Python parity, error parity, EXIF rotation tags 3/6/8, and 50.1 MP stress test) and a widget test confirming real results hide demo labels.

### Actual Verification Output (2026-12-25)
- `flutter analyze`: **`No issues found! (ran in 17.6s)`**
- `flutter test -r expanded`: **`05:45 +12: All tests passed!`**
  - **Dart vs. Python parity (target `<= 0.5 pp`):**
    - `clean_0pct.png`: py `0.00%`, dart `0.00%`, diff `0.00 pp` (`edges`)
    - `very_low_1pct.png`: py `0.98%`, dart `0.98%`, diff `0.00 pp` (`edges`)
    - `tiny_droplets.png`: py `3.63%`, dart `3.63%`, diff `0.00 pp` (`edges`)
    - `medium_25pct_tilted.png`: py `25.34%`, dart `25.34%`, diff `0.00 pp` (`edges`)
    - `shadow_25pct.png`: py `25.42%`, dart `25.42%`, diff `0.00 pp` (`edges`)
    - `warm_cast_25pct.png`: py `23.36%`, dart `23.36%`, diff `0.00 pp` (`edges`)
    - `cool_cast_25pct.png`: py `25.49%`, dart `25.49%`, diff `0.00 pp` (`edges`)
    - `heavy_60pct.png`: py `60.58%`, dart `60.58%`, diff `0.00 pp` (`edges`)
    - `near_100pct.png`: py `96.67%`, dart `96.66%`, diff `0.00 pp` *(rounded from ~0.005–0.01 pp)* (`edges`)
    - `full_frame_25pct.png`: py `25.33%`, dart `25.33%`, diff `0.00 pp` (`full_frame`)
  - **Error parity:** `missing.png`, `err_dark.png`, `err_blurry.png`, `err_no_paper.png`, `err_too_small.png` all matched Python error types 5/5.
  - **EXIF rotation parity (JPEG orientations 3, 6, 8):**
    - Orientation 3 (180°): py `24.70% (682×418)`, dart `24.70% (682×418)`, diff `0.00 pp`
    - Orientation 6 (90° CW): py `24.70% (418×682)`, dart `24.70% (418×682)`, diff `0.00 pp`
    - Orientation 8 (270° CW): py `24.70% (418×682)`, dart `24.70% (418×682)`, diff `0.00 pp`
  - **50.1 MP stress test (`8160×6144`, 9.7 MB JPEG, sharp card `6200×4200`):**
    - Did not crash. `py=25.29%`, `dart=25.29%`, `diff=0.00 pp`, `warped=5948×4028`.
    - `dart_elapsed=161,287 ms` (~2 min 41 s on desktop CPU).
    - `rss_before=156.0 MB`, `rss_after=169.9 MB` (good cleanup / no large leak).
    - `peak_before=168.6 MB`, **`peak_after=1175.5 MB` (~1.18 GB peak RAM)**.
    - *(No size limit was added; awaiting decision before optimizing illumination blur or setting a resolution cap.)*
- `flutter build apk --debug`: **`Running Gradle task 'assembleDebug'... 821.8s`** / **`√ Built build\app\outputs\flutter-apk\app-debug.apk`**

### Build Note Encountered
- Both Windows and Android CMake builds hit a broken stub `C:\Users\kavet\AppData\Local\Python\bin\python3.exe` (empty version string) inside `OpenCVDetectPython.cmake`. Removing that folder from the command-local `PATH` (and stopping the cached Gradle daemon) fixed the Android build cleanly without changing the user's system `PATH`.
- Note: `opencv_dart` / `dartcv4` requires internet on the first build to fetch OpenCV source via CMake `FetchContent`. Runtime analysis inside the app is 100% offline.

### Pending Decisions / Not Yet Tested
- **50 MP performance/memory:** Real 50 MP photos took **161 s** and peaked at **1.18 GB RAM** (driven largely by `GaussianBlur` with `sigma = 0.10 × 6200 = 620` over 24M float32 pixels). Ask before adding a size limit or computing the smooth illumination map at reduced resolution.
- Real camera capture, Photo Picker, overlay display, and `Isolate.run` performance/OOM behavior on a physical Android phone.
- Accuracy on real water-sensitive paper photos (still unvalidated).

---

## Option 1 Optimization: Downscaled Illumination Blur Map (256 px Long Side)

Applied symmetrically to both **Python** (`src/spray_coverage/config.py`, `src/spray_coverage/lighting.py`) and **Dart** (`mobile/lib/services/cv_config.dart`, `mobile/lib/services/cv_lighting.dart`). Only the smooth `L`-channel illumination blur map is computed on a downscaled copy (`illumination_blur_max_dim = 256`, `small_sigma = max(1.0, sigma * scale)`) and resized back with `INTER_LINEAR`. Paper detection, perspective warp, lighting division, CLAHE, and stain segmentation remain at **full source resolution**.

### Actual Before vs. After Results (2026-12-25)

**Python `pytest -v -s`:** `29 passed, 3 failed` (`12.25s`, unchanged — same 3 known 1–2 px micro-droplet failures). Every single measured coverage % stayed identical to `0.00 pp`.

**Flutter `flutter test -r expanded`:** **`00:58 +12: All tests passed!`** (down from `05:45`).

| Image | Py Before (%) | Py After (%) | Dart Before (%) | Dart After (%) | Py–Dart Diff (pp) |
|---|---:|---:|---:|---:|---:|
| `clean_0pct.png` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `very_low_1pct.png` | 0.98 | 0.98 | 0.98 | 0.98 | 0.00 |
| `tiny_droplets.png` | 3.63 | 3.63 | 3.63 | 3.63 | 0.00 |
| `medium_25pct_tilted.png` | 25.34 | 25.34 | 25.34 | 25.34 | 0.00 |
| `shadow_25pct.png` | 25.42 | 25.42 | 25.42 | 25.42 | 0.00 |
| `warm_cast_25pct.png` | 23.36 | 23.36 | 23.36 | 23.36 | 0.00 |
| `cool_cast_25pct.png` | 25.49 | 25.49 | 25.49 | 25.49 | 0.00 |
| `heavy_60pct.png` | 60.58 | 60.58 | 60.58 | 60.58 | 0.00 |
| `near_100pct.png` | 96.67 | 96.67 | 96.66 | 96.66 | 0.00* |
| `full_frame_25pct.png` | 25.33 | 25.33 | 25.33 | 25.33 | 0.00 |
| `EXIF 3` (`682×418`) | 24.70 | 24.70 | 24.70 | 24.70 | 0.00 |
| `EXIF 6` (`418×682`) | 24.70 | 24.70 | 24.70 | 24.70 | 0.00 |
| `EXIF 8` (`418×682`) | 24.70 | 24.71 | 24.70 | 24.70 | 0.00* |
| `50.1 MP` (`8160×6144`) | 25.29 | 25.29 | 25.29 | 25.29 | 0.00 |

*(\*Rounded to 2 dp; unrounded diff `<= 0.01 pp`, well under the `0.50 pp` parity target.)*

**50.1 MP Performance & Memory (`8160×6144`, card `6200×4200`, warped `5948×4028`):**
- **Elapsed time (Dart):** `161,287 ms` (~2 min 41 s) → **`10,576 ms` (~10.6 s, 15.2× faster)**
- **Peak memory (`maxRss`):** `1,175.5 MB` → **`1,150.3 MB`** (`-25.2 MB`; note peak RAM is still ~1.15 GB because full-resolution BGR/LAB/HSV/overlay matrices dominate memory for a 50 MP image).
- **RSS after cleanup:** `157.6 MB` → `161.6 MB` (`+4.0 MB` net).

### Release Split-ABI APKs
Command: `flutter build apk --release --split-per-abi` (exit `0`, `974.8s`, after one retry following a transient DNS error to `github.com`):
- `build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` — **19.0 MB**
- `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` — **25.2 MB**
- `build\app\outputs\flutter-apk\app-x86_64-release.apk` — **29.6 MB**
*(Compare to unstripped debug APK: 213.4 MB. Note: release APK is currently debug-signed by Flutter's default template.)*

---

## Open Issue: Purple / Violet & Small Dark-Mixed Stains Missed by HSV Hue Guard (`real1.jpg` Diagnosis, 2026-12-26)

**Status:** **OPEN — No thresholds or engine code changed.** Awaiting full-resolution photos of real water-sensitive paper with reference measurements before making any segmentation change.

### Input Resolution Mismatch
- `tests/real_images/real1.jpg` was **`300 × 300`** (`218,123` bytes; warped `287 × 264` = `75,768` px), **82× smaller** than the Vivo V40 app result (`6,223,342` warped px).
- Python engine on `real1.jpg`: **`5.51%`** (`4,176 / 75,768` px, `method=color_yellow_blue`, `blur=2991.51`, `paper_blur=0.7825`, `max_side=299.0 px`).
- Vivo V40 app result: **`7.88%`** (`490,177 / 6,223,342` px, `method=color_yellow_blue`) — `-2.37 pp` difference due to the different/downscaled image.
- Paper detection was clean (corners `[[12,0], [288,0], [288,299], [12,299]]` excluded white side margins without cropping or distorting paper).
- FFT high-frequency peak/median ratio was `1.49` (no moiré grid detected **in this `300 × 300` file**; cannot rule out moiré in the original 6.2 MP Vivo V40 capture).

### Measured Root Cause (`tools/diagnose_real1.py`, outputs in `outputs/diagnosis/`)
- **Normalized HSV / LAB medians (`n = 30` each group):**
  - Detected spots: `H=143.0 [138, 148]`, `S=255.0 [195, 255]`, `V=80.5 [69, 96]`, `L=37.0 [32, 43]`, `a=166.5 [160, 172]`, `b=96.0 [86, 105]`.
  - Missed spots: `H=156.5 [3, 174]`, `S=221.5 [169, 255]`, `V=66.5 [58, 75]`, `L=36.0 [25, 42]`, `a=159.0 [150, 166]`, `b=115.0 [104, 143]`.
  - Background: `H=30.0 [29, 31]`, `S=190.5 [169, 248]`, `V=253.0 [228, 255]`, `L=245.0 [224, 249]`, `a=108.0 [106, 111]`, `b=211.0 [202, 220]`.
- **Rule rejection breakdown on missed proxy pixels (`n = 22,850` of `27,026` proxy px):**
  - `HSV H outside [80, 148]`: **`100.00%`** (`H < 80`: `77.84%`; `H > 148`: `22.16%`)
  - `LAB b > 138`: **`75.75%`**
  - `HSV S < 35`: `0.00%` | `HSV V < 12`: `0.00%`
  - Combinations: `b + H` = **`75.75%`** (`17,308 px`); `H` alone (`b <= 138`) = **`24.25%`** (`5,542 px`).
- **Lighting normalization effect:** Not the cause (`5.38%` without norm vs. `5.51%` with norm, `+0.13 pp`).
- **Spot size effect (proxy components):** `1–3 px`: `0.0%`, `4–10 px`: `0.0%`, `11–30 px`: `0.3%`, `31–100 px`: `8.3%`, `101–10,000 px`: `23.0%` detected.

### Temporary Threshold Experiments (NOT Applied)
*(Clean 0% synthetics tested: `c0` normal, `c0_sh` shadow, `c0_wm` warm cast, `c0_cl` cool cast.)*

| Rule (Experiment Only) | `real1` Cov % | Proxy Recall % | `real1` BG FP % | `c0` | `c0_sh` | `c0_wm` | `c0_cl` |
|---|---:|---:|---:|---:|---:|---:|---:|
| Baseline (`b<=138, H 80–148, S>=35, V>=12`) | 5.51% | 15.5% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=138, H in [70, 170]` | 10.24% | 28.7% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=138` (no hue guard) | 12.83% | 36.0% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=145` (no hue guard) | 15.02% | 42.1% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=155, H not [15, 45]` | 18.00% | 50.5% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=155` (no hue guard) | 18.97% | 53.2% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=165` (no hue guard) | 24.46% | 68.2% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=175` (no hue guard) | 32.16% | 82.0% | 0.00% | 0.00% | **5.58%** | 0.00% | 0.00% |
| `LAB b<=median_b - 40` | 17.21% | 48.2% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |
| `LAB b<=median_b - 50` | 13.73% | 38.5% | 0.00% | 0.00% | 0.00% | 0.00% | 0.00% |

### Next Action
- Do **not** tune to `real1.jpg` alone (no ground-truth reference coverage % and `300 × 300` resolution mismatch).
- Collect full-resolution real WSP photos with independent reference measurements and lighting metadata, run `run_real_images.py` + `compare_reference.py`, and decide whether to widen/change the hue guard based on multi-image evidence (weighing false-positive risk from brown dirt, rust, debris, and shadows).

---

## Phase 2, Step 3: Offline Test History (`mobile/`)

*(No analysis code, thresholds, or Python files were modified.)*

### What Was Built
- Added `path_provider: ^2.1.7` (chose an atomic `history.json` file + copied images in `getApplicationDocumentsDirectory()/spray_history/` over `sqflite` for simplicity, zero SQLite native build overhead, and easy unit testing behind `HistoryRepository`).
- **`mobile/lib/models/history_entry.dart`** — immutable record storing **relative** image paths (`images/<id>_orig.<ext>`, `images/<id>_overlay.png`), `appVersion` (`1.0.0+1`), `createdAt`, optional `label`, `coveragePercent`, pixel/quality stats, `detectionMethod`, `whiteBalanceApplied`, and `warnings`.
- **`mobile/lib/services/history_repository.dart`** — `HistoryRepository` interface + `FileHistoryRepository`:
  - Serializes all mutations (`saveResult`, `updateLabel`, `deleteEntry`, `deleteAll`) through an async queue so concurrent saves/deletes never lose entries.
  - Idempotent `saveResult(entryId: ...)` prevents duplicate entries on rebuilds; `updateLabel()` edits in place.
  - Corrupt `history.json` is backed up to `history.corrupt.<timestamp>.<n>.json` and throws `HistoryCorruptException` (never silently overwritten).
  - Atomic writes (`history.json.tmp` → rename/copy over `history.json`); partial file cleanup on write failure; missing image files handled safely on read and delete.
- **Android backup exclusion:** Added `mobile/android/app/src/main/res/xml/backup_rules.xml` (API ≤ 30) and `data_extraction_rules.xml` (API 31+), excluding `app_flutter/spray_history/` (`domain="root"`) and `spray_history/` (`domain="file"`), wired in `AndroidManifest.xml`.
- **UI updates:**
  - `preview_screen.dart` — saves real results once after analysis (`!isDemoData`); on storage/write failure still opens `ResultScreen` with a clear non-blocking warning.
  - `result_screen.dart` — optional label card + `_LabelDialog` (quick chips: `Top leaf`, `Middle leaf`, `Bottom leaf` + custom text input), displays `App version`, graceful missing-image placeholder, and optional Delete button when opened from History.
  - `history_screen.dart` — newest-first list with thumbnail, coverage %, optional label, date/time, tap to open full `ResultScreen`, delete one / delete all with confirmation dialogs, and corrupt-file / empty states.
- **Tests:** Added `mobile/test/history_test.dart` (7 repository unit tests + 2 widget tests) and `InMemoryHistoryRepository` in `mobile/test/fakes/test_doubles.dart`.

### Fix Made During Verification
- Fixed `TextEditingController` disposed-during-dialog-animation assertion by extracting `_LabelDialog` as a `StatefulWidget` owning its controller, and cleaned up a double `pumpWidget` inside the low-storage widget test.

### Actual Verification Output (2026-12-26)
- `flutter analyze`: **`No issues found! (ran in 11.2s)`**
- `flutter test -r expanded`:
  - `history_test.dart` + `widget_test.dart`: **`00:02 +17: All tests passed!`**
  - `opencv_parity_test.dart` (prior run, unchanged CV code): **`4/4 passed`** — all parity diffs `0.00 pp` (rounded 2 dp), EXIF 3/6/8 `0.00 pp`, 50.1 MP sharp card `25.29%` vs `25.29%` in **`5,334 ms`** (`peak_after=1197.7 MB`, `rss_after=155.1 MB`).
- `flutter build apk --release --split-per-abi`: **`205.8s`** (exit `0`):
  - `app-armeabi-v7a-release.apk` — **`20.4 MB`**
  - `app-arm64-v8a-release.apk` — **`26.5 MB`**
  - `app-x86_64-release.apk` — **`31.0 MB`**

### Not Yet Tested
- Real-device persistence across app force-close/restart, OS cloud backup exclusion verification, and low-storage conditions on a physical Android phone.

---

## Phase 2, Stage 1: Multiple Languages (`en`, `ta`, `te`, `hi`) — Version `1.1.0+3`

*(No OpenCV analysis code, thresholds, or Python files were modified. Stage 2 Voice Guide has NOT started — awaiting approval.)*

### What Was Built
- Bumped version to **`1.1.0+3`** in both `mobile/pubspec.yaml` and `kAppVersion` (`mobile/lib/models/history_entry.dart`), shown on Home and stored with each history entry.
- Added `flutter_localizations` (SDK), `intl: ^0.20.3`, and `shared_preferences: ^2.5.6`.
- Configured Flutter `gen-l10n` (`mobile/l10n.yaml` + `generate: true`) with 4 ARB files (`app_en.arb`, `app_ta.arb`, `app_te.arb`, `app_hi.arb`, 85 strings each). Non-English files marked `@@x-review-status: NEEDS_NATIVE_REVIEW`.
- Exported all 85 strings to `docs/translations_review.csv` (`tools/export_translations_csv.py`, UTF-8 BOM for Excel) for native-speaker and agriculture-expert review.
- Added `mobile/lib/models/warning_record.dart`, `mobile/lib/l10n/supported_locales.dart`, `mobile/lib/l10n/localized_messages.dart`, and `mobile/lib/services/locale_service.dart` (`SharedPreferencesLocaleService`).
- Added `mobile/lib/screens/language_picker_screen.dart` showing `English`, `தமிழ்`, `తెలుగు`, `हिन्दी` in their own scripts (speaker button hidden until Stage 2). Shown on first launch and accessible anytime via the **Language** button on Home.
- Stored structured `warningRecords` + `labelCode` in `history.json` (backward compatible with old entries; user-typed custom `label` values are NEVER translated).
- Kept `appTitle` in one place (`onGenerateTitle`), formatted numbers/dates per locale via `intl`, added a neutral `estimateDisclaimer` on `ResultScreen`, and removed obsolete `app_strings.dart`.

### Fixes Made During Verification
- Resolved `GlobalMaterialLocalizations` ambiguous import (`material_ui` exports its own) and switched to `GlobalMaterialLocalizations.delegates` (plural) so Material/Widgets delegates cover `en`, `ta`, `te`, `hi` cleanly.
- Added optional `labelCode` parameter to `HistoryRepository.saveResult`.

### Actual Verification Output (2026-12-26)
- `flutter gen-l10n`: exit `0`
- `flutter analyze`: **`No issues found! (ran in 11.7s)`**
- `flutter test -r expanded`:
  - `history_test.dart` + `widget_test.dart` + `l10n_and_warnings_test.dart`: **`00:04 +22: All tests passed!`**
    - ARB key & `{placeholder}` parity across `en`, `ta`, `te`, `hi` passed.
    - Warning parser matched **exact live strings** produced by `OpenCvCoverageAnalyzer` (normal + `fullFrame: true`).
    - First-launch picker (no speaker button) + persistence across restart passed.
    - Legacy history entry warning translation + preset `labelCode` translation + custom user label preserved verbatim passed.
    - Zero overflow on `360×640` with `1.8×` text scale across all 4 languages (`HomeScreen`, `HowToUseScreen`, `ResultScreen`).
  - `opencv_parity_test.dart` *(unchanged CV code, ran in prior full pass)*: **`4/4 passed`** — all parity diffs `0.00 pp` (rounded 2 dp), EXIF 3/6/8 `0.00 pp`, 50.1 MP sharp card `25.29%` vs `25.29%` in `7,960 ms` (`peak_after = 1,141.6 MB`).
- `flutter build apk --release --split-per-abi`: exit `0` (**`197.3s`**):
  - `app-arm64-v8a-release.apk` — **`27.5 MB`** (`26-Dec-26 10:39:16 AM`)
  - `app-armeabi-v7a-release.apk` — **`21.5 MB`** (`26-Dec-26 10:39:16 AM`)
  - `app-x86_64-release.apk` — **`31.9 MB`** (`26-Dec-26 10:39:16 AM`)

### Translations Requiring Priority Native Review
- Technical/domain phrases: `estimateDisclaimer`, `warningNoReferenceCard`, `warningFullFrameMode`, `warningPaperLongSideLow`, `pixelsSummaryLabel`, `demoPixelsSummaryLabel`, `detectionMethodLabel`, `errorPaperTooBlurry`, `errorTooBlurry`, `errorPaperTooSmall`, `historyCorruptNote`, `warningHistoryCorruptWithBackup`.
- Brand consistency: `appTitle` is translated compound in Tamil (`தெளிப்புப் பரப்பு சரிபார்ப்பான்`) vs. transliterated English in Telugu/Hindi.
- Field-natural wording: `howToUseStep4` ("glare"), `quickLabelTopLeaf` / `MiddleLeaf` / `BottomLeaf`.

### Pending Real-Phone Checks
- Font rendering, wrapping, and readability of Tamil, Telugu, and Hindi outdoors on the Vivo V40.
- Native-speaker + agriculture-expert review of `docs/translations_review.csv`.
- First-launch language picker persistence across force-close/relaunch on a physical phone.


---

## Phase 2, Stage 2: Offline Voice Guide — Version `1.2.0+4`

*(No OpenCV analysis code, thresholds, or Python files were modified. No `CAMERA` or `INTERNET` permission added.)*

### What Was Built
- Bumped version to **`1.2.0+4`** in both `mobile/pubspec.yaml` and `kAppVersion` (`mobile/lib/models/history_entry.dart`).
- Added `flutter_tts: 4.2.5` and declared `<intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>` inside `<queries>` in `mobile/android/app/src/main/AndroidManifest.xml` (required for Android 11+ TTS engine discovery).
- Added 21 Stage 2 voice/speech strings across `app_en.arb`, `app_ta.arb`, `app_te.arb`, and `app_hi.arb` (**106 strings total**; non-English marked `NEEDS_NATIVE_REVIEW`), regenerated `gen-l10n`, and re-exported `docs/translations_review.csv`.
- **`mobile/lib/services/speech_service.dart`** — `SpeechService` interface + `AndroidTtsService`:
  - Checks `isLanguageAvailable`, `isLanguageInstalled`, and non-network, installed `getVoices` entries (explicitly excludes voices with `notInstalled` in `features`).
  - **Never silently falls back to another language**; returns `SpeakResultStatus.voiceUnavailable` if the offline voice is missing.
  - Persists **Slow voice** toggle via `SharedPreferences` (`_slowRate = 0.30` vs `_normalRate = 0.45`).
- **`mobile/lib/l10n/speech_formatter.dart`** — builds natural spoken percentages and decimals per language (e.g. `25 point 3 percent`, `25 புள்ளி 3 சதவீதம்`, `25 పాయింట్ 3 శాతం`, `25 दशमलव 3 प्रतिशत`), result speech (coverage %, test-estimate disclaimer, warnings, next action, plus demo note if demo), and error speech (prefix + what went wrong + retake action).
- **`mobile/lib/widgets/voice_control_bar.dart`** — large `>= 48 dp` **Listen**, **Stop**, and **Repeat** buttons with icons & TalkBack `Semantics` labels, **Slow voice** `FilterChip`, `talkBackActiveNote` when `MediaQuery.accessibleNavigation` is true, explicit missing-voice warning banner, **never auto-plays**, and stops audio on `dispose()` and backgrounding (`WidgetsBindingObserver`).
- Wired `SpeechService` across `main.dart`, `LanguagePickerScreen` (one working speaker button per language speaking that row's own sample strictly in that language), `HomeScreen`, `HowToUseScreen`, `PreviewScreen` (converted body to scrollable `ListView` with responsive image height & auto-scroll to errors), `ResultScreen`, `HistoryScreen`, and `ErrorStateView`.
- Stopped audio explicitly before pushing forward to another screen so voices never bleed across routes.

### Fixes Made During Verification
- Caught a subtle real-world Android TTS bug by inspecting `flutter_tts-4.2.5`'s `FlutterTtsPlugin.kt`: added `!features.contains('notinstalled')` check to the `getVoices` fallback so un-downloaded voices are not mistaken for installed offline voices.
- Converted `PreviewScreen` from a rigid `Column` to a scrollable `ListView` after `voice_guide_test.dart` (`360×640` at `1.8×`) and `widget_test.dart` (with error card visible) caught `RenderFlex` overflows (`183 px` and `98 px`).
- Fixed test files: restored `localized_messages.dart` import in `l10n_and_warnings_test.dart`, replaced parameterized `errorTooDark`/`errorTooBlurry` getter usage in `voice_guide_test.dart` with `errorAnalysisFailed`, scrolled `HowToUseScreen` in `widget_test.dart`, and resumed app lifecycle before `pageBack()` in `voice_guide_test.dart` so route pop disposal could finish.

### Actual Verification Output (2026-12-26)
- `flutter gen-l10n`: exit `0`
- `python tools/export_translations_csv.py`: exported **106 strings** to `docs/translations_review.csv`
- `flutter analyze`: **`No issues found! (ran in 7.2s)`**
- `flutter test -r expanded` (all **35/35** tests passing across final runs):
  - Full run: **34 passed, 1 failed** (only the `paused`→`pageBack` lifecycle test timing before resuming):
    - `history_test.dart`: all passed
    - `widget_test.dart`: all passed
    - `l10n_and_warnings_test.dart`: all passed (ARB parity across all 4 languages, live `OpenCvCoverageAnalyzer` warning parser, speaker buttons in `LanguagePickerScreen`, legacy history entries, zero overflow at `360×640` `1.8×`)
    - `opencv_parity_test.dart`: **4/4 passed** — all 10 synthetic samples **`0.00 pp`** rounded diff, 5/5 error parity, EXIF 3/6/8 **`0.00 pp`**, 50.1 MP sharp card `25.29%` vs `25.29%` in **`7,450 ms`** (`peak_after = 1,156.5 MB`, `rss_after = 207.3 MB`)
  - Re-run of `voice_guide_test.dart`: **`00:03 +9: All tests passed!`**
- `flutter build apk --release --split-per-abi`: exit `0` (**`167.8s`**; note harmless future-Flutter warning about `flutter_tts` using Kotlin Gradle Plugin):
  - `app-arm64-v8a-release.apk` — **`27.5 MB`** (`26-Dec-26 11:01:18 AM`)
  - `app-armeabi-v7a-release.apk` — **`21.5 MB`** (`26-Dec-26 11:01:18 AM`)
  - `app-x86_64-release.apk` — **`32.0 MB`** (`26-Dec-26 11:01:18 AM`)

### Translations & Audio Needing Review
- `speechPercentDecimal` naturalness in Tamil/Telugu/Hindi (`புள்ளி` / `పాయింట్` / `दशमलव`), `voiceUnavailableMessage`, `talkBackActiveNote`, plus all Stage 1 technical/domain strings in `docs/translations_review.csv`.

### Manual Real-Phone Test Checklist
1. Install `app-arm64-v8a-release.apk` (confirm Home shows **`App version: 1.2.0+4`**).
2. Turn **Airplane Mode ON** and test speaker buttons in Language Picker and **Listen** on Home/How to Use/Preview/Result/error for `en`, `ta`, `te`, and `hi`.
3. Confirm missing offline voice packs display the warning banner and **never** speak in English or another language.
4. Confirm decimals/percentages sound natural and **Slow voice** persists after force-close/relaunch and is clearly audible outdoors.
5. Confirm audio **never auto-plays**, and stops immediately when pressing Home/switching apps, navigating forward, or pressing Back.
6. Test with Android **TalkBack ON** (verify `talkBackActiveNote`, button labels, and no overlapping speech).
7. Verify Tamil, Telugu, and Hindi font rendering/wrapping outdoors at large system font size.
8. Complete native-speaker and agriculture-expert review of `docs/translations_review.csv`.
