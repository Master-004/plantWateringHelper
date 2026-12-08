# Plant requests and fulfillment

## Built (2026-11-16) — simpler than the proposal below

The first release is implemented with a plain table and database rules instead of an Edge Function: `supabase/migrations/20261116000000_plant_requests.sql`. **It must be applied in the Supabase dashboard (SQL Editor) before requests work in the signed-in app**; until then the form says requests aren't switched on yet and keeps the draft. Demo mode keeps requests in memory.

- Users can insert and read only their own requests (RLS). No update/delete policy, and update/delete are revoked, so status can't be changed by the requester.
- A `before insert` trigger sets owner, status (`submitted`), timestamps and clears operator fields, trims text, and enforces 5 requests per user per day (advisory lock against parallel inserts).
- The client generates the id; a retry that hits the primary key (23505) is treated as sent.
- Entry points: "Can't find your plant? Request it" at the bottom of the plant-type picker and the Field Guide (including empty search results, pre-filled with the search). Status list: Settings → Plant requests, with "Open its guide" once an available request's species is in the installed app.
- Operator workflow: edit `status`, `public_update`, `resolved_species_id`, `available_in_version` in the Supabase table editor. No desktop queue yet.

The original proposal follows for reference.

This was a proposed feature contract, not an applied migration. Users should be able to request a missing plant type without changing their personal collection. An owner-operated desktop tool could later triage requests and assemble reviewed plant packs. No delivery promise or automatic plant identification is implied.

## Recommended first release

Add “Can’t find your plant? Request a plant” to the plant-type chooser and Field Guide search results, including empty results. Pre-fill the search phrase but let the user edit it. Ask for a common name (required, 1–120 trimmed characters), optional botanical name (up to 160), and optional context (up to 1000). No requester email, urgency vote, or photo is necessary for the MVP. Never silently attach a user’s plant photos or account details.

Use a small form with an honest success message: “Request received. You can check its status here.” Provide My requests in Learn or Settings. A network failure leaves the draft intact. Retries reuse a client-generated request UUID, so a timeout does not create duplicates. Do not add a pending request as a selectable species, create a personal Plant record, or guess a watering routine. Users can keep using custom type text in the existing form.

Default delivery: curate accepted plants into a normal app content release. This fits the current bundled architecture and avoids building a remote catalog before requests have demonstrated demand. A desktop admin tool can follow once the queue exists; the Supabase dashboard is enough for an initial operator workflow.

## Proposed data contract

Keep `plants` for each user’s living collection. Add one public API-facing table, `plant_requests`, for intake and requester-visible status. Suggested columns:

| Column | Proposed shape and purpose |
|---|---|
| `id` | UUID primary key; client-generated idempotency key |
| `owner_id` | UUID, default `auth.uid()`, FK to auth users with cascade delete |
| `common_name` | Trimmed text, 1–120 characters |
| `scientific_name` | Nullable text, at most 160 characters; supplied name is unverified |
| `notes` | Nullable text, at most 1000 characters |
| `status` | Checked text: submitted, reviewing, planned, available, declined; server default submitted |
| `public_update` | Nullable short operator-written message, visible to this requester |
| `resolved_species_id` | Nullable stable guide slug; a release reference, not a FK to personal `plants` |
| `available_in_version` | Nullable app/content release string; set when shipped |
| `created_at`, `updated_at` | Server-maintained timestamps, not client-controlled |

Indexes: `(owner_id, created_at desc)` for My requests and `(status, created_at)` for triage. Keep FK relationships owner-safe. Do not force global uniqueness on free-text plant names: synonyms, spelling and cultivars make it unreliable. Identify duplicates during review; optionally suppress repeated active submissions from the same owner after normalization.

Operator notes, assignment, duplicate links and change history belong in a **separate private admin table** such as `private.plant_request_work`, keyed by request ID with cascade delete. RLS filters rows, not the sensitive columns inside a visible row. Do not put secret review notes alongside public updates and assume a Swift select list protects them. Add the private table only when the workflow needs it; it is unnecessary for a minimal status-only queue.

## Permissions and submission path

Use an authenticated Edge Function for submission in the proposed MVP. It verifies the user token, derives owner ID from that verified user, validates only the three input text fields and the UUID, and inserts a fixed submitted status. The user cannot supply status, release metadata, timestamps or another owner. Handle duplicate UUID retries by returning the existing row only when it belongs to that requester; a conflicting ID from another owner returns a generic conflict without exposing data.

RLS allows signed-in users to SELECT only their own requests. Anonymous users get no access. Do not grant ordinary clients direct INSERT/UPDATE/DELETE if using this submission endpoint; the trusted function performs controlled writes. Add a withdrawal endpoint later if needed. Enforce modest per-owner submission limits at the server, not just in the form. A database-backed quota check and insert should be atomic so parallel calls cannot bypass it. Pick and document a limit before implementation; a proposed starting point is five per day, with a humane retry message. Validate both character lengths and HTTP payload size.

Admin queue access goes through an authenticated operator backend. Verify a server-managed operator allowlist or role on every admin call; user-editable profile metadata must not grant it. A desktop binary contains public connection settings and an operator login, **never a Supabase service-role key**. Privileged credentials, if used, stay in the backend. Keep private operator data out of requester responses. Define deletion/retention behavior when implementing the queue; cascade dependent work when deleting a request/account. This follows Supabase’s [RLS guidance](https://supabase.com/docs/guides/database/postgres/row-level-security) and [Edge Function authentication guidance](https://supabase.com/docs/guides/functions/auth).

## Operator workflow and separate desktop app

An eventual macOS queue could show status filters, oldest requests, normalized candidate names and counts, then an inspector with public request text, private notes, taxonomy decision, artwork previews and a completion checklist. It should authenticate the operator and use narrow endpoints for queue reads and status transitions. Framework choice remains open; do not build it just to collect requests.

Suggested workflow:

1. Submitted → reviewing: verify the name and check the existing catalog/synonyms. Ask for clarification through a public update if needed; an in-app reply mechanism is future work, so do not imply a chat exists.
2. Reviewing → planned: accept the species/group, choose stable guide and icon IDs, and record artwork/content requirements. Decline ambiguous or out-of-scope requests with a clear public explanation. Related requests may share a fulfillment pack without exposing requester identities.
3. Use [the artwork skill](../ai-workflow/skills/plant-artwork/SKILL.md) to prepare references, prompts, asset candidates and manifest. Draft, source-check and review care/anatomy/health text separately.
4. Integrate and test the chosen pack in a branch/content release. Ready artwork is not yet available in an installed app. Track readiness in private work notes without labeling it shipped.
5. Planned → available only after the app/content release is actually accessible, recording its version and guide slug. Older installed versions should say “Available in version …”; show an Open guide action only if the local catalog contains the slug. Status fetch on app open is sufficient initially; push/email is out of scope.

Operator transitions and release updates are server-validated and auditable; use expected `updated_at` or a revision number to reject stale conflicting edits. Publishing a pack and changing a request status are distinct actions. A failed release leaves the request planned. Requests already fulfilled by an existing entry can become available after verifying the installed content reference.

## What fulfillment actually requires in this app

A full entry normally includes a transparent shelf/profile icon, a botanical study plate, a health comparison plate, anatomy labels/hotspots, Light and Water lessons, cautious health cards, sources and accessibility descriptions. Shared-care and pest art are shared assets, not three more pictures required for every plant. Do not fabricate an image-based diagnosis or mark generated botanical imagery verified automatically.

Current integration points:

- `Model/Models.swift`: `PlantIcon` enum, raw asset key, labels and guide mapping.
- `Model/ShelfLayout.swift`: exhaustive icon placement switch; measure the visible pot base/centre, not trailing leaves. Calibrate scale and three-column shelf contact.
- `Assets.xcassets/Plants`, `Botanical`, `Health`: inspect actual naming and existing image sets before import.
- The four `Resources/FieldGuide/FieldGuide*.json` files: stable slug, dimensions, sources, anatomy and health references. Identify uses the annotated plate; do not write a duplicate essay.
- Species/icon picker and routing tests, collection-size assumptions in tests, schema/content docs and reference manifests. Existing icon field accepts lower-case letters/underscores up to 40 characters; guide slugs can use hyphens, so store distinct IDs.

Adding a valid icon raw key to an app release does not itself require changing `plants.icon`’s SQL format check. Audit Codable compatibility when adding enum cases: an older app may fail to decode an unknown raw value from synced plant data. Before shipping new choices, implement and test tolerant fallback while preserving the stored raw ID, or gate choices by supported client version. A placeholder must not overwrite the newer value on an older client’s ordinary edit.

## Optional later remote catalog

A desktop tool cannot make runtime images/guide entries appear in this app today: the enum, asset catalog and JSON loader are compiled/bundled. Immediate delivery would be a second project: stable catalog IDs, a published catalog/version table, versioned image storage, a signed-off manifest, caching/offline fallback, image validation and a UI that supports data-driven icons instead of only enum cases. Keep catalog availability separate from per-user request access. Release a pack atomically only after its images and reviewed content are complete; never expose partially generated drafts. Decide that architecture before promising instant fulfillment.

## Acceptance checks for implementation

- Two test users cannot read one another’s requests; anonymous access fails.
- A malicious submitter cannot forge owner, status, timestamps, private notes or release metadata; direct forbidden table writes fail.
- Timeout retries with the same UUID do not duplicate requests; quota enforcement survives parallel requests.
- Non-operators cannot access queue/admin endpoints; desktop contains no privileged database credential.
- Validation, offline failure, empty My requests, declined/planned/available states, and old app versions have useful UI.
- A newly integrated plant renders in picker, shelf, details, guide and health views; sources and image dimensions match. Older-client unknown-icon behavior is covered.
- Request stays planned until its content is released. Account deletion removes its request records and dependent private notes.

Before implementation, settle only the remaining product choices: confirmation of bundled-release delivery, whether request photos are worth adding later, and when a desktop admin tool becomes useful. The recommendations above allow an MVP without waiting for those later additions.
