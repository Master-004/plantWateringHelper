# Botanical Field Guide — 24 Plant-Health Images

This handoff contains the 24 reviewed plant-health plates for use in the SwiftUI app.

## Contents
- `images/`: one PNG per species, named `<species>-health.png`.
- `manifest.json`: stable species IDs, dimensions, image paths, observed conditions, and instructional cautions.
- `QUALITY_REVIEW.md` and `QUALITY_REVIEW.csv`: existing visual/editorial review.
- `contact-sheet.jpg`: overview for quick visual inspection.

## SwiftUI integration
1. Import each PNG as an image set in `Assets.xcassets`, or use a consistent file-based asset loader. Use the filename stem as the asset name (for example, `aloe-vera-health`).
2. Match the species using the exact `id` in `manifest.json`; do not infer asset names from the display label at runtime.
3. Show whole images with `scaledToFit()` and allow vertical scrolling; files include **1254×1254** and **1536×1024** layouts. Avoid `scaledToFill()` cropping.
4. Keep labels, `whatYouSee`, `possibleCauses`, `whatToCheck`, and `normalVariation` in application data, not painted onto images.
5. The `observedConditions` entries are **visual descriptions**, not guaranteed diagnoses or a positional hotspot map. Match them to actual sections of the plate when building interactions. Do not assume every image has the same panel count or arrangement.
6. Add accessible descriptive text for each plate and accessible alternative symptom lists for VoiceOver.
7. Preserve healthy normal coloration (variegation, purple backs, pink speckles, pink/red succulent margins), normal flower aging, and healthy silvery dry orchid roots as normal variation.
8. For drooping/yellowing/wrinkling, give multiple plausible causes and specific checks, rather than prescribing watering based on one image alone.

## Quality and limitations
These PNGs passed the prior visual/editorial review, but have **not** been independently certified as botanical diagnostic illustrations. See `QUALITY_REVIEW.md` for species-specific caveats. Images are not transparent; their warm cream background is intentionally part of the composition.

This package contains **plant-health illustrations only**—not the separate 24 identifying-feature images or SwiftUI source code.
