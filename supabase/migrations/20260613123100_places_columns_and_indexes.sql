alter table public.places
add column created_at timestamp with time zone not null default now();

-- When the cached provider data was last refreshed.
alter table public.places
add column refreshed_at timestamp with time zone;

-- Two users pinning the same provider place must share one row.
create unique index places_provider_uniq
on public.places (provider, provider_place_id)
where provider_place_id is not null;

create index places_lat_lng_idx
on public.places (latitude, longitude);
