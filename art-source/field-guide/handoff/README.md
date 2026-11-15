# Botanical Field Guide — 24-Plant Art Handoff

This ZIP is for a **SwiftUI implementation agent** working on the plant-watering app. It packages **24 actual PNG files**, one for each species/group in the guide, with stable filenames and an implementation manifest. Each image was copied from an existing illustration available in this workspace; images were **not invented by the packing script**.

## Important honesty note

**21 files are the high-fidelity botanical study images created during our guide batches. Three are earlier standalone plant illustrations supplied as explicitly marked fallbacks, because the original study files for those plants are no longer available under distinct filenames in this workspace:**

- `fiddle-leaf-fig.png` (standalone artwork, not the original botanical detail study)
- `golden-barrel-cactus.png` (standalone transparent illustration)
- `bunny-ear-cactus.png` (standalone transparent illustration)

Please do **not** report these three as finished study images. To reach 24 matching high-fidelity anatomy/identification plates, those three need regeneration or replacement from the original studies if they are recovered.

## What the images are for

- **Meet / identify this plant:** display its botanical plate, including the inset close-up details (when present).
- **Learn plant anatomy:** reuse the same plate; add **SwiftUI-rendered** interactive buttons, callouts and labels, never bake new captions into image files. Only label structures actually visible in that image.
- **Plant profile:** may show a cropped/full plant view, but since many plates contain inset studies, avoid reusing a whole plate as a tiny avatar; use the separate plant icons already in the app for list/shelf views.
- **General care lessons:** use separate shared care illustrations and species-specific copy. These 24 botanical plates are **not** watering/light/health diagnosis graphics.
- **Plant health:** species-specific symptom comparisons are a later asset set, not included in this archive. Do not imply the anatomy artwork diagnoses a condition.

## How to import

1. Open `manifest.json`; use `id` as the stable species identifier and `asset_path` for source tracking.
2. Add the 24 PNGs under `Assets.xcassets`, making an image set for each slug (or use a bundled `Botanical/` file directory and `Image`/`UIImage` loading accordingly). Asset catalog naming can use underscores if preferred; update the mapping consistently.
3. In the Learn screen, build a **Botanical Field Guide** section. Each entry has a plant overview, four short lessons, an optional anatomy hotspot view, and links to the shared Plant Care Basics and Pests & Problems sections.
4. Reuse the researched content package separately (the images ZIP does not assert all source care/toxicity facts are publication-ready); do not generate new watering schedules from the artwork.
5. Render all titles, descriptions, interactive labels, callouts, references and accessibility text in SwiftUI (no embedded text in final artwork).
6. Use `.scaledToFit()` for complete plates so the detail studies are not cropped. Provide pinch-to-zoom or a larger viewer for small anatomy details.
7. Hotspot coordinates: **none are provided as verified**. Determine them for each artwork at full size, normalize to the image bounds, and test on multiple iPhone sizes. The `annotation_template.json` contains illustrative placeholders only.

## Design characteristics and limitations

- Warm cream field-guide plates, natural green foliage, softly realistic botanical rendering, cream ceramic pots where applicable.
- PNGs are **not all transparent**; most study art includes a cream background as part of the picture. Three fallbacks have transparency.
- Different images contain different inset layouts. Don't automatically crop to the top-left or assume every plant part is in the same location.
- Botanical diagrams require a separate accuracy check before adding arrows or educational hotspots, particularly hidden root/rhizome structures.
- Be careful not to call modified stems 'roots' or broad white spathes 'petals' when labeling Peace Lily/Anthurium.
- Distinguish 'safe to pets' from 'safe to children'. Do not invent toxicity badges from this pack.
- Actual animations, shelf scenes, watering-can GIFs, sounds, pest illustrations, and complete care content are **not** included in this ZIP.

## ZIP contents

- `assets/plants/*.png` — 24 individual plant image files
- `manifest.json` — 24 records including names, slugs, source files, dimensions, alpha flag, source checksum, and review status
- `annotation_template.json` — example annotation structure (not accurate placements)
- `IMPLEMENTATION_SWIFTUI.md` — recommended reusable UI and testing guidance
- `preview_contact_sheet.jpg` — visual overview of the exact included files
- `README.md` — this guide

## Definition of done for the implementation agent

- All 24 plants map to the correct images and display without clipping or distortion.
- At least one plant profile shows a **Learn** entry point and an anatomy study at full aspect ratio.
- Every anatomical label is tappable, correctly positioned, accurate for the pictured plant, accessible with VoiceOver, and driven from data rather than raster text.
- Lesson copy is stored separately from the art. Unverified health/pet-safety claims are not presented as facts.
- Empty/missing illustration states are handled and the three fallback entries are not incorrectly reported as complete anatomy studies.
- Visual performance is checked in a scrollable grid and full-screen view; use thumbnails for lists instead of decoding all full-resolution plates at once.
