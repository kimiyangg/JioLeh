-- Credits the OpenJio sender when an invitee accepts. Security definer because
-- RLS (user_id = auth.uid()) stops the invitee crediting someone else.
create or replace function public.award_jio_points_on_accept()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  sender_id uuid;
begin
  select user_id into sender_id
  from public.open_jio_events
  where id = new.event_id;

  -- new.id is stable, so flipping accepted -> declined -> accepted cannot
  -- double-award.
  if not exists (
    select 1 from public.point_transactions
    where reference_id = new.id
      and reason = 'jio_created'
  ) then
    insert into public.point_transactions (user_id, amount, reason, reference_id)
    values (sender_id, 5, 'jio_created', new.id);
  end if;

  return null;
end;
$$;

create trigger trg_open_jio_invite_award_points
after update on public.open_jio_invite_statuses
for each row
when (new.status = 'accepted' and old.status is distinct from 'accepted')
execute function public.award_jio_points_on_accept();
