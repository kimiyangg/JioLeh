-- created_by is what the place policies below key off.
alter table public.places
add column created_by uuid references auth.users(id);

alter table public.user_pins
alter column user_id set not null;

alter table public.user_pins
alter column place_id set not null;

alter table public.user_pins
add constraint user_pins_user_place_uniq unique (user_id, place_id);

alter table public.user_pins
add column created_at timestamp with time zone not null default now();

create or replace function public.are_friends(user_a uuid, user_b uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.friendships
    where status = 'accepted'
      and ((requester_id = user_a and addressee_id = user_b)
        or (requester_id = user_b and addressee_id = user_a))
  );
$$;

create policy "read all places"
on public.places for select to authenticated
using (true);

create policy "insert own places"
on public.places for insert to authenticated
with check (created_by = auth.uid());

create policy "update own places"
on public.places for update to authenticated
using (created_by = auth.uid())
with check (created_by = auth.uid());

create policy "manage own pins"
on public.user_pins for all to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "read friends pins"
on public.user_pins for select to authenticated
using (is_private is not true and public.are_friends(auth.uid(), user_id));
