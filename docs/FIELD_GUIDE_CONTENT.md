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

Each species has exactly four lessons, always in this order: `identify`, `light`, `water`, `observe`. A lesson with `"body": null` shows **"Lesson coming soon"** in the app, so you can fill them in one at a time.

```json
"monstera": [
  {
    "kind": "identify",
    "title": null,
    "body": "Monstera has large, glossy leaves …",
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

The Light, Watering and Plant health lessons are text-only until shared art exists. To add it, drop images named `care_light`, `care_water` and `care_health` into the asset catalog. They appear automatically on every species' matching lesson, with no code change.

## Anatomy labels

```json
"peace-lily": { "verified": false, "parts": [
  { "id": "spadix", "label": "Spadix", "explanation": "…",
    "x": 0.652, "y": 0.77, "badgeX": 0.655, "badgeY": 0.655 }
] }
```

- `x`, `y`: the exact spot on the structure, from 0 to 1 across the **full** image, measured from the top-left.
- `badgeX`, `badgeY` (optional): put the numbered badge in nearby empty space. A leader line joins it to `x, y`, so small structures aren't hidden.
- Only label structures that are **visible** in the plate. Hidden parts, such as a rhizome in a pot, get no marker.
- `verified: false` shows "Labels pending botanical review". Set it to `true` once a reviewer has checked the labels and their placement.
- All 24 species have 3–6 labels, placed by eye on 2026-11-14. Every part is `"reviewStatus": "draft"` and every species `verified: false` until a botanical review adds sources.
- Optional `observationTip`: a "try this on your plant" line, shown with an eye icon.
- Debug builds have a grid button in the full-screen viewer for checking placement.
- `FieldGuideTests` checks that coordinates are on the plate, IDs are unique, labels name structures rather than patterns, and the plant-specific terms are right (spathe and spadix, areoles, pearls as leaves, no hidden rhizome markers).

## Art status

All 24 plates are botanical studies. The three substitutes in the original pack (Fiddle Leaf Fig, Golden Barrel Cactus, Bunny Ear Cactus) were replaced on 2026-11-14 with matching study plates from `botanical_studies_3_replacements.zip` and accepted as final.
