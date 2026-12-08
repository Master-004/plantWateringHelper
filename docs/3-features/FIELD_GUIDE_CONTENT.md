# Botanical Field Guide: content and art format

The guide keeps **words, labels, and art separate**. Nothing educational is baked into an image; every title, label, explanation and source is rendered by SwiftUI from these files.

| What | Where |
|---|---|
| Plate artwork (24 study plates) | `PlantWateringHelper/Assets.xcassets/Botanical/botanical_<slug>.imageset`; compressed copies of the originals in `art-source/field-guide/` (kept local, not in git) |
| Species list | `PlantWateringHelper/Resources/FieldGuide/FieldGuideSpecies.json` |
| Lesson text (4 per species) | `PlantWateringHelper/Resources/FieldGuide/FieldGuideLessons.json` |
| Anatomy labels | `PlantWateringHelper/Resources/FieldGuide/FieldGuideAnatomy.json` |
| Shared care illustrations | Optional asset-catalog images named `care_light`, `care_water`, `care_health` |

The `id` (slug) such as `peace-lily` comes from the art pack's `manifest.json` and links all four together. Each app Plant Icon maps to one species (`PlantIcon.guideSpeciesID`).

## Adding lesson text

Each species retains four data records in order: `identify`, `light`, `water`, `observe`. The species screen uses the annotated botanical plate as Identifying features and lists only three care lessons. Light and Water now have sourced text for all 24 plants. Identify and Plant health may have null bodies because their interactive plate/labels or health cards supply the content; `FieldGuide.isReady` accounts for those. A missing Light/Water body still shows the coming-soon fallback. See [the current content review](../4-content-review/FIELD_GUIDE_CONTENT_REVIEW.md).

```json
"monstera": [
  {
    "kind": "identify",
    "title": null,
    "body": null,
    "sources": [
      { "title": "University of Illinois Extension", "url": "https://extension.illinois.edu/…" }
    ]
  },
  { "kind": "light",   "title": null, "body": null, "sources": [] },
  { "kind": "water",   "title": null, "body": null, "sources": [] },
  { "kind": "observe", "title": null, "body": null, "sources": [] }
]
```

- `title`: optional. `null` uses the default ("Identifying features", "Light", "Watering", "Plant health").
- `body`: plain text, and blank lines become paragraphs. Keep it short, around 80–150 words.
- `sources`: optional "Read more" links, which open in Safari.
- **Don't add** pet or child toxicity claims, or fixed watering schedules, unless they're vetted. The plates aren't diagnostic art.

## Shared care illustrations

Light and Water are text lessons and can display optional assets named `care_light` and `care_water`. Plant health already renders species-specific health plates/cards through a separate content view. `LessonKind` also declares `care_health`, but the normal health-card route bypasses the general illustration helper; importing that asset alone does not guarantee it will display there. Verify the intended placement before integrating shared-health artwork. The recovered four-image pack is now integrated: soil check (`care_water`), light (`care_light`), drainage (`care_drainage`), and repotting (`care_repotting`). Learn uses all four; health continues to use its species-specific plates. See [the artwork queue](../4-content-review/ARTWORK_QUEUE.md).

## Anatomy labels

```json
"peace-lily": { "verified": false, "parts": [
  { "id": "spadix", "label": "Spadix", "explanation": "…",
    "x": 0.652, "y": 0.77, "badgeX": 0.655, "badgeY": 0.655 }
] }
```

- `x`, `y`: the exact spot on the structure, from 0 to 1 across the **full** image, measured from the top-left.
- `badgeX`, `badgeY` (optional): put the numbered badge in nearby empty space. A leader line joins it to `x, y`, so small structures aren't hidden.
- **Rule:** every label on a small or narrow structure (midrib, petiole, node, stem, tip, root, areole, bud and so on) gets a badge with a leader line, so the badge never covers the part it names. Only large surfaces (a leaf blade, pad, spathe or petal) keep the badge on the structure itself. 80 of the 115 labels use leader lines.
- Only label structures that are **visible** in the plate. Hidden parts, such as a rhizome in a pot, get no marker.
- `verified: false` shows "Labels pending botanical review". Set it to `true` once a reviewer has checked the labels and their placement.
- All 24 species have 3–6 labels, placed by eye on 2026-11-14. Every part is `"reviewStatus": "draft"` and every species `verified: false` until a botanical review adds sources.
- Optional `observationTip`: a "try this on your plant" line, shown with an eye icon.
- Debug builds have a grid button in the full-screen viewer for checking placement.
- `FieldGuideTests` checks that coordinates are on the plate, IDs are unique, labels name structures rather than patterns, and the plant-specific terms are right (spathe and spadix, areoles, pearls as leaves, no hidden rhizome markers).

## Plant health lessons

Each species' **Plant health** lesson shows its health plate (`Assets.xcassets/Health/<pack-id>-health`) with numbered markers, symptom cards and a "Normal for this plant" box. Data: `Resources/FieldGuide/FieldGuideHealth.json`.

- Plates come from `botanical_plant_health_24_handoff.zip`. They are stored as JPEG quality 90 at full resolution, with no crop or resize. The original PNGs stay in `art-source/field-guide/health/` and match the manifest's SHA-256 checksums.
- The pack's `golden-pothos` maps to the app's `pothos`. Every other ID is the same.
- Each condition has `whatYouSee`, `possibleCauses` (2 or more), `whatToCheck`, and optionally `normalVariation`. `manifestCondition` must match one of the manifest's `observedConditions`.
- The first condition is always the healthy reference. Conditions the plate doesn't clearly show have no `x`/`y`, come last, and appear as chips only. The two cactus plates show healthy tissue only.
- Every marker has a leader-line badge.
- All cards are `"reviewStatus": "draft"`, and the app says so until a review sets `verified: true`.
- `PlantHealthTests` checks the mapping to the manifest (24 plates, sizes, conditions), at least two causes per sign, at least one check, no diagnosis wording ("this means", "caused by"…), and a normal-variation note on every species.

## Art status

All 24 plates are botanical studies. The three substitutes in the original pack (Fiddle Leaf Fig, Golden Barrel Cactus, Bunny Ear Cactus) were replaced on 2026-11-14 with matching study plates from `botanical_studies_3_replacements.zip` and accepted as final.


## Care at a glance

`Resources/FieldGuide/FieldGuideCare.json` holds a short summary per species, written from that species' sourced Light and Water lesson: light `ideal` range and optional `tolerates` level (0 low, 1 medium, 2 bright indirect, 3 direct sun), `bestSpot`, `avoid`; water `style` (0 keep lightly moist, 1 let the top dry, 2 let it dry out), `check`, `holdOff`. Lines stay under 80 characters. All entries are `reviewStatus: "draft"` until botanical review. It appears at the top of the Light and Water lessons, on the lesson rows, and on the plant card's Field guide row.
