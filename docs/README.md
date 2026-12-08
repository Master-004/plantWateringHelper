# Docs: how Plant Watering Helper was built

Read in this order to follow the project from a half-page of notes to a shipped app. Every folder is numbered by when it happened.

## 1. Planning: what to build and why

| Doc | What it is |
|---|---|
| [PROCESS.md](1-planning/PROCESS.md) | **Start here.** How rough notes became a spec: five rounds of structured questioning, and a before/after table of every decision that changed. |
| [PROJECT_SPEC.md](1-planning/PROJECT_SPEC.md) | The short spec: problem, users, 55 user stories, key decisions, testing, out of scope. |
| [storyboard/](1-planning/storyboard/storyboard.md) | Twelve frames across three user flows, drawn before any UI code. |
| [GAMEPLAN.md](1-planning/GAMEPLAN.md) | The running work plan, updated as features landed. |

## 2. Design: how it works

| Doc | What it is |
|---|---|
| [SPEC.md](2-design/SPEC.md) | The detailed spec: every screen, rule and table, kept up to date with the app as built. |
| [adr/](2-design/adr/) | Four architecture decision records: the choices that were hard to reverse, and why. |
| [diagrams/data-model.md](2-design/diagrams/data-model.md) | The database tables and how they relate. |
| [../GLOSSARY.md](../GLOSSARY.md) | The domain words (Watering, Postponement, Off Day…) used everywhere: code, UI and docs. |

## 3. Features: specs for the bigger pieces

| Doc | What it is |
|---|---|
| [WIDGET_SPEC.md](3-features/WIDGET_SPEC.md) | Home Screen and Lock Screen widget: sizes, data sharing with the app, refresh rules. |
| [JUST_IN_TIME_HELP_PLAN.md](3-features/JUST_IN_TIME_HELP_PLAN.md) | Teaching features at the moment they matter, instead of a tutorial. |
| [PLANT_REQUESTS.md](3-features/PLANT_REQUESTS.md) | Letting people ask for plant types the field guide doesn't have yet. |
| [FIELD_GUIDE_CONTENT.md](3-features/FIELD_GUIDE_CONTENT.md) | How the 24-plant botanical guide keeps text, labels and art separate. |

## 4. Content review: checking the plant information

| Doc | What it is |
|---|---|
| [FIELD_GUIDE_CONTENT_REVIEW.md](4-content-review/FIELD_GUIDE_CONTENT_REVIEW.md) | Editorial pass on the light and watering lessons, with sources. |
| [HEALTH_CARDS_REVIEW.md](4-content-review/HEALTH_CARDS_REVIEW.md) | Review sheet for all 86 plant-health cards (still drafts pending expert review). |
| [ARTWORK_QUEUE.md](4-content-review/ARTWORK_QUEUE.md) | Status of every illustration: imported, checked, placed. |

## Setup

- [SUPABASE_SETUP.md](SUPABASE_SETUP.md): create the hosted backend (about 30 minutes, free tier).

## AI workflow

- [ai-workflow/](ai-workflow/README.md): how AI coding agents were used on this project, with the actual handoff notes passed between them.

## Course submissions

This started as Project 2 for a university app-development course.

- [course/homework-8-spec-storyboard/](course/homework-8-spec-storyboard/HW8-PlantWateringHelper.pdf): spec, storyboard, data design and first SwiftUI screens.
- [course/homework-9-swiftui-prototype/](course/homework-9-swiftui-prototype/HW9-PlantWateringHelper.pdf): the working prototype on iPhone and iPad.
- [course/SELF_RUBRIC.md](course/SELF_RUBRIC.md): self-assessment for the final project.

The `demo/` folder holds the scripts used to record the narrated demo video.
