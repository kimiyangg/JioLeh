-- Without this, saveEvent's rollback was denied by RLS and left orphaned
-- events behind when the status insert failed.
CREATE POLICY "Users can delete own events" ON open_jio_events
  FOR DELETE USING (auth.uid() = user_id);
