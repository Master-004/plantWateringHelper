# Gameplan

Working plan for Plant Watering Helper (presentation **Dec 8, 2026**). Updated 2026-11-14.

> **Historical.** This was the running plan during the build and is kept as a record. Later work (iPad, the widget, just-in-time tips, the Undo bar) is in the [detailed spec](../2-design/SPEC.md), which describes the app as built.

## Latest implementation — UI pass and recovered art

Items 1–5 are implemented in source. See [implementation and verification](../ai-workflow/UI_PASS_IMPLEMENTATION.md) and [artwork queue](../4-content-review/ARTWORK_QUEUE.md). All six pest and all four shared-care sources were found and integrated; the remaining queue is review/optional art, not missing files from those packs. Info now opens a recognized saved type directly and asks for a type when unsupported, with no icon fallback.

Room category sync has an additive migration prepared but not applied live; the app remains compatible with the old schema using device-local category fallback. Local read history is account-scoped and does not sync. 85 standalone checks passed; full native interaction verification remains pending. Plant-request intake/desktop fulfillment (#6) remains deferred.

## UI cohesion pass — agreed 2026-11-15

Order: colors → House/rooms → shelves (iPhone-style wiggle editing, size groups) → plant card → Calendar → Learn (lesson cards, auto-read, bookmarks, lesson-row icons) → Pests & problems (split, icons) → Reminders (one time + day chips). Then plant requests (simple table + RLS, fulfilled in app updates).

- ✅ **Colors:** cream page background everywhere; forest = actions; oak = headings and icon wells; water-blue reserved for "watered".
- ✅ **House:** + opens Add plant / Add room; room cards show a mini oak shelf with the first three plants; dashed Add room tile.
- ✅ **Rooms:** fixed types only, auto-numbered repeats; older rooms match by exact name. 3 stale UI tests fixed; room-naming unit test added.
- ✅ **Shelves:** iPhone-style editing (touch and hold or Edit → plants wiggle → drag, others slide, across shelves → Done); Arrange screen removed; VoiceOver Move earlier/later kept. Size groups (small/medium/large) with pots matched from measured pot widths; each shelf only as tall as its tallest plant.
- ✅ **Plant card:** name with type only when it differs; one soil-check line; one big Water button with Postpone / Watered earlier? as text links; Field guide moved to its own row with the plate thumbnail; watered history in water-blue.
- ✅ **Calendar:** water-blue dots for watered, oak outlines for soil checks, oak-shaded days off; key (with Day off) right under the month; agenda rows labelled Soil check / Watered, Watered section only when there is one.
- ✅ **Learn:** compact Today's lesson card opens the full lesson; reaching the end marks it read (no Mark as read button); Next lesson link and bookmark (Save for later); library rows with illustration or topic icon, read checks, and a Saved for later section; Pests row styled like the others.
- ✅ **Pests & problems:** split into Pests and Care problems; 7 new problem cards (too wet, too dry, direct sun, low light, dry air, cold, pale new growth) with "can be linked to" wording and a content test; pest rows show the insect close-up cropped from each plate; problems use oak symbol tiles.
- ✅ **Reminders:** three fixed rows — "Remind me at" (one time for every day, "Varies" when days differ), seven day chips (forest on, oak off), and "Different time on some days" one level down. Data model unchanged.
- **UI pass complete.**
- ✅ **Plant requests (in app):** request form from the type picker and Field Guide, Settings → Plant requests with status. Both migrations (`20261115000000_room_kind.sql`, `20261116000000_plant_requests.sql`) applied to the live project on 2026-11-16.
- ✅ **Lesson art:** humidity, too wet, too dry, seasons and pick a plant imported; every lesson has its own picture. Remaining art is optional: 7 care-problem icons (symbols in place) and room art.
- ✅ **Guide navigation:** lessons opened from a plant no longer bounce back to the guide; regression test `testGuideLessonsOpenFromPlantDetail` (fails on the old code).
- ✅ **Care at a glance:** light and watering scales plus Best spot / Avoid / How to check / Hold off when for all 24 plants (draft, written from the sourced lessons); shown atop Light and Water lessons, on lesson rows and the plant card. **Waiting on you:** review the 24 summaries in `FieldGuideCare.json`.
- Plant-request UI test rewritten to search the Field Guide (24 s instead of 10+ min); Field Guide search is now always visible.

## Current next phase — requests and UI/UX

New planning documents: [Claude handoff](../ai-workflow/CLAUDE_HANDOFF.md), [UI/UX plan](../ai-workflow/UI_UX_NEXT_PHASE.md), [plant requests](../3-features/PLANT_REQUESTS.md), and [portable artwork skill](../ai-workflow/skills/plant-artwork/SKILL.md). These documents record the original plan; items 1–5 are now implemented as described above. Request intake remains planned and no migration was applied live.

Original priority, now implemented in source: bounded guide zoom → room presets and House cards → daily Learn lesson/read history → calendar agenda → compact themed Settings reminders. Plant-request intake/fulfillment is a separately scoped backend feature; the optional desktop queue can follow. Preserve the shelf work and care algorithms. Full iOS testing remains deferred/unverified for the current revision.

The earlier tables below are historical snapshots. Light/Water copy is now complete, Identify uses the annotated plate, and guide routing no longer infers identity from a decorative icon. See the current plan for reconciled remaining work and acceptance criteria.

## Review fixes — first batch (2026-11-14)

- Corrected cactus handling checks, Echeveria/Peace Lily template advice, ZZ leaf-stalk terminology, and the orchid aerial-root watering tip. Content remains draft pending botanical review.
- Plant guide links now require a full common/scientific name match, independent of decorative icons. The Plant guide button remains visible for every plant; unrecognized species open the searchable Field Guide instead of an unrelated species. A persistent user-selected species ID remains future work.
- Added shared form validation for database field limits and unique room names; names are no longer silently truncated.
- Failed writes reconcile after the queue drains. Snapshots are rejected when a newer edit or session invalidates them. The error alert provides a saved-data refresh action.
- Photos use fresh versioned objects; ordinary plant edits no longer overwrite photo references. Old objects are retired after a confirmed reference update. If the reference update returns an ambiguous error, both objects are kept until server state can be refreshed; automatic orphan cleanup is future work. Photo downloads check session, path and edit revision before updating the cache.
- Calendar VoiceOver counts now retain the full plant count. Health chips no longer claim every sign is pictured.
- Added 11 unit regressions and 2 UI regressions. Executed 44 core checks (existing scheduling tests plus new regressions) via a standalone Swift assertion runner. Full Xcode build/UI tests remain unverified: package manifest sandboxing, macro services, and CoreSimulator are unavailable in this execution environment.

The earlier next-step list is superseded by the current next phase above. Shelves, explicit species/icon selection and Light/Water copy are implemented below; native testing and missing shared/pest art remain pending.

## Now: Botanical Field Guide

Built from the art pack in `art-source/field-guide/`. Content format: [FIELD_GUIDE_CONTENT.md](../3-features/FIELD_GUIDE_CONTENT.md).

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
- Light and Water lesson text completed in the content pass below.
- Shared care art, optional: images named `care_light`, `care_water`, `care_health`.
- A botanical review of the pilot labels.

## Plant Health lessons ✅ (not yet committed)

All 24 species' Plant health lessons now show their plate (JPEG 90, 12 MB), 86 draft symptom cards (78 with markers and leader lines; 10 cover panels the manifest didn't list), and a "Normal for this plant" box. Pack `golden-pothos` maps to `pothos`. **Waiting on you:** review the symptom cards in `docs/4-content-review/HEALTH_CARDS_REVIEW.md`.

## Plant type and icon choices — current UI (2026-11-14)

- Add/Edit shows the photo/icon preview, then Name, then icon and plant-type choices.
- The main form says **Plant type** and displays common names. Canonical scientific names remain in the existing persisted species field, keeping guide matching reliable without a database migration.
- Icon selection (strip or full picker) sets the matching plant type by default. A visible **Match icon and plant type** switch controls both directions.
- **Use a different type** opens the type chooser while preserving artwork. Its matching option can update both; Cancel leaves the original matching preference intact.
- Existing edits with different types/artwork retain their independent selection. Custom plant-type text is supported; scientific names are secondary in search results.
- Plant detail uses the common name when recognized. The guide button remains available for every plant.

## Room shelves — implemented (2026-11-14)

- Room screens now default to oak shelves, with a Shelves/List switch. List retains due-date sorting.
- Imported the original transparent 2172×724 shelf into `Assets.xcassets/Shelves/oak_shelf`. Its transparent margins are cropped only by the view; the source image is unchanged.
- Existing plant cutouts sit on the shelf using individual pot baselines. Trailing foliage can hang over the edge. Shelves and Arrange use icons only; photos remain in lists and details. Plants without an icon use a leaf-and-pot fallback.
- Shelves use three columns at standard phone widths, two on narrower screens or for larger text, and one for accessibility text with unrestricted plant-name wrapping.
- Touch and hold to drag plants on the room shelves. Arrange shows the same numbered shelf groups, drag targets, and earlier/later arrow controls; Done commits its draft and Cancel discards it. Order is saved per room on this device; it does not sync through Supabase. New plants append, deleted plants disappear, and watering no longer shuffles positions.
- Add Plant from a room preselects that room. Empty rooms have an Add a plant action.
- Added 7 unit regressions and 2 UI regressions. All 7 model checks passed in a standalone Swift assertion runner; Swift syntax and diff checks passed. Simulator UI verification remains pending because the execution environment cannot run the full Xcode/Simulator workflow.

## Shelf artwork tuning (2026-11-14)

- Audited all 24 original cutouts. Each icon now defines the visible pot's bottom and horizontal center plus its relative display scale. String of Pearls anchors at the actual pot (0.690 of image height), instead of a hanging strand.
- Shared contact depth is nearer the front of the oak surface; trailing foliage can extend below it. Monstera remains prominent, with smaller succulents and trailing plants scaled down for a believable collection.
- Standard available width of 320 points or more supports three plants. Narrower displays and larger text retain fewer columns for readable labels. Shelf order and the database schema are unchanged.
- Removed photo rendering from shelves and Arrange; photos still appear in lists/details. Form copy explains the distinction.
- Inspected native macOS component previews of all 24 icons at three per shelf. Nine standalone geometry/order regression checks passed. Full iOS Simulator verification remains pending.

## Depth, accents, and direct arrangement (2026-11-14)

- Plant silhouettes have a faint shadow offset right/down (3/4 points, 5-point blur, 18% black). Shelves have a slightly wider underside shadow (3/5 points, 6-point blur, 20% black).
- Green remains the action/care color. Adaptive oak tones appear in Learn number badges, lesson icon backgrounds, and Arrange shelf headings.
- Direct shelf dragging reorders on hover and saves immediately. A private, same-process drag type prevents unrelated external drops. Arrange keeps a separate draft; arrows and VoiceOver actions also move plants across shelf boundaries. Reordering honors Reduce Motion.
- 11 layout/reordering checks passed. Updated UI regression coverage covers the common-name picker and Arrange grouping/save behavior. Modified views passed an isolated iOS SDK type check using a test State wrapper because the macro/Simulator service is unavailable here. Native macOS component previews were visually inspected. Full touch-drag and UI execution still need iOS verification.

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

## Field Guide content pass — 2026-11-14

Completed 48 sourced Light and Water lessons for all 24 plants. The annotated plate is now Identifying features, with three care lessons below it; no duplicate Identify essay. Reviewed anatomy and health text, corrected plant-specific guidance, and revised all 10 care tips. Reminder and care interval labels now prompt soil checks; due-date calculations are unchanged. See [content review](../4-content-review/FIELD_GUIDE_CONTENT_REVIEW.md) for sources, corrections and scope. Artwork and hotspot botanical verification remain pending; the iOS functional pass is deferred at the user's request.
