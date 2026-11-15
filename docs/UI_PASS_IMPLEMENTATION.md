# Implemented UI pass

Implemented locally; native iOS interaction verification remains pending. Plant requests and the desktop queue remain planned, not built.

- **Guide:** bounded pan using the actual fitted plate dimensions; bounds re-clamp through pinch and viewport changes; visible Fit image action. Applies to anatomy and health.
- **House/rooms:** quieter symbol-based cards, eight room presets, optional nicknames, one-column large-text layout, Add room directly from House, and a shared editor in Settings and the plant form. Existing room UUIDs/names and shelves are preserved.
- **Learn:** expanded daily tip with a practical prompt, source and illustration; explicit Mark as read, Read another, completed state and library. Stable day selection/read IDs persist locally per authenticated account UUID, not globally across users. They do not sync across devices.
- **Calendar:** Today action, quiet filled/outline markers, compact key, plant thumbnails, separate Soil checks and Watered sections, and an explicit projection-horizon message. No care algorithms changed.
- **Settings:** compact weekday rows, focused save/cancel time sheet, muted forest switches and accessibility-size layout. Global controls inherit the same botanical tint.
- **Info navigation:** recognized saved types open their guide directly. Missing/unsupported types show Set plant type, which opens Edit plant. Decorative icons do not choose a guide.
- **Artwork:** all four shared-care and six pest studies imported, checksum/dimensions checked, and connected to Learn/the matching guide lessons. No required images remain missing in those packs; review and optional artwork work are recorded in the artwork queue.

## Supabase rollout

New file: `supabase/migrations/20261115000000_room_kind.sql`. It adds nullable room visual metadata without changing ownership policies or existing names. **It has not been applied to the live database in this session.** The app catches only the precise missing-kind schema error and retries room writes using the legacy shape, retaining the category on this device. Apply the migration through the normal database process to sync newly saved categories. Categories created before migration can be saved again to sync them. Other database errors retain normal save/reconciliation behavior.

## Verification

- 85 standalone core/guide/presentation assertion bodies passed, covering care/reminders, reliability, shelf order, guide content, zoom bounds, read progression and legacy/future room decoding.
- All current app Swift files passed isolated iOS SDK type checking with cached dependency modules. Observation/State macro services were substituted for that compiler check; this is not a full native app build.
- Native macOS component preview inspected for room-card sizing, typography and care-art placement. It is not an iPhone screenshot or Simulator interaction test.
- Targeted UI test sources updated for room presets, explicit type setup, daily read state, Fit image and pest navigation. Device/Simulator execution still needs to confirm gestures, navigation, sheet behavior and layout in both appearances.
- Artwork import checks validate actual checksums/dimensions against both source manifests. No live database migration, remote publication or push occurred.

## Next verification on iPhone/Xcode

1. Build/run, open both guide viewers, zoom/drag to every edge, reduce zoom, rotate, select labels and Fit image.
2. Add/rename a preset room from House, Settings and Add plant; check empty rooms, nickname validation and existing shelf order. Exercise pre/post migration persistence with two devices when migration is deployed.
3. Mark a lesson read, relaunch, change accounts, inspect the library and all ten new art placements.
4. Open info for a known type and for an unsupported type; set the latter in Edit and reopen its guide.
5. Check Calendar dates/history and compact reminder time save/cancel, large text, VoiceOver and dark appearance.
