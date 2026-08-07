-- Nullable so free-text locations stay name-only, and a deleted place leaves
-- the event falling back to location_name.
alter table public.open_jio_events
add column place_id uuid references public.places(id) on delete set null;
