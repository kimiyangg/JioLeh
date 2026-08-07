-- Deletes jios 24 hours past their event time. Runs hourly as postgres, which
-- owns the table and so bypasses RLS; cascades clear statuses and messages.

create extension if not exists pg_cron;

select cron.schedule(
  'delete-expired-open-jios',
  '0 * * * *',
  $$ delete from public.open_jio_events where date_time < now() - interval '24 hours' $$
);
