# Data Model

![Plant Watering Helper — Data Model](./data-model.png)

Entity-relationship diagram of the Supabase backend described in [SPEC §5](../SPEC.md#5-entities).

- **Everything is hosted in one Supabase project.** The colors show which Supabase service holds each piece:
  - **Blue: Supabase Auth.** Sign-in accounts, created when you sign in with Google. Supabase manages this table.
  - **Green: Supabase Postgres.** The app's own tables. (In Postgres they live in a schema named `public`, which is just the default *name*. It doesn't mean anyone can read them.)
  - **Tan: Supabase Storage.** Plant photos, in a *private* bucket.
- **Nothing is open to the world.** Every table has `owner_id` and one row-level security policy, `owner_id = auth.uid()`, so the database only returns rows that belong to the signed-in user. Photos have the same rule: a user can only read files in their own folder.
- `rooms → plants` is optional (0..1). Deleting a room sets `room_id` to null, which puts the plant in **No Room**.
- `plants.icon` holds a built-in illustration name (`monstera`, `snake_plant`, …). The images ship in the app, so there's nothing to store or upload; a photo, when present, is shown instead.
- Deleting a plant cascades to its `waterings` and `postponements`. The app deletes the photo object separately.
- **Last Watered**, **Due Date** and **Projected Due Dates** are computed on the device and are not columns ([ADR 0001](../adr/0001-due-date-derived-from-waterings.md)).

## Regenerate

```bash
python3 gen_erd.py data-model.svg
sed 's/width="1000" height="1240"/width="2000" height="2480"/' data-model.svg > /tmp/erd2x.svg && sips -s format png /tmp/erd2x.svg --out data-model.png
```

Rendered locally with macOS `sips`; no external service needed.
