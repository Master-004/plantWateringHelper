# Claude handoff: requests and the next UI pass

Status update: UI items 1–5 and recovered-art integration are now implemented locally. Read [the implementation record](UI_PASS_IMPLEMENTATION.md) first; it supersedes the original planning statements below. Plant requests remain deferred. Room metadata migration is prepared but was not applied live. The existing working tree contains prior uncommitted implementation; preserve it. Read the actual source before changing it. Historical gameplan checkmarks are not proof that the current revision passed a native build.

## Start here

1. [Plant requests and fulfillment](../3-features/PLANT_REQUESTS.md): proposed schema, permission boundaries, delivery choices, desktop queue and acceptance checks.
2. [UI/UX plan](UI_UX_NEXT_PHASE.md): prioritized screen work, confirmed findings, behavior and acceptance criteria.
3. [Artwork skill](skills/plant-artwork/SKILL.md): reusable workflow for ChatGPT/Codex or Claude with image-generation support; prompt recipes in its references folder.
4. [Gameplan](../1-planning/GAMEPLAN.md), [current content review](../4-content-review/FIELD_GUIDE_CONTENT_REVIEW.md), [spec](../2-design/SPEC.md), [Supabase setup](../SUPABASE_SETUP.md), and the real SQL in `supabase/migrations/`.

Paths referenced in these documents are relative to the repository root unless stated otherwise. The UI plan is a proposal to review, not an instruction to implement every item immediately. No separate desktop app is being commissioned in this pass.

## Current behavior to preserve

- SwiftUI app, Supabase authentication and owner-isolated care records. `PlantStore` owns shared state; `SupabaseBackend` handles persistence. Read the existing queued-write and versioned-photo code before extending backend behavior.
- Room shelves use icon artwork only; photos remain available in lists and details. Custom per-icon pot anchors, relative sizes and slightly offset shadows have already been tuned. Three slots fit at ordinary phone widths; accessibility layouts use fewer. Ordering is local per room, with direct dragging and a visible Arrange alternative.
- Add/Edit says Plant type, favors common names, and can match icon and type or keep them independent. Decorative artwork is not botanical identification. Guide routing uses an exact saved type/name match; unmatched plants open the searchable guide.
- Guide: 24 botanical plates, 115 draft anatomy labels, 24 health plates, 86 draft health cards, and 48 sourced Light/Water lessons. The annotated plate is Identifying features; three care lesson rows follow it. Artwork/hotspots remain botanically unverified despite editorial source review.
- Care dates prompt soil checks. Water still logs actual watering. Due dates are derived; do not create a second stored due-date field while changing presentation.
- `Tips.json` has 10 bundled tips; account-scoped local read history and a daily lesson/library now exist. `PlantIcon` is a compiled enum, and guide JSON/assets are bundled. A new database row cannot dynamically add a species or icon to installed apps.

## Original zoom bug — fixed in source, gesture QA pending

`Views/Learn/FieldGuide/BotanicalPlate.swift`, `AnatomyExplorerView.pan` assigns arbitrary offsets. `magnify` only resets pan at scale 1. Clipping hides content but does not limit translation. Bound the actual aspect-fit image rectangle and re-clamp when scale or viewport changes. Both anatomy and health use this viewer. Details and tests are in the UI plan.

## Working conventions and verification

Warm botanical direction: quiet cream surfaces, forest green actions, restrained oak accents, spacious typography and educational clarity. Keep platform accessibility, readable labels and familiar controls. Do not infer plant light or watering needs from room art.

Avoid lazy grids/stacks nested in List/Form rows: prior UIKit update crashes are documented. Settings reminder rows also have a history of crashing when their view structure swaps while updating. Inspect before reusing those patterns. Reduce Motion, Dynamic Type and VoiceOver are part of completion criteria.

The previous content pass passed 74 standalone core/guide assertion bodies, resource/dimension checks, and isolated iOS SDK type checking. Those checks are not a full Xcode build or Simulator run. The owner deferred device testing; the zoom report is new evidence that interaction QA is still needed. Package/Simulator services were restricted in this agent environment. Verify available Xcode schemes and destinations on the actual machine; do not assume old simulator names still exist.

## Suggested sequence

Fix bounded guide zoom → agree visual direction for room cards → rooms → daily learning → calendar → compact Settings. Keep the plant-request backend as a separately scoped feature. Bring forward the remaining gameplan work listed in the UI plan. Commit/push or deploy only when that action is part of the active request; this document does not authorize publication.

## Return prompt

“Read docs/ai-workflow/CLAUDE_HANDOFF.md, docs/ai-workflow/UI_UX_NEXT_PHASE.md and docs/3-features/PLANT_REQUESTS.md. Inspect the current diff. Start with the bounded guide zoom bug, preserve the existing shelf behavior, and report what you changed and how you verified it. Keep other planned features pending unless I ask for them.”
