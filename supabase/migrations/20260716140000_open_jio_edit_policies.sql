-- Editing a jio needs an UPDATE policy on events (there was none) and a DELETE
-- policy on statuses for un-inviting.

CREATE POLICY "Users can update own events" ON open_jio_events
  FOR UPDATE USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Senders can delete statuses for their events" ON open_jio_invite_statuses
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM open_jio_events
      WHERE id = event_id AND user_id = auth.uid()
    )
  );
