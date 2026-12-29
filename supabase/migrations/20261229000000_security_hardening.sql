-- Cierra permisos que las políticas RLS no limitan por sí solas:
-- RLS decide qué filas se tocan; los GRANT por columna deciden qué campos.
begin;

-- Un usuario no puede asignarse un rol (user -> admin) en su propio perfil.
revoke insert, update on public.profiles from anon, authenticated;
grant insert (id, display_name, phone, avatar_path, home_point, preferences),
      update (id, display_name, phone, avatar_path, home_point, preferences)
  on public.profiles to authenticated;

-- Un propietario no puede reactivar un lugar suspendido ni alterar su valoración.
-- approval_status sí se permite al insertar: la app publica al instante.
revoke insert, update on public.places from anon, authenticated;
grant insert (owner_id, category_id, name, slug, description, address,
              municipality, province, location, phone, whatsapp, price_label,
              noise_level, capacity, is_private, has_wifi, has_power, has_ac,
              has_seating, has_restroom, has_printer, has_projector,
              source, approval_status),
      update (category_id, name, slug, description, address,
              municipality, province, location, phone, whatsapp, price_label,
              noise_level, capacity, is_private, has_wifi, has_power, has_ac,
              has_seating, has_restroom, has_printer, has_projector)
  on public.places to authenticated;

-- Los reportes nacen abiertos y sin nota de moderación.
revoke insert, update on public.place_reports from anon, authenticated;
grant insert (place_id, user_id, report_type, description)
  on public.place_reports to authenticated;

-- Tablas que la app todavía no usa: sin políticas, nadie accede desde el cliente.
alter table public.map_releases enable row level security;
alter table public.user_map_downloads enable row level security;
alter table public.refresh_sessions enable row level security;

commit;
