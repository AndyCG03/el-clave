-- Esquema base de El Clave.
begin;

create extension if not exists pgcrypto;
create extension if not exists postgis;

do $$ begin create type public.app_role as enum ('user','owner','moderator','admin'); exception when duplicate_object then null; end $$;
do $$ begin create type public.approval_status as enum ('pending','approved','rejected','suspended'); exception when duplicate_object then null; end $$;
do $$ begin create type public.report_status as enum ('open','reviewing','resolved','dismissed'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  phone text,
  avatar_path text,
  role public.app_role not null default 'user',
  home_point geography(point,4326),
  preferences jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name_es text not null,
  icon_name text,
  sort_order integer not null default 0,
  active boolean not null default true
);

create table if not exists public.places (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references public.profiles(id) on delete set null,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  slug text not null unique,
  description text,
  address text,
  municipality text,
  province text not null default 'La Habana',
  location geography(point,4326) not null,
  phone text,
  whatsapp text,
  price_label text,
  noise_level text not null default 'moderate' check (noise_level in ('silent','low','moderate','music')),
  capacity integer not null default 0 check (capacity >= 0),
  is_private boolean not null default false,
  has_wifi boolean not null default false,
  has_power boolean not null default false,
  has_ac boolean not null default false,
  has_seating boolean not null default true,
  has_restroom boolean not null default false,
  has_printer boolean not null default false,
  has_projector boolean not null default false,
  approval_status public.approval_status not null default 'pending',
  source text not null default 'owner',
  rating_avg numeric(3,2) not null default 0 check (rating_avg between 0 and 5),
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.place_activities (
  place_id uuid not null references public.places(id) on delete cascade,
  activity text not null check (activity in ('trabajo','futbol','estudio','reunion','crear','grabar','relajarte','otras')),
  primary key (place_id, activity)
);

create table if not exists public.place_images (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  storage_path text not null,
  alt_text text,
  is_main boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, place_id)
);

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text check (comment is null or char_length(comment) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, place_id)
);

create table if not exists public.place_reports (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  report_type text not null,
  description text,
  status public.report_status not null default 'open',
  moderator_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table if not exists public.map_releases (
  id uuid primary key default gen_random_uuid(), region_slug text not null,
  version text not null, storage_path text not null, size_bytes bigint not null,
  sha256 text not null, min_zoom numeric not null, max_zoom numeric not null,
  bounds jsonb not null, published_at timestamptz not null default now()
);

create table if not exists public.user_map_downloads (
  user_id uuid not null references public.profiles(id) on delete cascade,
  map_release_id uuid not null references public.map_releases(id) on delete cascade,
  downloaded_at timestamptz not null default now(), local_path text,
  primary key (user_id, map_release_id)
);

create table if not exists public.refresh_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token_hash text not null unique, device_id text, expires_at timestamptz not null,
  revoked_at timestamptz, created_at timestamptz not null default now()
);

-- Sincroniza auth.users con profiles para que owner_id siempre cumpla la FK.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'display_name',''), split_part(coalesce(new.email,''),'@',1), ''))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

-- Repara cuentas creadas antes del trigger.
insert into public.profiles (id, display_name)
select u.id, coalesce(nullif(u.raw_user_meta_data->>'display_name',''), split_part(coalesce(u.email,''),'@',1), '')
from auth.users u left join public.profiles p on p.id = u.id where p.id is null;

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.places enable row level security;
alter table public.place_activities enable row level security;
alter table public.place_images enable row level security;
alter table public.favorites enable row level security;
alter table public.reviews enable row level security;
alter table public.place_reports enable row level security;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles for select to authenticated using (id = auth.uid());
drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles for insert to authenticated with check (id = auth.uid());
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists categories_public_read on public.categories;
create policy categories_public_read on public.categories for select to anon, authenticated using (active = true);
drop policy if exists places_public_read on public.places;
create policy places_public_read on public.places for select to anon, authenticated using (approval_status = 'approved' or owner_id = auth.uid());
drop policy if exists places_owner_insert on public.places;
create policy places_owner_insert on public.places for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists places_owner_update on public.places;
create policy places_owner_update on public.places for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists place_activities_public_read on public.place_activities;
create policy place_activities_public_read on public.place_activities for select to anon, authenticated using (true);
drop policy if exists place_activities_owner_insert on public.place_activities;
create policy place_activities_owner_insert on public.place_activities for insert to authenticated with check (exists (select 1 from public.places p where p.id = place_id and p.owner_id = auth.uid()));
drop policy if exists place_images_public_read on public.place_images;
create policy place_images_public_read on public.place_images for select to anon, authenticated using (true);

drop policy if exists favorites_select_own on public.favorites;
create policy favorites_select_own on public.favorites for select to authenticated using (user_id = auth.uid());
drop policy if exists favorites_insert_own on public.favorites;
create policy favorites_insert_own on public.favorites for insert to authenticated with check (user_id = auth.uid());
drop policy if exists favorites_delete_own on public.favorites;
create policy favorites_delete_own on public.favorites for delete to authenticated using (user_id = auth.uid());
drop policy if exists reviews_public_read on public.reviews;
create policy reviews_public_read on public.reviews for select to anon, authenticated using (true);
drop policy if exists reviews_insert_own on public.reviews;
create policy reviews_insert_own on public.reviews for insert to authenticated with check (user_id = auth.uid());
drop policy if exists reports_select_own on public.place_reports;
create policy reports_select_own on public.place_reports for select to authenticated using (user_id = auth.uid());
drop policy if exists reports_insert_own on public.place_reports;
create policy reports_insert_own on public.place_reports for insert to authenticated with check (user_id = auth.uid());

create index if not exists places_location_gist on public.places using gist (location);
create index if not exists places_status_idx on public.places (approval_status, updated_at desc);
create index if not exists places_category_idx on public.places (category_id);

commit;
