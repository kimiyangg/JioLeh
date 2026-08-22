-- `delete_own_account()` could never succeed: Supabase guards `storage.objects`
-- with a `protect_delete()` trigger that rejects direct SQL deletes
-- ("Direct deletion from storage tables is not allowed", SQLSTATE 42501), so
-- the whole function aborted and no account could be deleted.
--
-- Storage rows are now left to the client, which removes the files through the
-- Storage API before calling this. That needs a delete policy for chat photos,
-- which only had upload and read policies until now: chat photos are stored
-- under the event's folder rather than the uploader's, so ownership is matched
-- on `owner` rather than the path.

create policy "Users can delete their own chat photos"
on storage.objects for delete
to authenticated
using (bucket_id = 'chat-photos' and owner = auth.uid());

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

  -- Storage is deliberately not touched here; see the note at the top.

  -- profiles cascades from auth.users, and user_pins, friendships,
  -- point_transactions, explored_tiles, suggested_place_impressions,
  -- blocked_users and the demo community enrolment all cascade from profiles.
  delete from auth.users where id = v_user;
end;
$$;

revoke execute on function public.delete_own_account() from anon, public;
grant execute on function public.delete_own_account() to authenticated;
