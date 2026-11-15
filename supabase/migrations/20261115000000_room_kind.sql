-- Optional additive room category. Existing names, ownership and RLS remain intact.
-- The app tolerates a server without this column and retains categories on that device.
alter table public.rooms add column if not exists kind text;
alter table public.rooms add constraint rooms_kind_length check (kind is null or char_length(kind) between 1 and 40);
comment on column public.rooms.kind is 'Stable visual category; independent of display name. Unknown future values are allowed.';
