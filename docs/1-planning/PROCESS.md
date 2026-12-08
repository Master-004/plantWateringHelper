# How the spec was made: grilling → spec

The spec started from a half-page of early notes. It was stress-tested in five rounds of **grill-with-docs** (the *grilling* + *domain-modeling* skills) in Claude Code. Each round asked every open question that could be settled at that point, with a recommended answer for each, and the answers reshaped the next round. As terms were settled they went into [GLOSSARY.md](../../GLOSSARY.md). Hard-to-reverse choices became ADRs. Finally the settled design was written up as an implementation spec, [SPEC.md](../2-design/SPEC.md), with the sections *to-spec* produces: problem, users, goals and non-goals, entities, rules, screens, CRUD flows, edge cases, acceptance criteria, and milestones.

## Before: the starting notes

> **Plant Watering Helper — early decisions.** Needs to be hosted.
> - Indoor plants only — no weather-based schedules, no plant-care database (watering interval entered manually).
> - Login: Sign in with Google via Supabase Auth.
> - Reminders: local notifications per plant, rescheduled when a plant is watered or data refreshes.
> - Stack (proposed): SwiftUI + Supabase (Postgres, Auth, Storage for photos).
>
> **Draft data:** Plant (name, species, room, photo, waterEveryDays, lastWatered, light needs, notes) · WateringLog (plant, date, wateredBy, note) · User / Household (if sharing)
>
> **Open questions:** Shared household vs. just me? Photos in v1?

## The rounds

| Round | Questions | What it settled |
|---|---|---|
| 1 | 9 | Solo vs. household, photos, what "hosted" means, offline, stored vs. derived dates, reminder timing, backdating, snooze, room/light fields |
| 2 | 10 | How postponing works, weekday reminder times, deleting rooms, a Home level, the light list, first watering, delete vs. archive, phone distribution, stack, where settings live |
| 3 | 9 | Plant graveyard (later dropped), hosting plan, screen list, tables, editing history, grouped reminders, out-of-scope list |
| 4 | 6 | Floors / house layout (moved to "ideas"), House screen layout, navigation, tabs |
| 5 | 5 | Learn content, Calendar contents, tab order, where Rooms are managed, Needs Water strip |

## After: what changed

| Topic | Before | After (why) |
|---|---|---|
| Sharing | Open question; `User / Household` entity | **Just me.** No Household, no `wateredBy`. Sharing needs membership rules and cross-phone reminder cancellation that won't fit the timeline. *(ADR 0002)* |
| `lastWatered` | Stored on Plant **and** a WateringLog | **Derived** from Waterings. Two sources of truth drift when you backdate or delete a watering. *(ADR 0001)* |
| Backdating | Not considered | **First-class.** "Last watered" on Add Plant creates the first Watering, so existing plants aren't due immediately. Waterings can be edited and deleted. |
| Snooze | Not considered | New concept, the **Postponement**: "soil's still damp, push it N days from today." Shown in Care History so patterns are visible, and cleared by the next Watering. |
| Reminders | One per plant | **One grouped notification per day**, with a **time for each weekday** and **Off Days** that roll forward. This fits an irregular student schedule and avoids notification spam. |
| Room | A text field on Plant | A **Room** entity with full CRUD. It's optional, so a plant can be in **No Room**. Deleting a room moves its plants to No Room. Floors were considered and deferred. |
| Light needs | Free text | A **fixed list**: Low · Medium · Bright indirect · Direct sun · **Adaptable** (for plants that only care about consistency). |
| Photos | Open question | **One optional photo per plant**, with a placeholder icon otherwise. Stored in a private Supabase Storage bucket. |
| Hosting | "Needs to be hosted" | Backend on **hosted Supabase**. App installed onto a real iPhone from Xcode. No App Store needed. *(ADR 0003)* |
| Offline | Not considered | **Online-only** with a clear error and Retry. Offline sync is real work that doesn't show in a demo. |
| End of life | Not considered | Plant graveyard considered and dropped in favor of a **permanent delete** with confirmation. |
| Navigation | Not considered | Tabs **House · Calendar · Learn · Settings**. House leads with **Needs Water** and one-tap Water, because watering is the main job. |
| Learn | Conflicted with "no plant-care database" | **Built-in Care Tips** with optional "Read more" links. They're general and never tied to a plant, so the original decision still holds. |
| Out of scope | Implicit | Written down as **"Ideas, not plans"** with no commitment: households, floors, graveyard, offline, plant API, push notifications, multiple photos, Android, App Store. |

## Artifacts produced

- [GLOSSARY.md](../../GLOSSARY.md): 19 domain terms with the words to avoid
- [ADR 0001](../2-design/adr/0001-due-date-derived-from-waterings.md), [ADR 0002](../2-design/adr/0002-single-owner-no-households.md), [ADR 0003](../2-design/adr/0003-swiftui-supabase-xcode-install.md)
- [SPEC.md](../2-design/SPEC.md): the implementation spec
