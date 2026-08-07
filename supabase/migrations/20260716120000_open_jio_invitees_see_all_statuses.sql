-- Widens the policy from own-status-only to every status on an event you were
-- invited to, so a jio card can show who is going.

DROP POLICY "Invitees can see their statuses" ON open_jio_invite_statuses;

CREATE POLICY "Invitees can see all statuses for their events" ON open_jio_invite_statuses
  FOR SELECT USING (public.is_invited_to_open_jio(event_id, auth.uid()));
