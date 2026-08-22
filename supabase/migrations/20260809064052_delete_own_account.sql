-- Account deletion, required by App Store Review Guideline 5.1.1(v): an app
-- that lets a user create an account must let them delete it from inside the
-- app. The client calls this function; it removes the caller and everything
-- that belongs to them, in one transaction.

create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Not signed in';
  end if;

  -- These tables reference auth.users without ON DELETE CASCADE, so their rows
  -- have to go first or the delete at the bottom fails on a foreign key.
  delete from public.jio_chat_messages where sender_id = v_user;
  delete from public.open_jio_invite_statuses where invitee_id = v_user;
  delete from public.open_jio_events where user_id = v_user;

  -- Places are shared: other users may have pinned a place this user added, so
  -- keep the place row and drop only the authorship link.
  update public.places set created_by = null where created_by = v_user;

  -- Reports filed *about* this user stay, so a moderator can still act on a
  -- pattern of abuse after the account is gone, but they no longer name a live
  -- profile. Reports filed *by* this user cascade away with their profile.
  update public.content_reports
     set content_owner_id = null
   where content_owner_id = v_user;

  -- The client removes the caller's uploaded files through the storage API
  -- before calling this. Clearing any rows it missed stops orphaned objects
  -- from being served; the storage service reaps the unreferenced files.
  delete from storage.objects
   where bucket_id in ('pin-photos', 'profile-photos', 'chat-photos')
     and owner = v_user;

  -- profiles cascades from auth.users, and user_pins, friendships,
  -- point_transactions, explored_tiles, suggested_place_impressions,
  -- blocked_users and the demo community enrolment all cascade from profiles.
  delete from auth.users where id = v_user;
end;
$$;

-- Only a signed-in user may delete their own account. Revoking from anon
-- explicitly matters because project-level grants can otherwise leave the
-- function reachable through the REST RPC API.
revoke execute on function public.delete_own_account() from anon, public;
grant execute on function public.delete_own_account() to authenticated;
