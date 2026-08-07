-- Carries pinned_locations.photo_paths over to user_pins.
alter table public.user_pins
add column photo_paths text[] not null default '{}';

-- Both limits mirror the app.
alter table public.user_pins
add constraint user_pins_max_three_photos
check (cardinality(photo_paths) <= 3);

alter table public.user_pins
add constraint user_pins_review_length_check
check (char_length(reviews) <= 500);
