# Plant Watering Helper — Project Spec

Project 2, Option 2 (own full-stack app). Presentation: **December 8**.
Vocabulary follows [GLOSSARY.md](../GLOSSARY.md); key decisions are recorded in [docs/adr](adr/).

---

## 1. Problem

People with indoor plants forget when they last watered each one, or water on a rigid schedule that ignores how busy their week is. Generic reminder apps don't know about plants, and plant apps push care databases and weather data that an indoor-plant owner who already knows their plants doesn't need.

**Plant Watering Helper** lets a person set how often to check each plant’s soil. The app then tells them when each plant is due, at times that fit their week, and keeps an honest history so they can adjust intervals over time.

## 2. Users

**One user per account: the owner of the plants.** The primary persona is a college student with an irregular schedule, 5–20 indoor plants spread across a few rooms, and enough experience to know each plant's rough watering needs. Shared households are explicitly not supported ([ADR 0002](adr/0002-single-owner-no-households.md)).

## 3. Goals and non-goals

**Goals (v1)**
- Full create/read/update/delete on the app's data: Plants, Rooms, Waterings, Postponements, and Reminder settings.
- Watering a due plant takes one tap from the home screen.
- Reminders fit the user's week: a time for each weekday, Off Days, and one grouped notification per day.
- Backend is hosted on the public internet, and the app works end to end on a real iPhone.

**Non-goals (v1):** see §11, *Ideas, not plans*.

## 4. Stack and hosting

| Layer | Choice |
|---|---|
| App | SwiftUI, iOS 17+, `@Observable` view models, Swift Concurrency |
| Backend | **Supabase (hosted)**: Postgres, Auth, Storage |
| Auth | Sign in with Google through Supabase Auth (OAuth with a custom URL-scheme redirect) |
| SDK | `supabase-swift` via Swift Package Manager |
| Notifications | `UserNotifications`, local only |
| Distribution | Built and installed from Xcode onto a personal iPhone (free provisioning; reinstall within 7 days of any demo) |

There is no custom server and no local database. The app needs a network connection; when a request fails, the screen shows an error with **Retry**. See [ADR 0003](adr/0003-swiftui-supabase-xcode-install.md).

**README must include:** the Supabase project URL (the "deploy URL"), steps to build and run in Xcode, and placeholders for `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and the Google OAuth client ID/redirect scheme. Real keys are never committed; they go in an untracked `Secrets.xcconfig`.

## 5. Entities

Every table has `owner_id uuid not null references auth.users(id) on delete cascade`. Row-level security is enabled on every table with one policy for all operations: `owner_id = auth.uid()`.

### rooms
| column | type | rules |
|---|---|---|
| id | uuid pk | default `gen_random_uuid()` |
| owner_id | uuid | |
| name | text | required, 1–40 chars, unique per owner (case-insensitive) |
| created_at | timestamptz | default `now()` |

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

### Storage
Private bucket `plant-photos`. Object path: `{owner_id}/{plant_id}.jpg`. The Storage policy allows access only when the first path segment equals `auth.uid()`. The app shrinks photos to a 1024 px long edge at JPEG quality 0.7 before uploading, and displays them through signed URLs.

### Not stored
**Last Watered**, **Due Date**, and **Projected Due Dates** are computed on the device ([ADR 0001](adr/0001-due-date-derived-from-waterings.md)). **Care Tips** ship in the app bundle as `Tips.json`.

### Entity relationships
```
auth.users 1─* rooms 1─* plants        (plants.room_id nullable)
auth.users 1─* plants 1─* waterings
                      1─* postponements
auth.users 1─7 reminder_days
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
   - skipped if that moment has already passed (the plant still shows in Needs Water)
   - body: `"Check soil for Fern"`, `"Check soil for Fern and Pothos"`, or `"Check soil for Fern and 3 others"`
4. Tapping the notification opens the **House** tab.

Overdue plants are never re-notified. They stay in Needs Water until watered or postponed. Each plant has only one real Due Date, so at most ~30 notifications are pending, well under iOS's limit of 64.

Notification permission is requested after the user adds their first plant, not at launch.

## 7. Screens

Tab bar: **House · Calendar · Learn · Settings**. The app opens on House.

| # | Screen | Contents and actions |
|---|---|---|
| 1 | **Sign in** | App name and illustration, **Sign in with Google**. Shown when there's no session. |
| 2 | **House** | **Check soil** strip: one row per due or overdue plant (photo or icon, name, room, "Due today" / "2 days late"), a big **Water** button (plays the ~1.7 s watering-can pour over the plant's icon, then logs a Watering now; skipped with Reduce Motion), swipe to **Postpone**. Shows "All caught up" with the resting watering can when empty. **Room tiles** grid: name, plant count, due badge, sorted A–Z, **No Room** tile last (hidden if empty). Floating **+** button opens Add Plant. Empty state when there are no plants: "Add your first plant." |
| 3 | **Room** | Plant icons stand on illustrated oak shelves with individual pot anchors and relative sizes; names and due labels sit below. Shelves use icons even when a photo is saved. Shelves adapt to screen width and accessibility text. Touch and hold to drag plants directly; moves save locally. **Arrange** previews numbered shelf groups with drag and arrow controls; Done saves and Cancel discards its draft. New plants append. **List** shows plants by Due Date. Tap a plant for Plant detail. **+** opens Add Plant with this room preselected. Empty rooms offer Add a plant. |
| 4 | **Plant detail** | Photo or icon, name, species, room, light need, interval, notes, Due Date. **Water** button (tap = pour animation, then now; long-press = pick a past date and time, plus optional note). **Postpone** button (stepper 1–14 days, optional note). **Care History** in reverse time order with Waterings and Postponements marked differently. Swipe a Watering to edit or delete; swipe a Postponement to delete. Toolbar: **Edit**, **Delete** (confirmation dialog). |
| 5 | **Add / Edit Plant** | Name\* below the photo preview, searchable Plant type chooser (common names first) or custom text, Room picker (includes "No room" and "+ New room…"), Light Need picker (includes "Not set"), Watering Interval\* stepper (1–60), notes, **Plant Icon** picker (horizontal strip of the 24 illustrations; pre-selected from the name/species until the user picks one), photo (camera or library; remove). Add only: **Last watered** date picker (no future dates; can be cleared). Choosing an icon sets its plant type by default. Match icon and plant type is visible in the main form; Use a different type permits independent artwork. Save validates and dismisses. |
| 6 | **Calendar** | Month grid. Dots for past Waterings, faint dots for Projected Due Dates (next 30 days), shading for Off Days (Due Dates never land on them). Tap a day to see the list of plants watered or projected that day; tap one for Plant detail. Read-only. |
| 7 | **Learn** | **Plant care basics** first, then the **Botanical Field Guide** entry at the bottom. Plant care basics: 8–12 Care Tips (title and one-line summary; tap for full text and an optional **Read more** link to Safari). The Field Guide is a searchable grid of 24 Field Guide Species (shown with app icons). Each species page has its full study plate (never cropped; tap to enlarge with pinch/double-tap zoom), interactive **Anatomy Labels** for all 24 entries (marked pending botanical verification), as **Identifying features**, and three care **Lessons** (light, water, plant health). Lesson text and labels come from data files, not the images; see [FIELD_GUIDE_CONTENT.md](FIELD_GUIDE_CONTENT.md). Plant detail has an **ⓘ Plant guide** button at the top-right of the plant card that opens an exact match for its saved plant type or name, otherwise the searchable guide. |
| 8 | **Settings** | **Reminders**: seven rows (Sun–Sat), each with an on/off toggle and a time picker. **Rooms** → Rooms screen. Account email, **Sign out**. |
| 9 | **Rooms** (from Settings) | List with plant counts. **+** to add, tap to rename, swipe to delete (confirmation: "N plants will move to No Room"). |

**Starting Care Tips list:** How to check if soil is dry · Signs of overwatering · Signs of underwatering · What each Light Need means · Watering from the top vs. bottom · Why drainage holes matter · Adjusting your interval by season · Repotting basics · Humidity for tropical plants · Picking a beginner-friendly plant.

## 8. CRUD flows

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| **Plant** | Add Plant form (+ optional first Watering from **Last watered**, + photo upload) | House, Room, Plant detail, Calendar | Edit Plant form (fields, room, photo replace or remove) | Plant detail → Delete → confirm. Cascades Waterings and Postponements; app deletes the photo object; reminders rescheduled |
| **Room** | Settings → Rooms **+**, or "+ New room…" in plant form | House tiles, Rooms list | Rename in Rooms list | Swipe in Rooms list → confirm; its plants move to No Room |
| **Watering** | **Water** on House or Plant detail; long-press to backdate; Last watered on Add | Care History, Calendar | Swipe → Edit (date/time, note) | Swipe → Delete |
| **Postponement** | Swipe on Needs Water row, or **Postpone** on Plant detail | Care History | — (delete and recreate) | Swipe → Delete |
| **Reminder day** | Seeded by trigger at sign-up | Settings | Toggle and time in Settings | — |

Every create, update, or delete of a Plant, Watering, or Postponement recomputes Due Dates in memory and reschedules Reminders (§6.3).

## 9. Error and edge handling

- **No network / request failed:** an inline error banner with Retry. The UI doesn't change until the server confirms.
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

- Shared households (invites, "watered by", cross-device reminder sync) — [ADR 0002](adr/0002-single-owner-no-households.md)
- **Floors**: a house view that grows upward when a room is dragged above the top level; unnamed, personalized layout
- Plant graveyard with survival stats
- Offline mode and sync
- Plant-care database, plant wiki API, weather-based schedules
- Push (server) notifications
- Multiple photos / photo history
- Android build; TestFlight or App Store release

## 12. Milestones

| When | Milestone |
|---|---|
| HW 8 | Spec (this doc), storyboard, data diagram, SwiftUI shell with tab bar and placeholder screens running on a phone, agentic AI IDE setup section |
| +1 week | Supabase project live: schema, RLS, trigger, bucket; Google sign-in working on a phone |
| +2 weeks | Plants, Rooms, and Waterings CRUD; House and Plant detail working against live data |
| +3 weeks | Postponements, Due Date logic with unit tests, Reminders scheduler, Settings |
| Before Dec 8 | Calendar, Learn, photos, polish, README; reinstall on phone the night before |
| **Dec 8** | Presentation: main flows (acceptance criteria 2–8), hosting, and why this stack |
