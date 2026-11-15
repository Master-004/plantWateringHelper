# Gameplan

Working plan for Plant Watering Helper (presentation **Dec 8, 2026**). Updated 2026-11-14.

## Now: Botanical Field Guide

Built from the art pack in `art-source/field-guide/`. Content format: [FIELD_GUIDE_CONTENT.md](FIELD_GUIDE_CONTENT.md).

| # | Step | Status |
|---|---|---|
| 1 | Import 24 study plates (compressed, 9.4 MB) into `Assets.xcassets/Botanical`; 3 replacement plates accepted as final | ✅ |
| 2 | Data files: species, lessons (empty until content arrives), anatomy | ✅ |
| 3 | Pilot anatomy labels: Monstera, Peace Lily, Pothos, Snake Plant (19 labels, unverified) | ✅ |
| 4 | Components: plate view, numbered markers with leader lines, zoom explorer | ✅ |
| 5 | Screens: guide grid, species page, lesson page | ✅ |
| 6 | Wiring: Learn tab entry, Plant detail link | ✅ |
| 7a | Plant detail: "ⓘ Plant guide" button at the top-right of the plant card, matched by Plant Icon | ✅ checked on the simulator |
| 7b | Learn tab: Field Guide entry moved to the **bottom** | ✅ |
| 8 | Tests: 8 new unit tests plus 2 new UI tests; full suite on iPhone 17 (iOS 27) | ✅ 52/52 (rooms test fixed to scroll on taller layouts) |
| 9 | Docs: content guide, glossary, spec §7 | ✅ |
| 11 | Anatomy labels on all 24 species (115 draft labels), parts list, observation tips, debug grid | ✅ |
| 10 | Commit and push | ✅ c70a95e |

**Waiting on you:**
- The lesson text (content package). Fill `FieldGuideLessons.json`.
- Shared care art, optional: images named `care_light`, `care_water`, `care_health`.
- A botanical review of the pilot labels.

## Plant Health lessons ✅ (not yet committed)

All 24 species' Plant health lessons now show their plate (JPEG 90, 12 MB), 86 draft symptom cards (78 with markers and leader lines; 10 cover panels the manifest didn't list), and a "Normal for this plant" box. Pack `golden-pothos` maps to `pothos`. **Waiting on you:** review the symptom cards in `docs/HEALTH_CARDS_REVIEW.md`.

## Later: Shelves in Rooms

Art: `Minimalist Warm Oak Floating Shelf Layer.png` (2172×724, project root for now). Idea: show each Room's plants standing on shelves. To plan together before building.

## Then: before Dec 8

1. **Live run-through of the demo checklist** (spec §10), including a second Google account seeing none of your data.
2. **Install on your iPhone** from Xcode. Free installs expire after 7 days, so reinstall the night before.
3. **README:** Supabase URL, build steps, the `Secrets.xcconfig` placeholders.
4. **Friendlier error messages:** replace raw error text with plain sentences.
5. **Spec catch-up:** §4 and ADR 0003 (native Google sign-in), §5 (stricter database rules).
6. **Keep the Supabase project awake:** free projects pause after 7 idle days.

## Ground rules (learned the hard way)

- No lazy grids or stacks inside List or Form rows, and no rows that swap view types mid-update; they crash UIKit. Back UI changes with the XCUITest smoke tests.
- Every hidden interaction needs a visible hint.
- Debug launch shortcuts (`-openPlant`, `-openGuide`, …) run **once** per launch.
- Run tests with `-test-timeouts-enabled YES`; macOS has no `timeout` command. Run only the tests that cover the change (`-only-testing:`), not the whole suite.
- The simulator is now **iPhone 17 (iOS 27)**; the old iPhone 16 Pro is gone. Your Google sign-in needs redoing there.
- The HW 8 PDF is frozen. Keep the spec, glossary and ADRs current instead.
