-- Plant requests: users ask for a plant type the app doesn't have yet (docs/PLANT_REQUESTS.md).
-- Run once in the Supabase dashboard: SQL Editor → New query → paste → Run.
--
-- Design notes
-- * A request is not a Plant: it never adds a species or a care routine. Accepted plants ship
--   in a later app update; the owner (operator) updates status in the Supabase dashboard.
-- * Users can add requests and read their own. They can't change or delete them, and they
--   can't set status, operator notes, release fields or timestamps: a trigger fills those in.
-- * The client generates the id, so a retry after a timeout can't create a duplicate.
-- * Up to 5 requests per user per day, enforced in the database (not just the form).

create table public.plant_requests (
  id                    uuid primary key,
  owner_id              uuid not null default auth.uid() references auth.users (id) on delete cascade,
  common_name           text not null check (char_length(btrim(common_name)) between 1 and 120),
  scientific_name       text check (scientific_name is null or char_length(scientific_name) <= 160),
  notes                 text check (notes is null or char_length(notes) <= 1000),
  status                text not null default 'submitted'
                          check (status in ('submitted', 'reviewing', 'planned', 'available', 'declined')),
  -- Short message from the operator, shown to the requester.
  public_update         text check (public_update is null or char_length(public_update) <= 500),
  -- Field Guide slug once the plant ships, e.g. 'bird-of-paradise'.
  resolved_species_id   text check (resolved_species_id is null or char_length(resolved_species_id) <= 60),
  available_in_version  text check (available_in_version is null or char_length(available_in_version) <= 20),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create index plant_requests_owner_idx  on public.plant_requests (owner_id, created_at desc);
create index plant_requests_status_idx on public.plant_requests (status, created_at);

-- Server-owned fields and the daily limit. Runs as the caller, so RLS still applies.
create function public.prepare_plant_request() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.owner_id := auth.uid();
  new.common_name := btrim(new.common_name);
  new.scientific_name := nullif(btrim(new.scientific_name), '');
  new.notes := nullif(btrim(new.notes), '');
  new.status := 'submitted';
  new.public_update := null;
  new.resolved_species_id := null;
  new.available_in_version := null;
  new.created_at := now();
  new.updated_at := now();
  -- Serialise this user's inserts so parallel requests can't slip past the limit.
  perform pg_advisory_xact_lock(hashtextextended(new.owner_id::text, 0));
  if (select count(*) from public.plant_requests
        where owner_id = new.owner_id and created_at > now() - interval '1 day') >= 5 then
    raise exception 'You can send up to 5 plant requests a day. Try again tomorrow.'
      using errcode = 'P0001';
  end if;
  return new;
end $$;

create trigger plant_requests_prepare
  before insert on public.plant_requests
  for each row execute function public.prepare_plant_request();

-- Operator edits (dashboard) keep updated_at current.
create function public.touch_plant_request() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger plant_requests_touch
  before update on public.plant_requests
  for each row execute function public.touch_plant_request();

alter table public.plant_requests enable row level security;

create policy "Read own plant requests" on public.plant_requests
  for select to authenticated using ((select auth.uid()) = owner_id);
create policy "Submit own plant requests" on public.plant_requests
  for insert to authenticated with check ((select auth.uid()) = owner_id);
-- No update or delete policy: requesters can't change a request after sending it.

revoke all on public.plant_requests from anon;
revoke update, delete, truncate on public.plant_requests from authenticated;

revoke execute on function public.prepare_plant_request() from public, anon, authenticated;
revoke execute on function public.touch_plant_request()   from public, anon, authenticated;
