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
