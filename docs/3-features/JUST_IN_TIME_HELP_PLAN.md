# Just-in-time help — plan

> **Built** (2026-12-06, merged into `main` 2026-12-07). Changes from the plan: tips show as a **spotlight**, not popovers: the page dims, the control stays lit and usable through a cutout, and the tip card sits beside it (dismiss with the X or by tapping the dim; one tip per screen visit). Tip 1 lights the first due plant's whole row, so it can be swiped and postponed right there, and waits until the reminders card is gone; tip 4 (plate marker) was dropped, because the plate fills the screen and the panel under it already says "Tap a numbered marker…"; tip 3 is a spotlight, not inline. Covered by `TipsTests.testJustInTimeTips`.

**Goal:** people always know what they *can* do, without a tutorial. Teach each feature at the moment it becomes useful, once, then get out of the way. Never block the app with onboarding.

## Principles
1. **No up-front training.** The app opens straight to House (or sign-in). No carousel, no forced tour.
2. **Right moment, right place.** A tip appears next to the control it explains, the first time that control matters.
3. **One at a time.** Never two tips on screen; never a tip on top of a sheet.
4. **Learned means gone.** A tip disappears for good when dismissed or when the person does the thing it teaches. Permanent hint text shrinks away the same way.
5. **Empty states teach.** An empty screen says what goes there and offers the one button to start.
6. **Ask for permission with a reason.** Explain reminders before iOS asks.

## Tool
Apple's **TipKit** (iOS 17+, already the app's minimum): popover and inline tips with rules ("show after X happened"), events ("hide once Y happened"), display frequency, and built-in "never show again" state. It matches the system look and works with VoiceOver and Dynamic Type. Styled to the app (oak icon, cream card).

## Proposed tips
| # | When | Where | Tip | Gone when |
|---|---|---|---|---|
| 1 | First time a plant is due on House | Popover on its **Water** button | "Check the soil first. Still damp? Swipe left to postpone instead." | They postpone once, or dismiss |
| 2 | First visit to a room with 2+ plants | Popover on the shelves | "Touch and hold a plant to rearrange your shelves." | They rearrange once, or dismiss |
| 3 | First plant card opened | Inline above the **Field guide** row | "See what this plant likes: light, water and health signs." | They open a guide, or dismiss |
| 4 | First Field Guide plate | Popover on marker 1 | "Tap a number to learn that part." | They tap a marker |
| 5 | First Care history with an entry | Inline in the section | "Swipe left or tap ••• to fix a watering." | They edit or delete one |
| 6 | First plant added (reminders not yet allowed) | Card on House | "Want a nudge when it's time to check the soil? Turn on reminders." → then iOS asks | They allow or decline |

**Permanent hints that would retire once learned:** the House "Swipe left to postpone" footer (after tip 1), the shelves "Touch and hold" line (after tip 2), "Tap a numbered marker…" (after tip 4), "Tap ••• or swipe…" (after tip 5). Empty states stay as they are.

**Settings → "Show tips again"** resets everything for people who want a refresher.

## Testing
- Existing UI tests launch with tips hidden, so nothing they tap is covered.
- A new UI test launches with tips forced on and checks tips 1, 2 and 4 appear in the right place and disappear after the action.
- Unit tests for the rules (e.g. tip 1 only when a plant is due).
- The demo video can show one or two tips (e.g. tip 2 before the wiggle) to make the point.

## Order of work
1. TipKit setup, app styling, test launch switches, Settings reset.
2. Tips 1, 2 and 6 (the core habit: check soil, postpone, rearrange, reminders).
3. Tips 3, 4 and 5, and retiring the permanent hints.
4. Tests, demo video update, docs (glossary term *Tip*, spec §7).

Estimated size: tips 1, 2 and 6 about an hour each with tests; the rest about half that.
