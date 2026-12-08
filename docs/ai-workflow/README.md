# AI workflow

This project was built with AI coding agents (mainly Claude Code) doing much of the implementation, while I made the product decisions, set the constraints and reviewed the results. This folder keeps the working notes from that process, unedited, because they show how the work was split up and handed off.

## How the work was run

1. **Decide before building.** Each major feature started as a written plan or spec (see [../1-planning](../1-planning/PROCESS.md) and [../3-features](../3-features/)). The agent questioned me in rounds until every open decision was settled, and only then wrote code.
2. **Write it down so the next session can pick it up.** An agent session starts with no memory of the last one. Before stopping, a session wrote a handoff: what was done, what was verified, what was left, and where to start. The next session, or a different tool, read it first.
3. **Separate content from code.** Illustrations and plant-care content were produced as standalone packs (art, manifests, sources) and handed to the coding agent with integration notes. Nothing educational is baked into an image.
4. **Verify, don't trust.** Handoffs separate "implemented" from "verified": what was checked in the Simulator, by tests or on a real iPhone, and what wasn't yet.
5. **Keep decisions in one vocabulary.** The [glossary](../../GLOSSARY.md) and [ADRs](../2-design/adr/) kept the agents' code, the UI text and the docs using the same words for the same things.

## What's here

| File | What it is |
|---|---|
| [CLAUDE_HANDOFF.md](CLAUDE_HANDOFF.md) | A handoff into a new agent session: what to read first, the order of work, and a starter prompt. |
| [UI_UX_NEXT_PHASE.md](UI_UX_NEXT_PHASE.md) | A prioritized UI plan with acceptance criteria, written for an agent to implement. |
| [UI_PASS_IMPLEMENTATION.md](UI_PASS_IMPLEMENTATION.md) | The record that came back: what was implemented and what still needed checking. |
| [art-handoffs/](art-handoffs/) | Integration notes that came with the art packs: the field-guide plates, the interactive anatomy labels and the plant-problem lessons. The files they mention live in [`art-source/`](../../art-source/). |
| [skills/plant-artwork/](skills/plant-artwork/SKILL.md) | A reusable agent skill for producing new plant artwork packs that match the existing style. |

These notes are snapshots: their status lines describe the project on the day they were written. The [detailed spec](../2-design/SPEC.md) describes the app as built.
