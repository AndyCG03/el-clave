> **Documento histórico.** No ejecutes su SQL: está incompleto y tiene permisos demasiado amplios. El esquema vigente está en [`supabase/migrations/`](../../supabase/migrations/).

# Esquema SQL de El Clave para Supabase

Ejecuta este bloque completo en **Supabase → SQL Editor**. Está pensado para un proyecto nuevo y usa un único modelo consistente.

```sql
begin;

create extension if not exists pgcrypto;
create extension if not exists postgis;

do $$ begin create type public.app_role as enum ('user','owner','moderator','admin'); exception when duplicate_object then null; end $$;
do $$ begin create type public.approval_status as enum ('pending','approved','rejected','suspended'); exception when duplicate_object then null; end $$;
do $$ begin create type public.availability_type as enum ('available','partial','unavailable','unknown'); exception when duplicate_object then null; end $$;
do $$ begin create type public.report_status as enum ('open','reviewing','resolved','dismissed'); exception when duplicate_object then null; end $$;
do $$ begin create type public.report_type as enum ('wrong_info','closed','duplicate','inappropriate','other'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '', phone text, avatar_path text,
  role public.app_role not null default 'user', preferences jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(), slug text not null unique, name_es text not null,
  icon_name text, sort_order integer not null default 0, active boolean not null default true
);

create table if not exists public.places (
  id uuid primary key default gen_random_uuid(), owner_id uuid references public.profiles(id) on delete set null,
  category_id uuid references public.categories(id) on delete set null, name text not null, slug text not null unique,
  description text, address text, municipality text, province text not null default 'La Habana',
  location geography(point,4326) not null, phone text, whatsapp text, price_label text,
  noise_level text not null default 'moderate' check (noise_level in ('silent','low','moderate','music')),
  capacity integer not null default 0 check (capacity >= 0), is_private boolean not null default false,
  has_wifi boolean not null default false, has_power boolean not null default false, has_ac boolean not null default false,
  has_seating boolean not null default true, has_restroom boolean not null default false,
  has_printer boolean not null default false, has_projector boolean not null default false,
  approval_status public.approval_status not null default 'pending', source text not null default 'owner',
  rating_avg numeric(3,2) not null default 0 check (rating_avg between 0 and 5), rating_count integer not null default 0,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

create table if not exists public.place_activities (
  place_id uuid not null references public.places(id) on delete cascade,
  activity text not null check (activity in ('trabajo','futbol','estudio','reunion','crear','grabar','relajarte','otras')),
  primary key (place_id, activity)
);
create table if not exists public.place_images (
  id uuid primary key default gen_random_uuid(), place_id uuid not null references public.places(id) on delete cascade,
  storage_path text not null, alt_text text, is_main boolean not null default false, sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade,
  created_at timestamptz not null default now(), primary key (user_id, place_id)
);
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade, rating integer not null check (rating between 1 and 5),
  comment text check (comment is null or char_length(comment) <= 2000), created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), unique (user_id, place_id)
);
create table if not exists public.availability_updates (
  id uuid primary key default gen_random_uuid(), place_id uuid not null references public.places(id) on delete cascade,
  availability public.availability_type not null, note text, updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create table if not exists public.place_reports (
  id uuid primary key default gen_random_uuid(), place_id uuid not null references public.places(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade, report_type public.report_type not null,
  description text, status public.report_status not null default 'open', moderator_note text,
  created_at timestamptz not null default now(), resolved_at timestamptz
);

create index if not exists places_location_gist on public.places using gist (location);
create index if not exists places_status_idx on public.places (approval_status, updated_at desc);
create index if not exists places_category_idx on public.places (category_id);
create index if not exists availability_place_time_idx on public.availability_updates (place_id, created_at desc);
create index if not exists reviews_place_time_idx on public.reviews (place_id, created_at desc);
create index if not exists reports_user_idx on public.place_reports (user_id, created_at desc);

create or replace function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at = now(); return new; end $$;
drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles for each row execute function public.set_updated_at();
drop trigger if exists places_set_updated_at on public.places;
create trigger places_set_updated_at before update on public.places for each row execute function public.set_updated_at();
drop trigger if exists reviews_set_updated_at on public.reviews;
create trigger reviews_set_updated_at before update on public.reviews for each row execute function public.set_updated_at();

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'display_name',''), split_part(coalesce(new.email,''),'@',1), ''))
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.places enable row level security;
alter table public.place_activities enable row level security;
alter table public.place_images enable row level security;
alter table public.favorites enable row level security;
alter table public.reviews enable row level security;
alter table public.availability_updates enable row level security;
alter table public.place_reports enable row level security;

create policy profiles_select_own on public.profiles for select using (id = auth.uid());
create policy profiles_insert_own on public.profiles for insert with check (id = auth.uid());
create policy profiles_update_own on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());
create policy categories_public_read on public.categories for select using (active = true);
create policy places_public_read on public.places for select using (approval_status = 'approved' or owner_id = auth.uid());
create policy places_owner_insert on public.places for insert with check (owner_id = auth.uid());
create policy places_owner_update on public.places for update using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy place_activities_public_read on public.place_activities for select using (true);
create policy place_images_public_read on public.place_images for select using (true);
create policy favorites_select_own on public.favorites for select using (user_id = auth.uid());
create policy favorites_insert_own on public.favorites for insert with check (user_id = auth.uid());
create policy favorites_delete_own on public.favorites for delete using (user_id = auth.uid());
create policy reviews_public_read on public.reviews for select using (true);
create policy reviews_insert_own on public.reviews for insert with check (user_id = auth.uid());
create policy reviews_update_own on public.reviews for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy availability_public_read on public.availability_updates for select using (true);
create policy availability_insert_auth on public.availability_updates for insert with check (updated_by = auth.uid());
create policy reports_select_own on public.place_reports for select using (user_id = auth.uid());
create policy reports_insert_own on public.place_reports for insert with check (user_id = auth.uid());

insert into storage.buckets (id, name, public) values ('place-images','place-images',true)
on conflict (id) do update set public = excluded.public;
create policy place_images_bucket_read on storage.objects for select using (bucket_id = 'place-images');
create policy place_images_bucket_insert on storage.objects for insert to authenticated with check (bucket_id = 'place-images');
create policy place_images_bucket_delete on storage.objects for delete to authenticated using (bucket_id = 'place-images' and owner_id = auth.uid()::text);

commit;
```

## Después de ejecutarlo

1. Activa Email en **Authentication → Providers**.
2. Configura `elclave://login-callback` en las redirect URLs.
3. Inserta categorías y lugares iniciales.
4. Prueba RLS como usuario anónimo y autenticado.
5. En Flutter usa únicamente `Project URL` y `anon public key`; nunca `service_role`.

La aprobación de lugares y los cambios de rol deben hacerse desde el dashboard o una Edge Function protegida.
