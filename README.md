# Plant Watering Helper

An iPhone and iPad app that builds a plant-care routine around one habit: **check the soil before watering**. It tells you which plants are due for a soil check, lets you water or postpone in one tap, and teaches plant care through a 24-plant botanical field guide.

Toby Alder · SwiftUI + Supabase · iOS 17+

<p align="center">
  <img src="docs/screenshots/house.jpg" width="240" alt="House: plants due for a soil check, with one-tap Water, and room cards with mini shelves">
  <img src="docs/screenshots/room.jpg" width="240" alt="A room: plants on oak shelves, rearranged by touch and hold">
  <img src="docs/screenshots/guide.jpg" width="240" alt="Field guide: an annotated botanical plate with numbered markers">
</p>

## Highlights

- **Full-stack, hosted:** SwiftUI client on a hosted Supabase backend (Postgres, Auth, Storage). Sign in with Google; **row-level security** in the database means each account can only ever read or write its own rows and photos.
- **Due dates are derived, never stored:** every due date is computed from the watering and postponement history, so backdating, editing or deleting an entry can't leave the schedule out of sync ([ADR 0001](docs/2-design/adr/0001-due-date-derived-from-waterings.md)).
- **Built for a real routine:** postpone when the soil is still damp, one grouped daily reminder, and days off that move checks to an earlier day.
- **Home Screen widget** that updates the moment you water, sharing data with the app through the keychain.
- **Teaches as you go:** no tutorial. The first time a feature matters, the page dims around it and a tip explains it once.
- **Tested:** 99 unit tests (Swift Testing) and 28 UI tests (XCUITest), and it compiles with no warnings.

## How I built it

The project went from a half-page of notes to a shipped app in under a month, with AI coding agents doing much of the implementation and me making the product calls. The [docs](docs/README.md) tell the story in order:

1. **[Planning](docs/1-planning/PROCESS.md):** rough notes questioned in five rounds until every decision was settled, then a [spec](docs/1-planning/PROJECT_SPEC.md) with 55 user stories and a [storyboard](docs/1-planning/storyboard/storyboard.md).
2. **[Design](docs/2-design/SPEC.md):** the detailed spec, four [architecture decision records](docs/2-design/adr/), the [data model](docs/2-design/diagrams/data-model.md) and a shared [glossary](GLOSSARY.md).
3. **[Features](docs/3-features/):** specs for the widget, just-in-time help, plant requests and the field guide.
4. **[AI workflow](docs/ai-workflow/README.md):** how the work was split between AI agent sessions, with the real handoff notes.

## What it does

- **House:** plants due for a soil check, one-tap **Water**, swipe to postpone; room cards with a mini shelf of their plants. After any Water or Postpone, an **Undo** bar drops in from the top for 8 seconds.
- **Rooms:** plants shown on oak shelves (sized by type); touch and hold to rearrange, like the iPhone home screen. Rooms are fixed types (Living Room, Bedroom, Kitchen…), numbered when repeated.
- **Plant detail:** next soil check, Water / Postpone / Watered earlier, care history, and a link to the plant's field guide.
- **Calendar:** past waterings and projected soil checks for 30 days; days off shaded.
- **Reminders:** one daily time with per-day chips; a check due on a day switched off moves to the nearest earlier reminder day. Local notifications, rescheduled whenever data changes.
- **Learn:** a daily lesson (read to the end to mark it read, bookmark to save), a lesson library, Pests & care problems, and a **Botanical Field Guide** of 24 houseplants with annotated plates, at-a-glance light and watering, and plant-health symptom cards.
- **Plant requests:** "Can't find your plant? Request it" sends a request; status shows in Settings → Plant requests.
- **Home Screen widget:** "Check soil · N plants today" in small, medium and Lock Screen sizes; updates as soon as you water or postpone in the app. Tapping it opens House.
- **Just-in-time help:** no tutorial. The first time each feature matters, the page dims and a tip points at the control (postponing, rearranging shelves, the field guide, fixing a watering). Use the control or dismiss the tip, and it's gone for good; Settings → Show tips again brings them back.
- **Accounts:** Sign in with Google (Supabase Auth). Each user only ever sees their own data (row-level security).

## Deploy URL

Backend (hosted Supabase: Postgres, Auth, Storage): **https://ftlfupcpvgjaifanvgcb.supabase.co**

This is the project's API endpoint, not a web page; the app talks to it directly. Data is protected by row-level security, so each signed-in user can only read and write their own rows. The URL is public by design; keys are not committed.

## Run it

**Requirements:** a Mac with Xcode 26 or later (built with Xcode 27.1); an iPhone or iPad simulator, or a device.

1. Open `PlantWateringHelper.xcodeproj`.
2. Choose any iPhone or iPad simulator and press **Run**.
3. **No setup needed to try it.** Without `Secrets.xcconfig`, the sign-in button opens sample data (offline demo mode).

### Connect your own backend (optional)

1. Create a free Supabase project and run, in order, in **SQL Editor**:
   `supabase/migrations/20261112000000_init.sql`, `20261115000000_room_kind.sql`, `20261116000000_plant_requests.sql`.
   Step by step: [docs/SUPABASE_SETUP.md](docs/SUPABASE_SETUP.md).
2. Copy `Secrets.example.xcconfig` to `Secrets.xcconfig` and fill in your Supabase URL and **publishable (anon) key**, plus the Google iOS client ID and URL scheme for native Google sign-in:

   ```
   SUPABASE_URL = https:/$()/your-project-ref.supabase.co
   SUPABASE_ANON_KEY = your-publishable-key-here
   GOOGLE_IOS_CLIENT_ID = your-ios-client-id.apps.googleusercontent.com
   GOOGLE_IOS_URL_SCHEME = com.googleusercontent.apps.your-ios-client-id
   ```

   `Secrets.xcconfig` is git-ignored; never commit it, and never put the service-role key in the app.

### Share a demo build (no Apple Developer account needed)

A free Apple account can't install the app on someone else's device, but anyone with a Mac and Xcode can run a Simulator build. This builds the offline demo (no keys inside; it opens sample plants):

```bash
xcodebuild -project PlantWateringHelper.xcodeproj -scheme PlantWateringHelper -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dist ONLY_ACTIVE_ARCH=NO \
  SUPABASE_URL= SUPABASE_ANON_KEY= GOOGLE_IOS_CLIENT_ID= GOOGLE_IOS_URL_SCHEME= build
```

Zip `build/dist/Build/Products/Release-iphonesimulator/PlantWateringHelper.app`. The recipient drags it onto a running Simulator (or runs `xcrun simctl install booted PlantWateringHelper.app`); if macOS calls it damaged, `xattr -cr PlantWateringHelper.app` first. Sending it to a real iPhone or iPad needs the paid Apple Developer Program (TestFlight).

### Demo launch arguments

Set in the scheme (Run → Arguments) for repeatable screenshots:

| Argument | Effect |
|---|---|
| `-skipSignIn` | Offline demo, signed in, sample data |
| `-demoSignedOut` | Offline demo starting on the sign-in screen |
| `-startTab calendar` | Open on `house`, `calendar`, `learn` or `settings` |
| `-openRoom "Living Room"` / `-openPlant Monstera` | Open a room or plant |
| `-showAdd` | Open Add plant |
| `-resetTips` / `-hideTips` | Show the just-in-time tips from the start / hide them |
| `-emptyAccount` | Start with no plants (first-run view) |
| `-openGuide monstera` / `-openHealth pothos` | Open a field-guide species or its health lesson (with `-startTab learn`) |

## Tests

```bash
xcodebuild test -project PlantWateringHelper.xcodeproj -scheme PlantWateringHelper \
  -destination 'platform=iOS Simulator,name=iPhone 17' -test-timeouts-enabled YES
```

Unit tests (Swift Testing) cover scheduling, reminders, off days, shelves, room naming, lesson progress, plant requests and field-guide content. UI tests (XCUITest) tap through every screen in demo mode, plus guide navigation, just-in-time tips, Undo, and a brand-new empty account. Add `-only-testing:` to run one suite or test.

## Project layout

| Path | What's there |
|---|---|
| `PlantWateringHelper/App` | App entry, root view, demo launch arguments |
| `PlantWateringHelper/Model` | Plants, rooms, scheduling, shelf layout, field guide, lessons, requests |
| `PlantWateringHelper/Store` | `PlantStore` (app state), `SupabaseBackend`, write queue, reminder scheduler |
| `PlantWateringHelper/Views` | House, Calendar, Learn (field guide, pests), Plant, Settings, shared components |
| `PlantWateringHelper/Resources` | Field-guide and lesson JSON, tips, pests and care problems |
| `PlantHelperWidget` | Home Screen and Lock Screen widget (reads a snapshot the app shares through the keychain) |
| `supabase/migrations` | Database schema, security rules, storage bucket |
| `docs` | Planning, design, feature specs, content review, AI workflow and course work: [start here](docs/README.md) |

## Course submission

This began as Project 2 for a university app-development course. For graders:

- **Sign in:** Google sign-in, so there is no username or password to share. Sign in with any Google account and you start with an empty account of your own.
- **No setup needed:** without `Secrets.xcconfig` (not in the repo), the sign-in button opens sample plants in an offline demo, so the app can be fully explored from a fresh clone.
- **Demo video:** a screen recording of the app, linked in the Learning Suite comments.
- **Self-assessment:** [docs/course/SELF_RUBRIC.md](docs/course/SELF_RUBRIC.md).

## Notes

- Field-guide plates, labels, health cards and at-a-glance summaries are **draft, pending botanical review**. Pictures show what signs can look like; they never diagnose.
