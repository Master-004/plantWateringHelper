# Artwork queue

The six pest studies and four shared-care illustrations were recovered from the owner's Downloads archives and imported. All ten originals passed SHA-256 and pixel-dimension checks against their manifests. Contact sheets were visually inspected; that is not botanical certification. There are currently **no missing required source files in these two packs**.

| Artwork | App asset | Placement | Status |
|---|---|---|---|
| soil-moisture-check | `care_water` | Learn soil/watering tips; Field Guide Watering | Imported and connected |
| bright-indirect-light | `care_light` | Learn light tips; Field Guide Light | Imported and connected |
| drainage | `care_drainage` | Learn drainage/bottom-watering tips | Imported and connected |
| repotting | `care_repotting` | Learn repotting tip | Imported and connected |
| mealybugs | `pest_mealybugs` | Learn → Pests & problems | Imported and connected |
| spider_mites | `pest_spider_mites` | Learn → Pests & problems | Imported and connected |
| thrips | `pest_thrips` | Learn → Pests & problems | Imported and connected |
| scale_insects | `pest_scale_insects` | Learn → Pests & problems | Imported and connected |
| fungus_gnats | `pest_fungus_gnats` | Learn → Pests & problems | Imported and connected |
| aphids | `pest_aphids` | Learn → Pests & problems | Imported and connected |

## Lesson and problem art (2026-11-16)

Five new pictures from `art-source/problems-lessons` (originals kept locally; app uses JPEG 90 copies, 2.9 MB total). Every Learn lesson now has its own picture; captions and accessibility descriptions live in code, not in the art.

| Artwork | App asset | Placement |
|---|---|---|
| humidity | `care_humidity` | Tip 9; Dry air problem |
| too-wet | `care_too_wet` | Tip 2; Mix staying too wet problem |
| too-dry | `care_too_dry` | Tip 3; Mix drying out too much problem |
| seasons | `care_seasons` | Tip 5 |
| pick-a-plant-for-your-space | `care_pick_a_plant` | Tip 10 |

The same pack's longer problem lessons (`PROBLEM_LESSONS.json`) and links to matching health cards (`REUSE_MAPPING.csv`) are **not merged yet**.

## Next queued work

1. **Botanical review:** verify the 24 botanical/24 health plates and 115 existing anatomy hotspots. Existing draft flags remain.
2. **Pest review:** verify all six reference depictions. They are presented without invented diagnostic markers or pesticide prescriptions.
3. **Optional room art:** presets currently use a consistent native symbol set. Custom room illustrations can be commissioned later if desired.
4. **Future requested plants:** add individual icon/botanical/health deliverables here when the owner commissions them; user-request intake remains out of scope for the current feature batch.

New queue entries should record a stable ID, scope, priority, source/reference availability, missing deliverables, status (missing → brief-ready → draft → review → accepted → integrated), and app placement. Reuse the portable plant-artwork skill for commissioned plant packs. Keep botanical review distinct from visual approval. Machine-readable inventory/checksums and current work queue: [ARTWORK_QUEUE.json](ARTWORK_QUEUE.json).

There is no `care_health` source in the four-image pack. The fourth picture is repotting, not health; health lessons use their existing species-specific comparisons. Never substitute an unrelated picture just to satisfy a guessed asset name.
