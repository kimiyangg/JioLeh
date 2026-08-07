alter table public.pinned_locations
add column review text not null default '';

-- Mirrors the app-side review limit.
alter table public.pinned_locations
add constraint pinned_locations_review_length_check
check (char_length(review) <= 500);
