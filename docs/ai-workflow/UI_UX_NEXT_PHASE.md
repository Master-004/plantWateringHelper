# Next UI/UX phase

Status: items 1–5 have now been implemented locally. See [implementation notes](UI_PASS_IMPLEMENTATION.md) and [artwork queue](../4-content-review/ARTWORK_QUEUE.md). The following remains the design/acceptance reference; native interaction QA is pending. The owner asked for room presets/nicknames, a zoom fix, an expanded daily learning experience, a redesigned calendar, compact themed reminders, and the remaining gameplan work. Exact layouts and preset names below are recommendations, not previously accepted final designs.

## Priorities

| Order | Work | Reason | Data impact |
|---|---|---|---|
| 1 | Bound guide zoom and pan | Confirmed interaction bug can lose the image | None |
| 2 | Room presets and House cards | Improve the primary navigation and home identity | Optional `rooms.kind` migration for synced presets |
| 3 | Learn: daily expanded tip + read history | Put useful content on screen without an extra tap | Local account-scoped progress first; sync optional later |
| 4 | Calendar: month + clear care agenda | Separate history from predicted checks | Presentation only |
| 5 | Settings: compact reminders, muted green controls | Reduce visual weight and preserve familiar interaction | Presentation only unless adding new scheduling behavior |
| Parallel backlog, separately scoped | Plant request intake and fulfillment | Captures catalog demand | New request table and endpoints, see request spec |

The owner previously deferred the full iOS test pass; keep it visible rather than calling it completed. Run targeted interaction checks for each change when a Simulator/device is available. No reason to delay the new zoom fix for an unrelated full regression run.

## Shared visual direction

Cream or warm neutral backgrounds, strong dark text, forest green for actions and care, oak as a small supporting accent. Keep green; do not spread wood texture across every screen. Use consistent card corners, spacing, secondary text and icon weights. Make the most important task visible before decorative art. Keep 44-point touch targets, text alternatives, large-text layouts, dark-mode contrast and Reduce Motion. Native controls can use the app’s muted tint without replacing all of them with bespoke controls.

## 1. Guide zoom: fix containment first

**Confirmed in source:** `Views/Learn/FieldGuide/BotanicalPlate.swift`, `AnatomyExplorerView.zoomArea`, `pan`, `magnify`, and `setScale`. The drag handler accumulates unbounded offsets. Zoom-out only resets translation at 1×, so an offset that was valid at 4× can remain offscreen at 2×. `.clipped()` controls drawing, not pan limits. Both anatomy and health explorers share this implementation.

**Desired behavior:** at fit scale, the complete plate is centered and cannot be dragged away. When enlarged, pan only across the image’s extent, with no persistent empty region beyond its edges. Letterboxing for a plate that does not fill the viewport is expected; its shorter axis remains centered until the scaled image exceeds that axis. Double-tap restores fit; a visible Fit image control gives a recovery path. Markers and leader lines remain aligned and tappable.

**Recommended implementation:** start with a small geometry-based fix, not a guide rewrite. Calculate the actual aspect-fit image rectangle, not the enclosing GeometryReader frame. With viewport `(Vw,Vh)`, image aspect ratio `r`, fitted width is `min(Vw, Vh*r)`, fitted height is width/r. At scale `s`, clamp centered offsets to `±max(0,(fittedWidth*s−Vw)/2)` and `±max(0,(fittedHeight*s−Vh)/2)`. Apply during drag, pinch updates, pinch end and programmatic zoom; reconcile saved drag offsets so the next gesture cannot restore a stale translation. Recompute when rotation, safe area, toolbar or explanation-panel size changes. Keep zoom range 1…4 unless usability testing warrants changing it.

If simultaneous gesture handling remains brittle, a contained `UIScrollView` wrapper is an alternative: measured hosted image bounds, fit/min and max scales, centered insets and disabled boundary bounce. Do not merely disable scrolling on the parent or clip harder. Apple documents the distinction between [content size, offset, zoom and bounce](https://developer.apple.com/documentation/uikit/uiscrollview).

**Acceptance:** portrait and landscape plates, anatomy and health; drag hard in every direction at 1×/2×/4×; pinch smaller after reaching an edge; double-tap/Fit recovery; change selected label or rotate while zoomed; marker taps, VoiceOver zoom actions and Reduce Motion. Pure geometry tests cover zero movement on short axes and re-clamping after scale/viewport changes. Device gestures verify what geometry tests cannot.

## 2. Rooms and House

**Confirmed:** `HouseView.roomsSection` renders two-column room buttons through `RoomTile` in `Views/Shared/Components.swift`. `Room` currently stores only `id` and `name`. Rooms are free text, and CRUD uses simple alerts in `SettingsView.swift`. The shelf destination is already implemented; improve the entry cards without redoing shelf positioning.

**Proposed design:** a coherent room-symbol set: Living room, Bedroom, Kitchen, Bathroom, Office, Balcony, Sunroom, Other. Start with SF Symbols or a small consistent vector set; custom warm illustrations can follow if symbols do not provide enough character. Avoid mixing emoji, photos and realistic room paintings in one grid. Presets are visual categories only: Bathroom does not guarantee humidity, and Sunroom does not establish light or a watering interval.

Room creation becomes Choose room type → optional nickname → preview/save. The display name defaults to the preset label, with a nickname such as “Sunny corner” taking precedence. Allow more than one room of a type; retain the current per-user unique display-name rule and explain conflicts. Offer Other/Custom so people can create a greenhouse, shelf or arbitrary zone. Editing changes name and icon together without changing the room UUID or losing shelf order.

House hierarchy: compact “Check soil” summary first, then spacious room cards with a consistent icon area, name, plant count and a readable “2 checks due” label when useful. Keep care actions out of the room card itself; opening the card leads to its shelves. Provide a visible Add room affordance and support empty rooms even when the user has no plants. At large text sizes use a single column. “No Room” remains a clear grouping with a distinct neutral symbol; it is not a saved room preset.

**Data recommendation:** add a nullable stable `rooms.kind` text value with a controlled app vocabulary; keep `rooms.name` as the existing display name/nickname rather than adding a competing nickname column. Old rooms remain unchanged with `kind = null` and a generic symbol until the user chooses. Use tolerant decoding for unknown future kinds. Do not infer a room’s type from its name or mass-rename existing rows. Update Room DTOs/backend selections, new-room entry points in Add/Edit, CRUD, and RLS-preserving migrations. For a mockup only, no migration is necessary; local UUID-keyed kind preferences are possible but would not sync and are not the recommended final behavior.

**Acceptance:** existing names and plant ownership preserved; duplicate preset categories with distinct names; custom/unknown kinds; rename without reordering shelves; room deletion still moves plants to No Room; empty rooms reachable; long names and accessibility text.

## 3. Learn: a useful daily lesson

**Confirmed:** `Views/Learn/LearnView.swift` is a numbered tip link list. Reading requires another screen. `Model/Tip.swift` loads ten bundled records with integer ID, title, summary, body and optional link. No read state, daily selection or illustration field exists. The latest editorial pass improved the copy; the owner still finds the experience basic.

**Proposed screen:** “Today’s plant lesson” followed by the full tip, one purposeful graphic or diagram, a short practical exercise, a takeaway and source link. Keep it readable on one scrollable page rather than forcing everything into a tiny card. “Mark as read” is explicit; opening or scrolling does not silently mark a lesson read. Beneath it: View all lessons and the Field Guide entry. Completed lessons remain available in the library.

Examples of useful visuals: wet/damp/dry pot cross-section with plant-specific caveat; direct versus filtered light; drainage inside a cover pot. Use native/vector diagrams for simple concepts and reserve generated botanical art for imagery that benefits from it. No decorative graphic is better than one that suggests a universal moisture depth or diagnoses yellow leaves. If four shared-care assets are expected, inventory them first: current enum names only `care_light`, `care_water`, `care_health`; the normal health-card route bypasses the generic illustration helper, so `care_health` also needs placement work. Do not invent a fourth ID or claim it is wired.

**Daily/read rules:** pick one unread tip per local calendar day, persist the chosen tip/day and preserve it through relaunches. Do not randomly rotate on every render. Once marked read, it remains today’s completed lesson; “Read another” is an optional explicit action that advances through unread lessons. Tomorrow choose from unread records. When all ten are read, show a completion state, the library and Field Guide; do not automatically reset and repeat them. New tips become eligible without clearing prior progress. Use stable IDs, never list indices; add content versions if significant rewrites should become eligible again.

Start with account-scoped local progress, cleared from the visible session on sign-out and stored separately for different accounts; state that it does not sync across devices. If sync becomes required, use a separate owner-isolated `tip_progress` table keyed by owner and stable tip ID, not fields on plants. Content stays bundled initially, so adding more tips still requires a release. Remote tips and progress sync are later choices.

**Acceptance:** same-day relaunch; day rollover while app is open; all-read and empty-content states; explicit unread/reset action in the library; newly added tips; account switching; offline reading; graphic alt text and large text. Expand tips with researched teaching value rather than padding every body to an arbitrary length.

## 4. Calendar: care context before a legend

**Confirmed:** `Views/Calendar/CareCalendarView.swift` uses filled/hollow dots on dates, green droplet labels in the selected-day rows, and a separate three-line key. Today and selection compete for styling when they coincide. The view shows logged watering and projected checks; predictions change after care edits. The exact visual redesign needs an on-device review; dislike of the droplet is the owner’s design feedback, not a correctness defect.

**Proposed hierarchy:** calm month header with previous/next and a visible Today action; a sparse month grid; a selected-day agenda with explicit “Soil checks” and “Watered” group headings. Each agenda row uses a small plant thumbnail, plant name, room and a compact text status. The user's photo can remain in this list, consistent with detail/list behavior. Let the headings communicate meaning rather than a prominent green droplet on every row.

Use two restrained date markers consistently: filled dot for logged watering, outlined dot for projected soil checks. Show a compact inline key next to the month or a Help affordance; keep the full explanation out of a visually separate large section. Group/cap visual dots and show a count when needed; accessibility announces complete counts. Distinguish selected date with an outline/background and today with weight or a small indicator so both remain identifiable on the same day. Off days get a subtle treatment and an explanatory caption only when relevant. Status must not rely on color alone.

Do not visually present projected checks as guaranteed future waterings. Beyond the current projection horizon, say “No projected checks shown” rather than implying no future care is needed. Retain history navigation, user calendar/time-zone behavior and existing off-day calculations. Keep this first redesign read-only to avoid expanding into calendar-based care editing.

**Acceptance:** today selected vs another date; previous months with history; month boundaries, first weekday and local calendar behavior; many plants, empty selected day and dates outside the prediction horizon; off days; all watered; Dynamic Type and VoiceOver counts. Avoid lazy grids inside List rows given the documented update crash.

## 5. Settings: compact, themed reminders

**Confirmed:** `Views/Settings/SettingsView.swift` lays out seven rows with weekday, inline DatePicker and Toggle. `ReminderDayRow` does not explicitly tint its switch. It intentionally keeps the same subview structure while enabled/disabled to avoid a previous update crash. Row size on a particular device still requires visual measurement.

**Proposed design:** keep one compact row per weekday, show an abbreviated time or Off, and expose time editing in a focused sheet or detail row only when tapped. Use a grouped “Reminders” section with one short explanation and notification permission status. Native switches use the existing app forest-green tint, validated in both appearances. Preserve accessible size and labels; do not shrink a switch via scaleEffect just to make it look smaller. Keep Account and Room management below this compact section. Debug pending notifications can move behind a debug-only disclosure.

A common reminder time with per-day overrides is a possible later convenience, not necessary for the first visual cleanup. Existing storage has seven weekday time/enabled records; do not invent a global scheduling field or change them silently. If a bulk Set all time action is added, give it a clear save boundary and handle partial/backend failures.

Clarify the existing concepts: off-day due-date display may move a check earlier, while notification planning can roll a reminder to the next enabled day. Read `CareSchedule.swift` and `ReminderPlanner.swift` before editing explanatory copy. Do not change scheduling algorithms as part of reducing row size. Use “checks” rather than telling users they must water on a reminder day.

**Acceptance:** enable/disable and time edits preserve values, permissions denied/re-enabled, saving failures, VoiceOver identifying weekday and time, large text, dark appearance, no unstable row swapping, account sign-out/in and rescheduling.

## Remaining gameplan work, reconciled

Already implemented: shelves and arrangement, icon/type matching, visible guide info action, Light/Water lesson copy and source pass. Do not put these back on the unfinished list.

Still pending or not verified at the current revision:

- Full native Xcode build and targeted UI/device checks, followed by the demo run-through including two-account data isolation. Historical 52/52 counts in the gameplan refer to an earlier build, not this revision.
- Botanical verification of artwork/115 hotspot labels and health illustration accuracy; current source-checked text does not certify generated imagery.
- Locate/import the six pest studies and confirm the intended four shared-care assets. Current lesson hooks cover three shared-care names; pest UI and any fourth shared illustration need an explicit content/integration scope.
- Review symptom cards with the owner; the older health review document is a historical snapshot, so use the current JSON and latest content review when checking wording.
- Plain-language backend errors rather than raw errors; complete current setup/README instructions and spec/ADR catch-up for native Google sign-in and stricter database rules.
- Physical iPhone/demo preparation. Verify current account/signing/hosting limits instead of treating dated setup notes as permanent facts. Keep the project's presentation date (Dec 8, 2026) visible if still relevant to the owner.
- Persisted explicit species identity, if the catalog grows beyond exact-name matching; safe cleanup of retained photo objects after ambiguous failures; shelf ordering sync only if wanted. These are follow-up architecture items, not blockers for this UI pass.

Start with item 1, review before/after behavior, then implement one screen at a time. Avoid a simultaneous redesign of every tab: focused review makes consistency and regressions easier to judge.
