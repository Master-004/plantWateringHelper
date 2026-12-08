# Plant Watering Helper — Project Spec

Project 2, Option 2 (own full-stack app). Presentation: **December 8**.
Vocabulary follows [GLOSSARY.md](../../GLOSSARY.md); key decisions are recorded in [docs/2-design/adr](adr/).
**Updated 2026-12-02 to describe the app as built** (UI pass, fixed room types, shelves, Field Guide, plant requests, iPad). The home screen widget is specified separately on the `widget` branch.

---

## 1. Problem

People with indoor plants forget when they last watered each one, or water on a rigid schedule that ignores how busy their week is. Generic reminder apps don't know about plants, and plant apps push care databases and weather data that an indoor-plant owner who already knows their plants doesn't need.

**Plant Watering Helper** lets a person set how often to check each plant’s soil. The app then tells them when each plant is due, at times that fit their week, and keeps an honest history so they can adjust intervals over time. Its one rule: **check the soil, not the calendar.** A due date is a prompt to check, not an instruction to water. A built-in Botanical Field Guide teaches what each plant needs.

## 2. Users

**One user per account: the owner of the plants.** The primary persona is a college student with an irregular schedule, 5–20 indoor plants spread across a few rooms, and enough experience to know each plant's rough watering needs. Shared households are explicitly not supported ([ADR 0002](adr/0002-single-owner-no-households.md)).

## 3. Goals and non-goals

**Goals (v1)**
- Full create/read/update/delete on the app's data: Plants, Rooms, Waterings, Postponements, and Reminder settings.
- Watering a due plant takes one tap from the home screen.
- Reminders fit the user's week: one reminder time (optionally different per weekday), Off Days, and one grouped notification per day.
- Plants live in Rooms shown as oak shelves the user can rearrange.
- Learn teaches care: daily lessons, pests and care problems, and a 24-species Botanical Field Guide with at-a-glance light and watering.
- Users can request plant types the app doesn't have yet.
- Backend is hosted on the public internet, and the app works end to end on a real iPhone; it also runs on iPad.

**Non-goals (v1):** see §11, *Ideas, not plans*.

## 4. Stack and hosting

| Layer | Choice |
|---|---|
| App | SwiftUI, iOS 17+, universal (iPhone and iPad), one `@Observable` `PlantStore`, Swift Concurrency |
| Backend | **Supabase (hosted)**: Postgres, Auth, Storage |
| Auth | Sign in with Google through Supabase Auth: Google's native sign-in sheet (ID token) when a Google iOS client ID is configured, otherwise the OAuth web flow with a custom URL-scheme redirect |
| SDK | `supabase-swift` and `GoogleSignIn-iOS` via Swift Package Manager |
| Bundled content | Field Guide, lessons, tips, pests and care problems as JSON; artwork in the asset catalog |
| Notifications | `UserNotifications`, local only |
| Distribution | Built and installed from Xcode onto a personal iPhone (free provisioning; reinstall within 7 days of any demo) |

There is no custom server and no local database. Changes show on screen immediately and are written to Supabase through a serial write queue; if a write fails, the app shows "Not saved" and reloads the saved data so the screen matches the server. A failed initial load shows an error with **Retry**. See [ADR 0003](adr/0003-swiftui-supabase-xcode-install.md).

Without `Secrets.xcconfig` the app runs in an **offline demo mode** with sample data (also reachable with the `-skipSignIn` launch argument). The [README](../../README.md) covers build steps, the `Secrets.xcconfig` placeholders and the demo launch arguments. Real keys are never committed; only the publishable (anon) key ever goes in the app.

## 5. Entities

Every table has `owner_id uuid not null references auth.users(id) on delete cascade`. Row-level security is enabled on every table with one policy for all operations: `owner_id = auth.uid()`.

### rooms
| column | type | rules |
|---|---|---|
| id | uuid pk | default `gen_random_uuid()` |
| owner_id | uuid | |
| name | text | required, 1–40 chars, unique per owner (case-insensitive) |
| kind | text null | room type: `living_room`, `bedroom`, `kitchen`, `bathroom`, `office`, `balcony`, `sunroom`, `other`; 1–40 chars; unknown future values allowed |
| created_at | timestamptz | default `now()` |

The app only creates rooms of the eight types; the name is the type's title, numbered when repeated ("Bedroom 2"). Rooms made before `kind` existed take their type from an exact name match.

### plants
| column | type | rules |
|---|---|---|
| id | uuid pk | |
| owner_id | uuid | |
| room_id | uuid null | FK → rooms, **on delete set null** (plant goes to No Room) |
| name | text | required, 1–40 chars |
| species | text null | ≤ 60 chars |
| light_need | enum null | `low`, `medium`, `bright_indirect`, `direct_sun`, `adaptable` |
| watering_interval_days | int | required, 1–60 |
| notes | text null | ≤ 1000 chars |
| photo_path | text null | Storage object path |
| icon | text null | one of the 24 built-in **Plant Icon** names (e.g. `monstera`, `snake_plant`); shown when there's no photo, leaf fallback if null |
| created_at | timestamptz | default `now()` |

### waterings
| column | type | rules |
|---|---|---|
| id | uuid pk | |
| owner_id | uuid | |
| plant_id | uuid | FK → plants, **on delete cascade** |
| watered_at | timestamptz | required, not in the future |
| note | text null | ≤ 280 chars |

### postponements
| column | type | rules |
|---|---|---|
| id | uuid pk | |
| owner_id | uuid | |
| plant_id | uuid | FK → plants, **on delete cascade** |
| created_at | timestamptz | default `now()` |
| days | int | required, 1–14 |
| note | text null | ≤ 280 chars |

### reminder_days
| column | type | rules |
|---|---|---|
| owner_id | uuid | composite pk with `weekday` |
| weekday | smallint | 1–7 (1 = Sunday, matching `Calendar.component(.weekday)`) |
| time | time | default `09:00` |
| enabled | bool | default `true` |

Seven rows per user are created by a Postgres trigger on `auth.users` insert.

### plant_requests
| column | type | rules |
|---|---|---|
| id | uuid pk | client-generated, so a retried send can't duplicate |
| owner_id | uuid | set by trigger to `auth.uid()` |
| common_name | text | required, 1–120 chars (trimmed) |
| scientific_name | text null | ≤ 160 chars |
| notes | text null | ≤ 1000 chars |
| status | text | `submitted`, `reviewing`, `planned`, `available`, `declined`; trigger forces `submitted` on insert |
| public_update | text null | ≤ 500 chars, written by the operator, shown to the requester |
| resolved_species_id | text null | Field Guide slug once the plant ships |
| available_in_version | text null | app version that adds it |
| created_at, updated_at | timestamptz | server-set |

RLS: owners may **insert** and **select** their own requests only; no update or delete. A `before insert` trigger fills server fields and allows at most **5 requests per user per day**. The operator manages requests in the Supabase table editor. See [PLANT_REQUESTS.md](../3-features/PLANT_REQUESTS.md).

### Storage
Private bucket `plant-photos`. Object path: `{owner_id}/{plant_id}-{version}.jpg` (lowercase); each new photo is a fresh object, and the old one is removed only after the plant row points at the new one. The Storage policy allows access only when the first path segment equals `auth.uid()`. The app shrinks photos to a 1024 px long edge at JPEG quality 0.7 before uploading.

### Not stored
**Last Watered**, **Due Date**, and **Projected Due Dates** are computed on the device ([ADR 0001](adr/0001-due-date-derived-from-waterings.md)). **Care Tips**, the **Field Guide** and **care problems** ship in the app bundle. On-device only (not synced): shelf order per room, lesson read/bookmark progress per account, and the room-type cache for servers without `kind`.

### Entity relationships
```
auth.users 1─* rooms 1─* plants        (plants.room_id nullable)
auth.users 1─* plants 1─* waterings
                      1─* postponements
auth.users 1─7 reminder_days
auth.users 1─* plant_requests
```

## 6. Core rules

### 6.1 Due Date
All dates are calendar days in the device's current time zone.

```
lastWatering   = latest watering by watered_at (may be nil)
base           = lastWatering == nil
                   ? date(plant.created_at)
                   : date(lastWatering.watered_at) + interval
latestPostpone = latest postponement whose created_at > lastWatering.watered_at
                 (or any postponement, if there is no watering)
postponedTo    = latestPostpone == nil ? nil
                   : date(latestPostpone.created_at) + latestPostpone.days
dueDate        = postponedTo != nil && postponedTo > base
                   ? nextOnDay(postponedTo)                  // "not yet" → never earlier
                   : avoidOffDays(base, after: date(lastWatering ?? created_at))

avoidOffDays(d, after a) = d is not an Off Day ? d
                         : nearest earlier day that is on and is > a
                           ?? nextOnDay(d)
nextOnDay(d)             = d, or the first later day that is not an Off Day
(if every weekday is off, nothing moves)
overdue        = dueDate < today
needsWater     = dueDate <= today
```

- A Watering clears earlier Postponements automatically, because only postponements after the last watering count.
- Taking the `max` means a Postponement can never make a plant due *sooner*.
- Changing a plant's interval takes effect right away.
- Off Days are days the user can't water, so a Due Date never falls on one. It moves a day *early* (watering early is safer for a plant than watering late) unless that would land on or before the last watering, in which case it moves later. See [ADR 0004](adr/0004-off-days-move-due-date-earlier.md).

### 6.2 Projected Due Dates (Calendar)
For each plant: `start = max(dueDate, today)`, then each next date is `avoidOffDays(previous + interval, after: previous)`, while the date is within today + 30 days. Projections are shown as estimates. Only the first one is the real Due Date.

### 6.3 Reminders
Recompute and reschedule whenever (a) the app launches or returns to the foreground, (b) a Plant, Watering, or Postponement is created, updated, or deleted, or (c) reminder settings change.

1. Remove all pending notifications with the `reminder-` prefix.
2. For each plant whose **Due Date ≥ today**, its *reminder day* is the Due Date itself (which is never an Off Day, per §6.1; as a safety net, a date that somehow is moves to the next enabled weekday). If every day is off, schedule nothing.
3. Group plants by reminder day. For each day that has plants, schedule **one** notification:
   - id `reminder-YYYY-MM-DD`, fired at that weekday's Reminder Time
   - skipped if that moment has already passed (the plant still shows in Check soil)
   - body: `"Check soil for Fern"`, `"Check soil for Fern and Pothos"`, or `"Check soil for Fern and 3 others"`
4. Tapping the notification opens the **House** tab.

Overdue plants are never re-notified. They stay in Check soil until watered or postponed. Each plant has only one real Due Date, so at most ~30 notifications are pending, well under iOS's limit of 64.

Notification permission is never requested at launch. Once the user has a plant, House shows a card ("Get a nudge to check the soil") explaining reminders; **Turn on reminders** asks iOS, **Not now** hides the card. Until permission is decided, Settings → Reminders also offers **Turn on reminders**; if it was denied, Settings links to iOS Settings.

## 7. Screens

Tab bar: **House · Calendar · Learn · Settings** (at the top on iPad). The app opens on House. Pages use a warm cream background; forest green marks actions, oak marks headings and structure, water-blue marks "watered".

| # | Screen | Contents and actions |
|---|---|---|
| 1 | **Sign in** | Leaf-and-droplet logo, **Sign in with Google**. Shown when there's no session. Without keys: "Demo version: opens sample plants." |
| 2 | **House** | **Check soil · N**: one row per due or overdue plant (photo or icon, name, "Due today" / "2 days late", room) with a **Water** button (plays the watering-can pour, then logs a Watering now; skipped with Reduce Motion); swipe left to **Postpone**. After any Water or Postpone, an **Undo** bar ("Watered Pothos · Undo") drops in from the top for 8 seconds (15 with VoiceOver); swipe it up to dismiss. "All caught up" with the resting watering can when nothing is due; a new account sees only **No plants yet · Add your first plant**. **Your rooms**: room cards (type icon, name, "3 plants · 1 to check", a mini oak shelf with the first three plants), two per row (three on iPad), **No Room** last, then a dashed **Add room** card. Floating **+** menu: **Add plant** / **Add room**. |
| 3 | **Room** | Plants stand on oak shelves, grouped small/medium/large with matched pot sizes; each shelf is as tall as its tallest plant; names and status sit under the wood. 3 plants per shelf on iPhone, 4–5 on iPad, fewer for large text. **Touch and hold a plant (or tap Edit)**: plants wiggle like the iPhone home screen, drag to reorder (the others slide, across shelves), **Done** to finish; order saves on the device. VoiceOver: Move earlier / Move later. **Shelves / List** switch (List sorts by due date). **+** adds a plant to this room. |
| 4 | **Plant detail** | Photo or icon, name, plant type only when it differs from the name. One status line ("Check soil today", "Next soil check Tue · in 2 days"). Full-width **Water** (long-press: Watered earlier…), with **Postpone** and **Watered earlier?** as text links. **Details** (room, light need, interval, notes). **Field guide** row with the species plate and "Bright indirect · Let the top dry"; unmatched plants are asked to set a type. **Care history** (blue drop for waterings) with ••• or swipe to edit or delete. Toolbar ••• : Edit, Delete. |
| 5 | **Add / Edit Plant** | Photo or icon preview, Name\*, Plant type & icon strip (all 24 illustrations; choosing one sets the plant type), **Choose plant type** search (common names first; "Can't find your plant? Request it"), custom type text, Match icon and plant type. **Care**: Room picker with "New room…", Light need, Check soil every N days (1–60), Last watered (add only). Notes. Save validates against database limits. |
| 6 | **Calendar** | Month grid with **Today**. Blue dots = waterings, oak outlines = projected soil checks (next 30 days), oak shading = days off; key under the month. Tap a day: its plants labelled **Soil check** or **Watered**; tap one for Plant detail. Read-only. |
| 7 | **Learn** | **Today's plant lesson** card (picture, title, summary, Read lesson; "X of 10 read"). Opening a lesson and reaching the end marks it read; **Next lesson** link and **Save for later** bookmark. **All plant care lessons** library (picture or topic icon, read check, Saved section). **Pests & problems**: six pests (insect close-ups from their plates) and seven care problems (too wet, too dry, direct sun, low light, dry air, cold, pale new growth), each with what you see / can be linked to / what to check. **Botanical Field Guide**: searchable grid of 24 species (search always visible; "Request it" when nothing matches). Species page: annotated plate with numbered anatomy labels and leader lines (tap to enlarge, bounded pinch-zoom), then **Light**, **Watering** (each starting with an **at-a-glance** card: light scale or water scale, Best spot / Avoid, How to check / Hold off when) and **Plant health** (symptom plate with markers and cards). Content is draft pending botanical review; health content never claims a diagnosis. |
| 8 | **Settings** | **Reminders**: **Remind me at** (one time for every day; "Varies" when days differ), seven **day chips** (green on, oak off), **Different time on some days ›** (per-day times). **Organize**: Rooms ›, Plant requests ›, Show tips again. **Account**: email, **Sign out**. Debug builds list pending reminders. |
| 9 | **Rooms** (from Settings) | Rooms with type icons and plant counts. **+** adds a room; tap to change its type (the name follows); swipe to delete (confirmation: plants move to No Room). |
| 10 | **New / Edit room** | Pick one of eight types (Living Room, Bedroom, Kitchen, Bathroom, Office, Balcony, Sunroom, Other Space); the footer shows the resulting name ("This room will be called Bedroom 2"). |
| 11 | **Plant requests** | Request form (plant name\*, botanical name, notes; prefilled from the search) and a confirmation. Settings → Plant requests lists each request with status (Received, Being reviewed, Planned, Available, Not planned), the operator's note, and **Open its guide** once the species is in the installed app. |

**Feel and accessibility:** a success haptic when a Watering or Postponement is logged, a tick as a dragged plant takes a new spot, a light tap on Undo. Text on filled green buttons and "late" amber pass 4.5:1 contrast in light and dark mode; tap targets are at least 44 pt; at accessibility text sizes House rows stack (name and status above, Water below).

**Just-in-time Tips** (TipKit, shown as a spotlight: the page dims, the control stays lit and usable, the tip card sits beside it; dismiss with ✕ or by tapping the dim; one per screen visit, each gone for good once dismissed or done): **Check the soil first** on the first due plant on House (its whole row lit, so it can be swiped and postponed in place; only when a plant is due, after the reminders card; retired by postponing once), **Arrange your shelves** on a room's Edit button (retired by Edit), **Learn what this plant likes** on the plant's Field guide row (retired by opening a guide), **Fix a watering** on Care history (retired by editing or deleting an entry). Once learned, the permanent hints they back up ("Soil still damp? Swipe left…", "Touch and hold a plant…", "Tap ••• or swipe…") retire too. Settings → Organize → **Show tips again** brings them back on next launch. No tutorial screens.

**Care Tips (10):** Check the mix before watering · When the mix stays too wet · When the plant is too dry · What each Light Need means · Adjusting checks by season · Why drainage matters · Top or bottom watering · Repotting basics · Humidity for tropical plants · Pick a plant for your space. Each has its own illustration.

## 8. CRUD flows

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| **Plant** | Add Plant form (+ optional first Watering from **Last watered**, + photo upload) | House, Room, Plant detail, Calendar | Edit Plant form (fields, room, photo replace or remove) | Plant detail → Delete → confirm. Cascades Waterings and Postponements; app deletes the photo object; reminders rescheduled |
| **Room** | House **+ → Add room** or the dashed card, Settings → Rooms **+**, or "New room…" in the plant form (pick a type) | House cards, Room shelves, Rooms list | Change its type in Rooms (name follows) | Swipe in Rooms list → confirm; its plants move to No Room |
| **Watering** | **Water** on House or Plant detail; long-press to backdate; Last watered on Add | Care History, Calendar | Swipe → Edit (date/time, note) | Swipe → Delete |
| **Postponement** | Swipe on a Check soil row, or **Postpone** on Plant detail | Care History | — (delete and recreate) | Swipe → Delete |
| **Reminder day** | Seeded by trigger at sign-up | Settings | Remind me at (all days), day chips, or Times by day | — |
| **Plant request** | Request form from the type picker or Field Guide | Settings → Plant requests | — (operator only) | — (operator only) |

Every create, update, or delete of a Plant, Watering, or Postponement recomputes Due Dates in memory and reschedules Reminders (§6.3).

## 9. Error and edge handling

- **No network / request failed:** the change shows immediately; if the write fails, a "Not saved" alert explains it and the app reloads saved data so the screen matches the server. A failed initial load shows Retry.
- **Plant request offline or over the daily limit:** the form keeps the draft and shows the message (e.g. "You can send up to 5 plant requests a day").
- **Server without the `kind` column:** room types are kept on the device until the migration is applied.
- **Session expired:** return to Sign in.
- **Photo upload fails after the plant is saved:** keep the plant, show "Photo couldn't upload. Try again from Edit."
- **Duplicate room name:** show the validation message "You already have a room called Kitchen."
- **Backdated Watering older than an existing one:** allowed; Last Watered is always the latest by `watered_at`.
- **Time zone change / travel:** Due Dates use the device's current time zone; reminders reschedule on the next foreground.
- **Notifications denied:** Settings shows a banner linking to iOS Settings; the rest of the app works normally.

## 10. Acceptance criteria (demo checklist)

Run on a real device signed in with Google (not demo mode). Updated 2026-12-02 to match the current app.

1. A new user signs in with Google and lands on an empty House. Settings → Reminders shows **Remind me at 9:00 AM** with all seven day chips on.
2. From House, tap **+ → Add room** and pick **Living Room**. Tap **+ → Add plant**: "Fern", room Living Room, check soil every 7 days, last watered 5 days ago, plus a photo. Fern shows "Next soil check … in 2 days", and its photo is still there after relaunching the app.
3. Add "Pothos" (plant type Pothos) with a 3-day interval, last watered 4 days ago. It appears under **Check soil** on House as "1 day late."
4. Tap **Water** on Pothos. It leaves Check soil, and its Care history shows today's watering (blue drop).
5. Open Pothos and tap **Postpone**. Its next soil check moves to today + N and the postponement appears in Care history. Delete the postponement and the date reverts.
6. Edit a watering's date (••• → Edit). The next soil check updates.
7. Open Living Room: plants sit on the shelves. Touch and hold a plant, drag it to a new spot, tap **Done**; the order is kept when you return.
8. Settings → Rooms: change Living Room's type to **Office**; the House card and plant detail now say "Office". Swipe to delete it; Fern moves to No Room.
9. Turn the **Wednesday** chip off. A plant due Wednesday has its reminder scheduled for Thursday (debug builds list pending reminders in Settings).
10. Calendar shows past waterings (blue dots), projected soil checks for the next 30 days (oak outlines) and days off shaded.
11. Learn: open today's lesson, scroll to the end (it's marked read), and **Read the source** opens Safari. From Pothos, open its **field guide → Watering**: the at-a-glance card shows and the lesson stays open.
12. Field Guide: search "Bird of paradise", tap **Can't find your plant? Request it**, send. It appears in Settings → Plant requests as "Received" and as a row in the Supabase `plant_requests` table.
13. Delete Fern. It disappears everywhere, and its photo is removed from Storage.
14. Signing in as a second Google account shows none of the first account's plants, rooms or plant requests.

## 11. Ideas, not plans

Recorded so they don't come back as scope creep. No commitment to build any of them.

- **Home screen widget** — built and specified on the `widget` branch (shares data through the keychain so a free account can sign it); merge after a device test
- Interactive widget (Water from the Home Screen), TestFlight release (needs the paid Apple Developer Program)
- Remote plant catalog so requested plants ship without an app update
- Shared households (invites, "watered by", cross-device reminder sync) — [ADR 0002](adr/0002-single-owner-no-households.md)
- **Floors**: a house view that grows upward when a room is dragged above the top level; unnamed, personalized layout
- Plant graveyard with survival stats
- Offline mode and sync
- Plant-care database, plant wiki API, weather-based schedules
- Push (server) notifications
- Multiple photos / photo history
- Android build or a progressive web app

## 12. Milestones

| When | Milestone |
|---|---|
| HW 8 | Spec (this doc), storyboard, data diagram, SwiftUI shell with tab bar and placeholder screens running on a phone, agentic AI IDE setup section |
| +1 week | Supabase project live: schema, RLS, trigger, bucket; Google sign-in working on a phone |
| +2 weeks | Plants, Rooms, and Waterings CRUD; House and Plant detail working against live data |
| +3 weeks | Postponements, Due Date logic with unit tests, Reminders scheduler, Settings |
| Before Dec 8 | Calendar, Learn, photos, polish, README; reinstall on phone the night before ✅ (plus UI cohesion pass, Field Guide, plant requests, iPad) |
| **Dec 8** | Presentation: main flows (acceptance criteria 2–12), hosting, and why this stack |
