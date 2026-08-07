-- Tighten who can change a friendship, and what they can change it to.
revoke update on table public.friendships from authenticated;
-- Defence in depth: anon has no update policy today.
revoke update on table public.friendships from anon;
grant update (status) on table public.friendships to authenticated;

-- Only the addressee, only pending -> accepted.
drop policy if exists "friendships_update_by_addressee" on public.friendships;

create policy "friendships_update_by_addressee"
on public.friendships
as permissive
for update
to authenticated
using (auth.uid() = addressee_id and status = 'pending')
with check (auth.uid() = addressee_id and status = 'accepted');
