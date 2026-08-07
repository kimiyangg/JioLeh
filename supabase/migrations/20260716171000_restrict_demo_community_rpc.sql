-- The function seeds real relationships, so it must stay signed-in only.
-- Project-level grants can otherwise expose it to anon over the REST RPC API.
revoke execute on function public.join_demo_community() from anon;
grant execute on function public.join_demo_community() to authenticated;
