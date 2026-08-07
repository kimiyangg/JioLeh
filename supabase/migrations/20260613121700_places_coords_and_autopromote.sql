-- Coordinates are required by the map.
alter table public.places
alter column latitude set not null;

alter table public.places
alter column longitude set not null;

alter table public.places
add column status text not null default 'approved';

alter table public.places
add column source text not null default 'provider';

alter table public.places
add column pin_count integer not null default 0;

alter table public.places
add constraint places_status_check
check (status in ('pending', 'approved', 'rejected'));

alter table public.places
add constraint places_source_check
check (source in ('provider', 'user'));

-- Keeps pin_count current, and auto-approves a user-added place once two
-- distinct users have pinned it.
create or replace function public.sync_place_pin_stats()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  affected_place uuid;
  people integer;
begin
  -- new is null on delete, old is null on insert.
  if new.place_id is not null then
    affected_place := new.place_id;
  else
    affected_place := old.place_id;
  end if;

  select count(distinct user_id) into people
  from public.user_pins
  where place_id = affected_place;

  update public.places
  set pin_count = people,
      status = case
                 when source = 'user' and status = 'pending' and people >= 2
                 then 'approved'
                 else status
               end
  where id = affected_place;

  return null;
end;
$$;

create trigger trg_user_pins_sync_place_stats
after insert or delete on public.user_pins
for each row execute function public.sync_place_pin_stats();
