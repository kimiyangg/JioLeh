-- The Friends page subscribes to both for live request and leaderboard
-- updates, which only works for tables in this publication.
alter publication supabase_realtime add table public.friendships;
alter publication supabase_realtime add table public.point_transactions;
