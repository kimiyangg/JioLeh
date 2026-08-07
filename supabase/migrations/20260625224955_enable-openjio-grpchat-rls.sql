ALTER TABLE public.jio_chat_messages ENABLE ROW LEVEL SECURITY;

-- A chat member is the event creator or an invitee who accepted. Security
-- definer so the check can read both tables without hitting their own RLS.
CREATE OR REPLACE FUNCTION public.can_access_jio_chat(p_event_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.open_jio_events
    WHERE id = p_event_id AND user_id = p_user_id
  )
  OR EXISTS (
    SELECT 1 FROM public.open_jio_invite_statuses
    WHERE event_id = p_event_id
      AND invitee_id = p_user_id
      AND status = 'accepted'
  );
$$;

GRANT EXECUTE ON FUNCTION public.can_access_jio_chat(uuid, uuid) TO authenticated;

CREATE POLICY "Chat members can read messages"
  ON public.jio_chat_messages
  FOR SELECT
  USING (public.can_access_jio_chat(event_id, auth.uid()));

-- The sender_id check stops a member posting as someone else.
CREATE POLICY "Chat members can send messages"
  ON public.jio_chat_messages
  FOR INSERT
  WITH CHECK (
    sender_id = auth.uid()
    AND public.can_access_jio_chat(event_id, auth.uid())
  );

ALTER PUBLICATION supabase_realtime ADD TABLE public.jio_chat_messages;
ALTER TABLE public.jio_chat_messages REPLICA IDENTITY FULL;
