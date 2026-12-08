# Plant Watering Helper — Project Spec

Toby Alder · Project 2, Option 2 (own full-stack app) · Demo: December 8, 2026

Written with the *to-spec* template (Problem → Solution → User Stories → Implementation Decisions → Testing Decisions → Out of Scope → Further Notes), as a record of decisions already made. Vocabulary follows [GLOSSARY.md](../../GLOSSARY.md); lasting decisions are in [docs/2-design/adr](../2-design/adr/). Screen-by-screen detail and the demo checklist are in [SPEC.md](../2-design/SPEC.md).

**Course checklist:** problem → *Problem Statement* · users → *Problem Statement* and ADR 0002 · entities → *Implementation Decisions: Data* · create/read/update/delete → *Implementation Decisions: CRUD* · hosting → *Implementation Decisions: Hosting* · deploy URL, run steps and placeholder secrets → [README](../../README.md).

## Problem Statement

I own indoor plants and I lose track of them. I forget when I last watered each one, or I water everything on a fixed schedule because that's easy to remember, even though a plant in a dim bedroom dries far more slowly than one on a sunny sill, and my own week is irregular. Most houseplants that die from my care die from too much water, not too little.

Generic reminder apps don't know anything about plants. Plant apps push care databases, weather and social feeds I don't need, and still tell me *to water* on a date rather than telling me *to check*. I want something that knows my plants, fits my week, nudges me to check the soil, keeps an honest history so I can tune each plant's interval, and teaches me what each plant actually needs.

**Users:** one person per account, the owner of the plants. The main persona is a college student with an irregular schedule and 5–20 indoor plants across a few rooms, who knows each plant roughly but not expertly. Shared households are deliberately not supported ([ADR 0002](../2-design/adr/0002-single-owner-no-households.md)).

## Solution

**Plant Watering Helper** is a SwiftUI app for iPhone and iPad, backed by a hosted Supabase project. Its one rule: **check the soil, not the calendar.** Each Plant has a Watering Interval; the app derives its Due Date from its Waterings and Postponements and treats that date as a prompt to check, not an order to water.

- **House** shows what needs me today (Needs Water, labelled *Check soil*) with one-tap **Water** and swipe-to-postpone, plus my Rooms as cards with a mini shelf of their plants.
- **Rooms** show plants standing on oak shelves that I can rearrange like the iPhone Home Screen.
- **Plant detail** shows the next soil check, Water / Postpone / Watered earlier, Care History, and a link to that species' Field Guide.
- **Calendar** shows past Waterings, Projected Due Dates for 30 days, and Off Days.
- **Reminders** arrive once per day at my Reminder Time, never on an Off Day, listing the plants to check.
- **Learn** teaches care: a daily Care Tip, pests and care problems, and a Botanical Field Guide of 24 Field Guide Species with Anatomy Labels, Care at a Glance and Symptom Cards.
- **Plant Requests** let me ask for a plant type the app doesn't have yet.
- **Sign in with Google**; every account only ever sees its own data.

## User Stories

**Account and access**
1. As a plant owner, I want to sign in with my Google account, so that I don't have to create and remember another password.
2. As a plant owner, I want my plants saved to my account, so that they're still there after I reinstall the app or change phones.
3. As a plant owner, I want to be sure nobody else can see my plants, rooms, photos or requests, so that my data stays private.
4. As a plant owner, I want to sign out, so that someone else can use the app on this device.
5. As a grader or new user without a backend, I want the app to open sample plants, so that I can explore it without setting anything up.

**Plants**
6. As a plant owner, I want to add a plant with a name, so that I can start tracking it.
7. As a plant owner, I want to set how often to check its soil (1–60 days), so that reminders match that plant.
8. As a plant owner, I want to say when I last watered it when I add it, so that its first Due Date is right from day one.
9. As a plant owner, I want to choose a Plant Icon from 24 illustrations, so that each plant is recognisable at a glance.
10. As a plant owner, I want choosing an icon to set the plant type for me, so that I don't have to enter it twice.
11. As a plant owner, I want to search plant types by everyday name, so that I don't need to know botanical names.
12. As a plant owner, I want to keep a decorative icon that differs from the real plant type, so that I'm not forced to pick artwork that matches.
13. As a plant owner, I want to type my own plant type when it isn't listed, so that unusual plants still fit.
14. As a plant owner, I want to set a Light Need and notes, so that I remember where it's happiest and anything special about it.
15. As a plant owner, I want to add a photo from the camera or library, so that I can see my actual plant.
16. As a plant owner, I want to edit any of a plant's details later, so that I can correct mistakes or adjust its interval as I learn.
17. As a plant owner, I want to delete a plant with a confirmation, so that I don't remove one by accident and its history and photo go with it.

**Daily care**
18. As a plant owner, I want House to open on the plants that need a soil check today, most overdue first, so that I know what to do right away.
19. As a plant owner, I want to log a watering with one tap, so that recording care is effortless.
20. As a plant owner, I want a short watering-can animation when I water, so that logging feels rewarding (and skipped with Reduce Motion).
21. As a plant owner, I want to postpone a plant 1–14 days when its soil is still damp, so that I don't overwater it just because a date arrived.
22. As a plant owner, I want to log a watering I did earlier, with a date, time and note, so that the history stays accurate when I forget to tap Water.
23. As a plant owner, I want to see a plant's Care History, so that I can see how often it really needs water and tune its interval.
24. As a plant owner, I want to edit or delete a watering or postponement, so that mistakes don't distort the Due Date.
25. As a plant owner, I want an "All caught up" state, so that I know nothing needs me today.

**Rooms and shelves**
26. As a plant owner, I want to group plants into Rooms, so that the app mirrors my home.
27. As a plant owner, I want to pick a room from a fixed set of types (Living Room, Bedroom, Kitchen…), so that each room gets a fitting icon without guessing.
28. As a plant owner, I want a second room of the same type to be numbered automatically ("Bedroom 2"), so that names never clash.
29. As a plant owner, I want to see each room's plants standing on oak shelves, sized so a Monstera looks bigger than an Echeveria, so that browsing my plants feels like looking at my shelves.
30. As a plant owner, I want to touch and hold to rearrange plants, like the iPhone Home Screen, so that the shelves match where my plants really sit.
31. As a VoiceOver user, I want Move earlier and Move later actions, so that I can rearrange without dragging.
32. As a plant owner, I want a list view of a room sorted by due date, so that I can scan it quickly.
33. As a plant owner, I want deleting a room to move its plants to No Room, so that I never lose plants by deleting a room.

**Schedule and reminders**
34. As a plant owner, I want one daily reminder time, so that I check plants at a moment that suits me.
35. As a plant owner, I want to switch off days I can't water (Off Days), so that no Due Date or reminder lands on them.
36. As a plant owner, I want a Due Date that falls on an Off Day to move a day earlier when possible, so that plants are checked early rather than late ([ADR 0004](../2-design/adr/0004-off-days-move-due-date-earlier.md)).
37. As a plant owner, I want a different time on some days, so that weekends can differ from weekdays.
38. As a plant owner, I want one grouped notification per day ("Check soil for Fern and Pothos"), so that I'm not buzzed once per plant.
39. As a plant owner, I want overdue plants to stay on House rather than notify me repeatedly, so that reminders don't nag.
40. As a plant owner, I want a calendar of past waterings and upcoming soil checks for 30 days, so that I can plan around my week.

**Learning**
41. As a plant owner, I want a short daily lesson with a picture, so that I learn something useful a little at a time.
42. As a plant owner, I want a lesson marked read when I reach its end, so that I don't have to tap a button to record it.
43. As a plant owner, I want to bookmark lessons, so that I can come back to them later.
44. As a plant owner, I want a Field Guide entry for each of 24 common houseplants with a labelled botanical plate, so that I can identify parts of my plant.
45. As a plant owner, I want Care at a Glance at the top of the Light and Watering lessons, so that I know in one look what my plant needs.
46. As a plant owner, I want plant health pages that show what a sign can look like and what to check, without claiming a diagnosis, so that I investigate before changing care.
47. As a plant owner, I want pests and common care problems explained with what to look for, so that I can spot trouble early.
48. As a plant owner, I want my plant's page to link straight to its Field Guide entry, so that care advice is one tap away.

**Plant requests**
49. As a plant owner, I want to request a plant type the app doesn't have, so that it can be added in a future update.
50. As a plant owner, I want to see each request's status, so that I know whether it's planned or available.
51. As the app's owner, I want to review and update requests in the Supabase dashboard, so that I don't need to build an admin app.

**Reliability and devices**
52. As a plant owner, I want changes to appear instantly and be saved in the background, so that the app feels fast.
53. As a plant owner, I want to be told when a change couldn't be saved, with the screen restored to what's saved, so that I can trust what I see.
54. As a plant owner, I want the app to work on iPad with layouts that use the space, so that I can use either device.
55. As a plant owner using large text or Reduce Motion, I want layouts and animations to adapt, so that the app stays usable.

## Implementation Decisions

**Hosting and stack** ([ADR 0003](../2-design/adr/0003-swiftui-supabase-xcode-install.md))
- SwiftUI app (iOS 17+, universal iPhone and iPad). Backend is a **hosted Supabase** project: Postgres, Auth and Storage on the public internet. No custom server, no local database.
- Why this stack: Supabase gives a real hosted Postgres with row-level security, Google sign-in and file storage without running servers; SwiftUI gives a native iOS app with notifications and gestures. The free tiers cover the project.
- Sign in with Google through Supabase Auth: Google's native sheet (ID token) when an iOS client ID is configured, else the OAuth web flow with a URL-scheme redirect.
- Configuration comes from an untracked `Secrets.xcconfig` (Supabase URL, publishable key, Google client ID). Without it, the app runs in an offline demo mode with sample data. Only the publishable key ever ships in the app.
- Installed from Xcode with free provisioning (reinstall within 7 days of a demo).

**Data** (all tables: `owner_id` defaulting to the signed-in user, row-level security `owner_id = auth.uid()`)
- **rooms:** name (1–40, unique per owner ignoring case), `kind` (one of eight room types; unknown values tolerated).
- **plants:** optional room (deleting a room sets it to null → No Room), name (1–40), species/plant type (≤ 60), Light Need, Watering Interval (1–60 days), notes (≤ 1000), photo path, Plant Icon name.
- **waterings:** plant (cascade delete), `watered_at` (never in the future), note.
- **postponements:** plant (cascade delete), created time, days (1–14), note.
- **reminder_days:** seven rows per user (weekday, time, enabled), created by a trigger at sign-up.
- **plant_requests:** client-generated id, common name (1–120), optional botanical name and notes; status, operator update and release fields set only by the server. Owners may insert and read their own; no update or delete. A trigger fills server fields and limits each user to 5 per day.
- **Storage:** private `plant-photos` bucket, one folder per user; each new photo is a new object, the old one removed after the plant points at the new one.
- **Not stored:** Last Watered, Due Date and Projected Due Dates are derived on the device ([ADR 0001](../2-design/adr/0001-due-date-derived-from-waterings.md)). Field Guide, lessons, Care Tips and care problems ship in the app. Shelf order and lesson progress stay on the device.

**CRUD**
| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Plant | Add plant (+ optional first Watering, + photo) | House, Room, Plant detail, Calendar | Edit plant | Plant detail → confirm (cascades history and photo) |
| Room | House **+**, Settings → Rooms, or from the plant form | House cards, shelves, Rooms list | Change its type (name follows) | Swipe → confirm; plants move to No Room |
| Watering | Water, or Watered earlier | Care History, Calendar | Edit date/time/note | Delete |
| Postponement | Swipe on House, or Postpone | Care History | — | Delete |
| Reminder day | Trigger at sign-up | Settings | Time, day chips, per-day times | — |
| Plant Request | Request form | Settings → Plant requests | Operator only | Operator only |

**Core rules**
- **Due Date** = last watering + interval (or creation date if never watered), pushed later (never earlier) by a later Postponement, and moved off Off Days (earlier when possible, never on or before the last watering). Full formula in [SPEC.md §6.1](../2-design/SPEC.md).
- **Reminders** are recomputed on launch, foreground and every change: one notification per day that has plants due, at that weekday's Reminder Time, skipped if the time has passed; overdue plants are not re-notified (at most ~30 pending, under iOS's 64).

**App architecture**
- One observable store holds the signed-in user's data and every action; views read it. Each action updates memory immediately, then goes through a serial write queue to Supabase. On failure: a "Not saved" message and a reload of saved data, discarding stale responses from an older session or edit.
- Room shelves: plants drawn in one layer over measured shelf slots so a dragged plant keeps its identity across shelves; size groups (small/medium/large) with pot widths matched from measured artwork.
- Field Guide content (plates, labels, lessons, Care at a Glance, Symptom Cards) lives in bundled data files, not in the images, and is marked draft pending botanical review. Health content uses "can be linked to" wording and never claims a diagnosis.
- Visual language: cream background, forest green for actions, oak for headings and structure, water-blue only for "watered".

## Testing Decisions

- **What makes a good test here:** it checks behaviour a user would notice through a public interface (a Due Date, a reminder plan, a shelf order, what a screen shows), not internal details, so refactors don't break it.
- **Seams (existing, kept to as few as possible):**
  1. **Pure model logic**, tested with Swift Testing: Due Date and Off Day rules, Projected Due Dates, the reminder planner, shelf layout and ordering, room naming, lesson progress, Care at a Glance and Field Guide content, plant requests, form validation.
  2. **The store with a fake backend**: write-queue recovery, photo replacement, stale-response handling.
  3. **The whole app in offline demo mode**, driven by XCUITest smoke tests with launch arguments: every tab, add/edit/delete, watering, postponing, rooms, shelf editing, Learn, Field Guide, plant requests, and regression tests for past bugs (the guide-lesson navigation bounce, rapid reminder toggles, List layout crashes).
- **Prior art:** `CareScheduleTests` and `ReminderPlannerTests` for rules; `ReliabilityTests` for the store; `SmokeTests` for UI. About 97 unit tests and 23 UI tests.
- **Practice:** run only the tests that cover a change; add a regression test whenever a bug recurs; content tests guard wording (no diagnosis claims, every lesson picture present).
- **Manual:** the 14-step demo checklist in [SPEC.md §10](../2-design/SPEC.md) on a real phone with a real account, including a second account seeing none of the first's data.

## Out of Scope

- Shared households, invites, "watered by" ([ADR 0002](../2-design/adr/0002-single-owner-no-households.md)).
- Weather-based schedules, a plant-care database or plant-identification API; the user sets each interval.
- Telling the user *to water*. The app prompts a soil check; it never decides for the plant.
- Diagnosing plant problems from a picture or symptom.
- Offline editing and sync; the signed-in app needs a network.
- Push (server) notifications; reminders are local.
- Multiple photos or photo history per plant.
- Free-text room nicknames (rooms are fixed types, numbered when repeated).
- A desktop admin app for plant requests (the Supabase dashboard is enough), and shipping requested plants without an app update.
- TestFlight / App Store distribution, Android, a web app.
- The Home Screen widget (built separately on the `widget` branch; not part of this release).

## Further Notes

- **Content status:** the 24 plates, 115 Anatomy Labels, 86 Symptom Cards and 24 Care at a Glance summaries are draft, pending botanical review; sources are cited per lesson (mostly university extension services).
- **Artwork:** botanical plates, health plates, pest and care illustrations were generated for the project and reviewed for accuracy of labelling, not botanically certified.
- **AI assistance:** design was stress-tested with Claude Code using the grill-with-docs process ([PROCESS.md](PROCESS.md)), and Claude Code and Codex helped implement and test the app. Decisions, review and direction were mine.
- **Demo:** see [SPEC.md §10](../2-design/SPEC.md) for the checklist; offline demo mode (`-skipSignIn`) is the fallback if the network fails.
