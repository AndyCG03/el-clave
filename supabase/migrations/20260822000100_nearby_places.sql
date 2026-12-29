-- Ejecutar en Supabase -> SQL Editor.
-- La app llama a esta función con los parámetros lat, lng y radius_m.

create or replace function public.nearby_places(
  lat double precision,
  lng double precision,
  radius_m integer default 5000
)
returns setof public.places
language sql
stable
security invoker
set search_path = public
as $$
  select p.*
  from public.places p
  where p.approval_status = 'approved'
    and st_dwithin(
      p.location,
      st_setsrid(st_makepoint(lng, lat), 4326)::geography,
      radius_m
    )
  order by st_distance(
    p.location,
    st_setsrid(st_makepoint(lng, lat), 4326)::geography
  );
$$;

grant execute on function public.nearby_places(double precision, double precision, integer)
to anon, authenticated;

-- Fuerza a PostgREST a detectar la función inmediatamente.
notify pgrst, 'reload schema';

-- Verificación:
-- select proname, pg_get_function_arguments(oid)
-- from pg_proc
-- where pronamespace = 'public'::regnamespace
--   and proname = 'nearby_places';
