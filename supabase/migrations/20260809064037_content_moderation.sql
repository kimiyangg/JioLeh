-- User-generated content safety, required by App Store Review Guideline 1.2:
-- a way to report objectionable content, a way to block an abusive user, and
-- removal of reported content in a timely manner.
--
-- Two tables carry it: `content_reports` (what was reported and why) and
-- `blocked_users` (who a user never wants to see again). Reported pins are
-- hidden automatically once enough distinct people report them, so removal
-- does not wait on a human.

create table public.content_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  -- The reported row. `content_id` is not a foreign key because it points at a
  -- different table per `content_type`, and a report must outlive the content
  -- it is about.
  content_type text not null check (
    content_type in ('pin_review', 'chat_message', 'profile', 'open_jio')
  ),
  content_id uuid not null,
  content_owner_id uuid references public.profiles(id) on delete set null,
  reason text not null check (
    reason in ('spam', 'harassment', 'hate_speech', 'sexual_content',
               'violence', 'other')
  ),
  details text check (char_length(details) <= 500),
  status text not null default 'pending'
    check (status in ('pending', 'actioned', 'dismissed')),
  created_at timestamptz not null default now(),
  -- One report per person per piece of content, so a single user cannot inflate
  -- the auto-hide count below by reporting the same pin repeatedly.
  unique (reporter_id, content_type, content_id)
);

create index content_reports_content_idx
  on public.content_reports(content_type, content_id);
create index content_reports_status_idx
  on public.content_reports(status, created_at desc);

alter table public.content_reports enable row level security;

create policy "users can file their own reports"
  on public.content_reports for insert
  to authenticated
  with check (reporter_id = auth.uid());

-- A reporter can see what they reported, so the app can hide that content from
-- them straight away. Nobody can read anyone else's reports, and no user can
-- edit or withdraw a report once filed; moderation happens with the service
-- role, which bypasses row-level security.
create policy "users can read their own reports"
  on public.content_reports for select
  to authenticated
  using (reporter_id = auth.uid());

create table public.blocked_users (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocked_users_not_self check (blocker_id <> blocked_id)
);

create index blocked_users_blocked_idx on public.blocked_users(blocked_id);

alter table public.blocked_users enable row level security;

-- A block list is private to the person who made it: only the blocker reads,
-- adds to, or clears their own rows. The blocked user is never told.
create policy "users manage their own block list"
  on public.blocked_users for all
  to authenticated
  using (blocker_id = auth.uid())
  with check (blocker_id = auth.uid());

-- Whether either user has blocked the other. Security definer because the
-- policies above hide one direction of the pair from each side.
create or replace function public.is_blocked(user_a uuid, user_b uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.blocked_users
    where (blocker_id = user_a and blocked_id = user_b)
       or (blocker_id = user_b and blocked_id = user_a)
  );
$$;

revoke execute on function public.is_blocked(uuid, uuid) from anon, public;
grant execute on function public.is_blocked(uuid, uuid) to authenticated;

-- Blocking hides content both ways. Pins are only visible to friends, so the
-- friend-visibility policy is the place to enforce it; a blocked pair keeps its
-- friendship row (removing it would tell the blocked user something happened)
-- but stops seeing each other's pins.
alter table public.user_pins
  add column is_hidden boolean not null default false;

comment on column public.user_pins.is_hidden is
  'Set by moderation when a pin''s review or photos are reported enough times. Hidden pins stay readable to their owner only.';

drop policy if exists "read friends pins" on public.user_pins;

create policy "read friends pins"
on public.user_pins for select to authenticated
using (
  is_private is not true
  and is_hidden is not true
  and public.are_friends(auth.uid(), user_id)
  and not public.is_blocked(auth.uid(), user_id)
);

-- Reported content has to come down quickly, and a human moderator is not
-- always awake. Three different people reporting the same pin hides it from
-- everyone but its owner until the report is reviewed.
create or replace function public.hide_heavily_reported_pin()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_reports integer;
begin
  if new.content_type <> 'pin_review' then
    return new;
  end if;

  select count(*) into v_reports
  from public.content_reports
  where content_type = 'pin_review'
    and content_id = new.content_id
    and status <> 'dismissed';

  if v_reports >= 3 then
    update public.user_pins set is_hidden = true where id = new.content_id;
  end if;

  return new;
end;
$$;

create trigger hide_heavily_reported_pin_trigger
  after insert on public.content_reports
  for each row execute function public.hide_heavily_reported_pin();
