-- Plant Watering Helper — initial schema (SPEC §5).
-- Run once in the Supabase dashboard: SQL Editor → New query → paste → Run.
-- (Or with the Supabase CLI: `supabase db push`.)
--
-- Design notes
-- * Every row belongs to one user (owner_id). Row-level security limits every
--   table to `owner_id = auth.uid()`, so users only ever see their own data.
-- * owner_id defaults to auth.uid(), so the app never has to send it.
-- * Foreign keys include owner_id, so a plant can't point at someone else's
--   room and a watering can't point at someone else's plant, even by guessing ids.
-- * Last Watered / Due Date are NOT stored; the app derives them (ADR 0001).

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.light_need as enum
  ('low', 'medium', 'bright_indirect', 'direct_sun', 'adaptable');

-- ---------------------------------------------------------------------------
-- rooms
-- ---------------------------------------------------------------------------
create table public.rooms (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name        text not null check (char_length(btrim(name)) between 1 and 40),
  created_at  timestamptz not null default now(),
  unique (id, owner_id)                       -- target for owner-safe FKs below
);
-- Room names are unique per user, ignoring case ("Kitchen" = "kitchen").
create unique index rooms_owner_name_key on public.rooms (owner_id, lower(btrim(name)));

-- ---------------------------------------------------------------------------
-- plants
-- ---------------------------------------------------------------------------
create table public.plants (
  id                      uuid primary key default gen_random_uuid(),
  owner_id                uuid not null default auth.uid() references auth.users (id) on delete cascade,
  room_id                 uuid,
  name                    text not null check (char_length(btrim(name)) between 1 and 40),
  species                 text check (char_length(species) <= 60),
  light_need              public.light_need,
  watering_interval_days  int  not null check (watering_interval_days between 1 and 60),
  notes                   text check (char_length(notes) <= 1000),
  photo_path              text,
  -- Plant Icon asset name, e.g. 'monstera'. Format-checked only, so new icons
  -- can ship in the app without a database change.
  icon                    text check (icon ~ '^[a-z][a-z_]{0,39}$'),
  created_at              timestamptz not null default now(),
  unique (id, owner_id),
  -- Deleting a room moves its plants to No Room (room_id → null, owner kept).
  foreign key (room_id, owner_id) references public.rooms (id, owner_id)
    on delete set null (room_id)
);
create index plants_owner_idx on public.plants (owner_id);
create index plants_room_idx  on public.plants (room_id);

-- ---------------------------------------------------------------------------
-- waterings
-- ---------------------------------------------------------------------------
create table public.waterings (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  plant_id    uuid not null,
  watered_at  timestamptz not null default now(),
  note        text check (char_length(note) <= 280),
  foreign key (plant_id, owner_id) references public.plants (id, owner_id) on delete cascade
);
create index waterings_plant_time_idx on public.waterings (plant_id, watered_at desc);
create index waterings_owner_idx      on public.waterings (owner_id);

-- "Not in the future" can't be a CHECK (now() changes), so it's a trigger.
-- Allows 5 minutes of phone clock drift.
create function public.reject_future_watering()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.watered_at > now() + interval '5 minutes' then
    raise exception 'watered_at cannot be in the future'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger waterings_not_future
  before insert or update of watered_at on public.waterings
  for each row execute function public.reject_future_watering();

-- ---------------------------------------------------------------------------
-- postponements
-- ---------------------------------------------------------------------------
create table public.postponements (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  plant_id    uuid not null,
  created_at  timestamptz not null default now(),
  days        int  not null check (days between 1 and 14),
  note        text check (char_length(note) <= 280),
  foreign key (plant_id, owner_id) references public.plants (id, owner_id) on delete cascade
);
create index postponements_plant_time_idx on public.postponements (plant_id, created_at desc);
create index postponements_owner_idx      on public.postponements (owner_id);

-- ---------------------------------------------------------------------------
-- reminder_days: one row per weekday per user (1 = Sunday … 7 = Saturday,
-- matching Calendar.component(.weekday) in Swift).
-- ---------------------------------------------------------------------------
create table public.reminder_days (
  owner_id  uuid     not null default auth.uid() references auth.users (id) on delete cascade,
  weekday   smallint not null check (weekday between 1 and 7),
  time      time     not null default '09:00',
  enabled   boolean  not null default true,
  primary key (owner_id, weekday)
);

-- Seed the 7 rows when someone signs up for the first time.
create function public.seed_reminder_days()
returns trigger
language plpgsql
security definer          -- runs as the function owner so it can insert for the new user
set search_path = ''
as $$
begin
  insert into public.reminder_days (owner_id, weekday)
  select new.id, d from generate_series(1, 7) as d
  on conflict do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created_seed_reminders
  after insert on auth.users
  for each row execute function public.seed_reminder_days();

-- Users who signed up before this migration ran get their rows too.
insert into public.reminder_days (owner_id, weekday)
select u.id, d from auth.users u cross join generate_series(1, 7) as d
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Row-level security: each user sees and changes only their own rows.
-- `(select auth.uid())` is evaluated once per query instead of once per row.
-- ---------------------------------------------------------------------------
alter table public.rooms         enable row level security;
alter table public.plants        enable row level security;
alter table public.waterings     enable row level security;
alter table public.postponements enable row level security;
alter table public.reminder_days enable row level security;

create policy "Own rooms" on public.rooms
  for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

create policy "Own plants" on public.plants
  for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

create policy "Own waterings" on public.waterings
  for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

create policy "Own postponements" on public.postponements
  for all to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

-- Reminder days are edited, never added or removed (always exactly 7).
create policy "Read own reminder days" on public.reminder_days
  for select to authenticated using ((select auth.uid()) = owner_id);
create policy "Update own reminder days" on public.reminder_days
  for update to authenticated
  using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

-- Signed-out visitors (the `anon` role) get nothing at all.
revoke all on public.rooms, public.plants, public.waterings,
              public.postponements, public.reminder_days from anon;

-- Only the trigger should call these, never the API.
revoke execute on function public.seed_reminder_days()     from public, anon, authenticated;
revoke execute on function public.reject_future_watering() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Storage: private bucket for plant photos, path {owner_id}/{plant_id}.jpg
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('plant-photos', 'plant-photos', false, 2 * 1024 * 1024, array['image/jpeg'])
on conflict (id) do nothing;

-- A user may only touch files inside the folder named after their own user id.
create policy "Own plant photos: read" on storage.objects
  for select to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Own plant photos: upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Own plant photos: replace" on storage.objects
  for update to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Own plant photos: delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
