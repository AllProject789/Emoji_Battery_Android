# Star Hug review dialog — design QA

Source: `docs/codex/review_variants/rate_dialog_comparison.png`, selected left A / Star Hug.
Rendered Flutter widget: `tools/verification/rate-dialog.png`.
Viewport: 360×640 logical, 720×1280 pixels, density 2. Native Android UI is outside this widget-only check.

## First comparison

Evidence: `tools/verification/star-hug-comparison-v1.png`.
Source component crop: (40,28)–(552,784), 512×756. Initial implementation crop: (48,195)–(672,1085), 624×890. Both normalized to 360 pixels wide without distorting aspect ratio; comparison excludes board labels and OS chrome. Dimmed page backgrounds differ intentionally.

- [P2] Typography and hierarchy: headline and action labels were visibly smaller than A; the illustration-to-heading gap was larger. Fix: heading 22→26sp, body 14→15sp with w600, CTA 18→20sp, Not now 14→16sp, top text padding 12→4 design units.
- Art: bespoke transparent PNG preserves seated smiling bear hugging a gold star, pink 90% battery, blue cap/scarf and cloud base. The illustration is an image; all copy and controls remain native Flutter widgets.
- Colors: existing AppColors navy/lilac and brand purple→pink gradient match the chosen direction; white card and protruding art replace the rejected rectangular header.
- Copy and behavior: same title, two neutral feedback lines, Rate now, Not now and Close. Existing service owns eligibility, once-only persistence and native handoff.

## Implementation checklist

- [x] Isolated transparent hero art, with RGBA alpha verified.
- [x] White rounded surface begins below the hero; close is inside hittable Stack bounds.
- [x] Increase typography and reduce the hero/text gap.
- [x] Capture and compare the revised widget.
- [x] Re-run layout/flow tests and analyze after the visual adjustments.

## Revised comparison

Evidence: `tools/verification/star-hug-comparison-final.png`. Both actual source and rendered widget were opened together in this comparison input. Source remains 512×756 pixels; revised implementation bounds are (48,196)–(672,1084), 624×888 pixels, captured at 360×640 logical / density 2 and normalized to 360-pixel component width. Bounds are recorded in `tools/verification/rate-dialog-bounds.json`.

The earlier P2 typography/spacing findings are resolved: the headline now anchors the content, action labels are readable, and the illustration-to-title spacing is tighter. The full-view component comparison is also a focused review of the entire modal; a second detail crop is unnecessary at this readable size.

Required surfaces checked:
- Fonts/typography: bundled Baloo2 loaded for the capture; 26sp w800 title, 15sp w600 copy, 20sp primary action and 16sp secondary action. No truncation or overlapping text.
- Spacing/layout: 30r white card, 40w top offset beneath the art, 24w content gutters, all controls inside the Stack's hit bounds. Content fits the small phone; scroll remains available on shorter layouts.
- Colors/tokens: AppColors white/navy/muted text and existing purple→pink brand button; page dimming is intentionally distinct from the concept board's pink background.
- Image quality: 1429×1100 RGBA PNG, all four corner alpha values 0, alpha range 0–255. Bear, star, percentage and battery cap remain complete; illustration is displayed at its natural aspect ratio without a square icon mask.
- Copy/content and interaction: heading, feedback copy, Rate now, Not now and Close retained. All 26 tests pass, including 9 review tests for success/cancel, once-only persistence, Home/sheet gating and native handoff. Analyze = 0 issues.

Residual P3: the extracted/recreated illustration has small pose/shading differences from the concept board; the app uses its established Baloo2 font and shared button styling rather than rasterized mock text. These preserve the selected visual direction. Native Google UI / Android device rendering were not re-verified (no reinstall requested).

final result: passed

# Cloud Battery Buddy ad-loading screen — 2026-12-01

Selected source: docs/codex/ad_loading_variants/cloud_battery_buddy.png (841×1870). Flutter capture: tools/verification/ad-loading-implemented.png (720×1600; 360×800 logical, DPR 2). Compared together in tools/verification/ad-loading-comparison.jpg, normalized to 720×1600 per panel. This is the real Flutter dialog rendered in widget tests with bundled Baloo2, image assets and Lottie, not a browser recreation. No Android install was requested.

Initial comparison: [P2] title was undersized (30sp) and group slightly low due to an extra 24.h top spacer. Fixed heading to 34sp and removed spacer; recaptured and compared final output above. No actionable P0/P1/P2 differences remain.

Final fidelity checks: pink/lavender art and bottom cloud retain the selected atmosphere; extracted transparent toy mascot preserves hat, cloud, hearts and bolt. Text/spacing hierarchy matches the original's clear centered group; native Baloo2 type and translated text remain readable. Existing localized “Loading ads...” is retained rather than baking singular mock copy into an image. Subtitle is translated in all 13 dictionaries. Actual Lottie white/pink sweep is visibly composed beneath the copy, separate from the raster artwork. WebP hero remains clean over the background at display size. Minor differences in regenerated shading/pose and font weight from the concept are residual P3 only. Full-view image is sufficient to inspect this simple screen's large text and art; no separate focused region required.

Behavior evidence: full suite 298 passed; all five focused handoff/motion/accessibility tests passed again after final typography changes. Reduced motion freezes both controllers; short 320×640 at 2× text/custom label fits and back stays blocked. Success/error cleanup and other-dialog ownership retained. Final analyze: 0 issues; diff check clean. Physical Android animation timing not verified; no build/install/device interaction.

final result: passed
