# Spray Coverage Checker (Phase 1 Prototype)

A **Python + OpenCV** measurement engine that analyses a photo of yellow water-sensitive paper (WSP), detects blue spray droplets, and reports the percentage of the paper covered.

> **Status:** Phase 1 prototype only (no Flutter/mobile app yet).
> **Important:** Accuracy on **real** water-sensitive paper photos has **not** yet been validated. All numbers below come from synthetic test images.

---

## Folder Structure

```text
spray-coverage-checker/
├── analyze.py                    # CLI: image path -> coverage % + saved overlay
├── run_real_images.py            # Batch-runs tests/real_images/, saves masks + results.csv
├── compare_reference.py          # Compares results.csv against your reference CSV
├── requirements.txt              # opencv-python, numpy, pytest
├── .gitignore
├── README.md
├── PROJECT_LOG.md                # Decisions, actual test results, limitations, next steps
├── src/
│   └── spray_coverage/
│       ├── __init__.py
│       ├── config.py             # ALL thresholds, kernel sizes, and color ranges
│       ├── errors.py             # Clear errors (load, dark, blurry, missing/small paper)
│       ├── models.py             # AnalysisResult dataclass
│       ├── quality.py            # Darkness & blur (Laplacian variance) gates
│       ├── paper_detector.py     # Multi-cue quad detection + perspective warp
│       ├── lighting.py           # LAB L-channel shadow normalization + optional WB
│       ├── segmentation.py       # LAB b-channel + HSV hue/saturation guard
│       ├── coverage.py           # stained_pixels / total_paper_pixels * 100
│       ├── visualize.py          # Side-by-side annotated output image
│       └── analyzer.py           # End-to-end orchestrator
└── tests/
    ├── generate_synthetic.py     # Synthetic WSP generator with exact ground-truth masks
    ├── test_pipeline.py          # Pytest suite (target: <= 2.0 pp absolute error)
    └── real_images/              # Drop real WSP photos here for manual inspection
```

---

## Setup

```powershell
pip install -r requirements.txt
```

(Python 3.10+ recommended.)

---

## Usage

### Analyse a single photo
```powershell
python analyze.py path/to/photo.jpg
```
- Saves the annotated side-by-side overlay to `outputs/<name>_result.png` by default.
- Use `--output` (or `-o`) to save somewhere else:
  ```powershell
  python analyze.py path/to/photo.jpg --output path/to/my_result.png
  ```
- Enable morphological opening cleanup if you want to suppress isolated 1-pixel noise (OFF by default because opening removes tiny droplets):
  ```powershell
  python analyze.py path/to/photo.jpg --morph
  ```
- Apply white balance using a known neutral grey/white reference card box (`x,y,w,h`):
  ```powershell
  python analyze.py path/to/photo.jpg --ref-card 28,28,90,90
  ```

If the image is missing, unreadable, too dark, too blurry, has no detectable paper, or the detected paper is too small (too few pixels), the CLI prints a clear error message to `stderr` and exits with code `1` instead of reporting a misleading number.

### Run on real photos & validate against reference values
1. Put `.jpg`, `.png`, `.bmp`, `.webp`, or `.tif` photos into `tests/real_images/`.
2. Run:
   ```powershell
   python run_real_images.py
   ```
   This saves:
   - Annotated overlays in `outputs/real_images/<stem>_result.png`
   - Binary stain masks (`0/255` PNG) in `outputs/real_images/masks/<stem>_mask.png`
   - Summary CSV in `outputs/real_images/results.csv` (`filename`, `status`, `coverage_percent`, input & warped resolutions, `paper_long_side_px`, `blur_score`, `paper_blur_score`, `detection_method`, mask/overlay paths, `error`, `warnings`)
   - Note: if the detected paper's long side is under `1500 px`, a warning is printed and logged in the CSV because very small droplets may be under-detected.
3. Copy `tests/real_images/reference_template.csv` (header only — no invented values) and fill in your real reference measurements (`filename`, `reference_coverage_percent`, `lighting_condition`).
4. Compare measured results against your reference CSV:
   ```powershell
   python compare_reference.py outputs/real_images/results.csv path/to/your_reference.csv
   ```
   Pass `--output-csv outputs/real_images/comparison.csv` to save the merged per-image report. Reports error per image and bias / MAE / RMSE / max absolute error per lighting condition.

### Generate synthetic sample photos
```powershell
python tests/generate_synthetic.py
```

### Run the automated tests
```powershell
pytest -v -s tests/test_pipeline.py
```

---

## How the Engine Works (Plain English)

1. **Quality check (`quality.py`)**
   - Rejects **too-dark** images if average brightness is below `min_global_brightness` (full frame) or `min_paper_brightness` (inside the detected paper).
   - Rejects **too-blurry** scenes using full-scene **variance of the Laplacian**.
   - Also runs a **paper-region blur check** (`Laplacian.var() / gray.var()`, normalized sharpness) when the flat paper interior has enough contrast (`std >= 12.0`). This catches out-of-focus paper even against a sharp cluttered background, stays consistent from 1% to 97% coverage, and skips spotless 0% yellow paper so sharp blank cards are never falsely rejected.

2. **Paper detection & perspective correction (`paper_detector.py`)**
   - Searches for a convex 4-corner quadrilateral using four complementary proposals:
     - yellow + blue HSV mask (works on soil, wood, grey tables, cluttered scenes, and 0–100% coverage)
     - yellow-only HSV mask (helps when the background is blue)
     - blue-only HSV mask (helps when the background is yellow and the card is heavily stained)
     - multi-channel LAB Canny edges (helps when the background shares the paper's hue)
   - Validates geometry, WSP color fraction, and boundary contrast.
   - Rejects the image with `PaperTooSmallError` if the detected paper has too few pixels **before** warping (because perspective warping can upscale a tiny distant card and make it look artificially large).
   - Orders the 4 corners, warps the paper flat **at its native source resolution** (`preserve_source_resolution = True`, never downscaling), and trims a small border (`2%`) to remove edge bleed.

3. **Shadow & uneven lighting reduction (`lighting.py`)**
   - Converts the flat paper to **LAB** color space, which separates brightness (`L`) from color (`a` = green-red, `b` = blue-yellow).
   - Estimates the smooth illumination field on `L` with a large Gaussian blur, divides it out, and applies mild CLAHE **only on `L`**.
   - Leaves `a` and `b` untouched so shadows flatten out without washing away the yellow-vs-blue color contrast.

4. **Blue stain segmentation (`segmentation.py`)**
   - **Primary rule (LAB `b` channel):** In OpenCV LAB, yellow paper has high `b` (~165–225) and blue stains have low `b` (~70–130). Using a fixed, physically grounded threshold (`b <= 138`) means the engine works at **0%**, **1%**, and **near-100%** coverage (it does not assume most of the paper is yellow).
   - **HSV guard:** Requires pixels to also fall in a blue/cyan-indigo hue band with minimum saturation (`S >= 35`), preventing neutral dark-grey shadows from being counted as blue stains.
   - **Optional morphological opening (OFF by default):** A `3×3` ellipse opening can be turned on via `--morph` to remove isolated 1-pixel noise, but tests show it destroys tiny 1–2 px droplets (losing `2.51 pp` on the synthetic tiny-droplet test).

5. **Coverage calculation & overlay (`coverage.py`, `visualize.py`)**
   - `coverage % = (stained_pixels / total_paper_pixels) × 100`.
   - Saves a side-by-side image: flattened paper on the left, highlighted stains with contours on the right, and a summary header on top.

---

## White Balance & Colour Casts

- **Recommended method:** Place a small **neutral grey or white reference card** next to the water-sensitive paper in the same light. `apply_reference_white_balance()` measures the average `(B, G, R)` of that patch and scales all three channels so the neutral card becomes equal grey (`target_value = 200`), removing warm or cool lighting tints before detection and segmentation.
- **How results behave *without* the reference card:**
  - **Warm casts** (incandescent light, golden-hour sun): push blue stains warmer (higher LAB `b`, shifted hue), causing **under-detection** of stains. In our synthetic test (`WARM_CAST_BGR = (0.55, 0.90, 1.25)`), coverage dropped from `25.10%` to `23.43%` (`-1.67 pp`), and improved to `0.26 pp` error *with* the reference card.
  - **Cool casts** (blue sky shade, overcast): pull yellow paper cooler (lower LAB `b`), risking slight **over-detection** (false positives). Under a very strong cool cast, uncalibrated yellow paper can cross the blue threshold. In our synthetic test (`COOL_CAST_BGR = (1.35, 1.02, 0.65)`), error was `0.63 pp` without the card and `0.44 pp` with it.

---

## Known Limitations

- **Real-paper accuracy is NOT yet validated.** Real WSP has ink bleeding/halos, faded light-blue stains, paper curl, dust, and phone ISP sharpening/compression.
- **Tiny droplets (1–2 px) fail the `<= 2.0 pp` target:** In exact-diameter synthetic testing at `8.0%` coverage (source resolution, morph cleanup OFF):
  - **1 px:** `1.17%` (`6.83 pp` error — **FAIL**)
  - **2 px:** `5.30%` (`2.70 pp` error — **FAIL**)
  - **3 px (smallest passing diameter):** `7.22%` (`0.78 pp` error — **PASS**)
  - **4 px / 6 px / 8 px:** `0.07 pp` / `0.08 pp` / `0.24 pp` error (**PASS**)
  - Even with morphological cleanup turned off and source resolution preserved, sub-pixel corner alignment and `INTER_LINEAR` perspective warping blend 1–2 px blue dots into surrounding yellow pixels.
- **Extreme lighting casts without a reference card:** Strong warm or cool light can push coverage outside `2.0 pp`. Automatic white balance (like grey-world) is risky on WSP because the scene is *supposed* to be strongly yellow and blue, not neutral grey.
- **Specular glare / wet shine:** Glossy highlights can look pale/neutral and be missed as stains or confuse paper edge detection.
- **Folded, bent, or partially occluded paper:** The detector assumes a flat 4-corner quadrilateral with all four corners visible.
- **Same-color clutter:** If a yellow or blue desk has *identical* brightness and hue to the card with no boundary edge, contour detection will fail.
