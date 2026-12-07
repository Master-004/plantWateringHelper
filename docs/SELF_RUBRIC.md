# Plant Watering Helper: Self-Assessment

Toby Alder · Project 2, Option 2 (own full-stack app)

The course asked for an optional rubric with the grade I think I earned. The categories follow the Project 2 checklist (problem, users, entities, CRUD, hosting, deploy URL, README), plus the quality items from Project 1's rubric.

**Grade I think I earned: A (96 / 100)**

| Category | Points | My score | Evidence |
|---|---|---|---|
| **Problem and users** | 10 | 10 | A real problem I have (overwatering on a fixed schedule) and a defined user: a student with an irregular week and 5–20 plants. [Project spec](PROJECT_SPEC.md), Problem Statement; single-owner decision in [ADR 0002](adr/0002-single-owner-no-households.md). |
| **Data model / entities** | 10 | 10 | Six related tables (rooms, plants, waterings, postponements, reminder days, plant requests) plus a private photo bucket. [Data model diagram](diagrams/data-model.md), [migrations](../supabase/migrations). Due dates are derived, not stored ([ADR 0001](adr/0001-due-date-derived-from-waterings.md)). |
| **Full CRUD** | 15 | 15 | Create, read, update and delete for plants, rooms and waterings; create/read/delete for postponements; the table is in the project spec, Implementation Decisions: CRUD. Every change saves to Supabase through a write queue, with a "Not saved" recovery path. |
| **Hosted backend and deploy URL** | 10 | 10 | Hosted Supabase (Postgres, Auth, Storage) at the URL in the README. All three migrations applied to the live project. |
| **Authentication and security** | 10 | 10 | Sign in with Google through Supabase Auth. Row-level security on every table and on storage, so each account sees only its own rows and photos. No secrets in the repo; the service-role key is never in the app. |
| **README, build and run steps** | 5 | 5 | [README](../README.md): deploy URL, run steps, placeholder secrets file, a no-setup demo mode for graders, a Simulator build anyone can install, launch arguments, tests. |
| **Working app and core features** | 15 | 14 | House, rooms with rearrangeable shelves, plant detail, calendar, daily reminders with off days, Learn with a 24-plant field guide, plant requests, Home Screen widget. One point off: the field-guide content is marked draft pending botanical review, and the widget on a real iPhone needs the app and widget signed by the same team. |
| **UI / UX quality** | 10 | 9 | Consistent cream, forest and oak design; watering animation; Undo after every Water or Postpone; just-in-time tips instead of a tutorial; 4.5:1 text contrast in light and dark mode; 44 pt tap targets; layouts that stack at large text sizes; VoiceOver labels and actions. One point off: haptics and the iPad layout of the newest pieces (the Undo bar and tips) were checked only in the Simulator. |
| **Code quality and testing** | 10 | 10 | Compiles with no warnings. One observable store, a serial write queue, views that only display. 99 unit tests (Swift Testing) and 28 UI tests (XCUITest). |
| **Process and documentation** | 5 | 5 | Spec written with the to-spec template, a glossary, 4 ADRs, storyboard, gameplan, and a widget spec. |
| **Total** | **100** | **96** | |

## Extras beyond the requirements

- **Home Screen and Lock Screen widget** showing today's soil checks, updated the moment a plant is watered or postponed.
- **Just-in-time help**: the page dims around the control a tip explains, and the tip disappears for good once you use the feature or dismiss it.
- **Botanical field guide**: 24 species with annotated plates, care at a glance, and plant-health symptom cards.
- **Reminders that respect your week**: one reminder time with per-day chips; checks due on an off day move to an earlier reminder day.
- **Offline demo mode**, so the app can be graded from a fresh clone without keys.

## What I'd still improve

- Get the field-guide plates and health cards reviewed by someone who knows plants.
- Test haptics, the widget and the newest UI on a real iPhone and iPad.
- Let other people request plant types that get added in app updates (requests are collected now; adding them is manual).
