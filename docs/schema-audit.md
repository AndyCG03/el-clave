# Auditoría del esquema Supabase frente a Flutter

Auditoría de solo lectura basada en el esquema adjunto y el código actual de `lib/`. No modifica la base de datos.

## Resultado

### Coincidencias

- `ActivityTag` en `lib/models/place.dart` coincide exactamente con el check de `place_activities`: `trabajo`, `futbol`, `estudio`, `reunion`, `crear`, `grabar`, `relajarte`, `otras`.
- `NoiseLevel` coincide con `places.noise_level`: `silent`, `low`, `moderate`, `music`.
- `PlaceDto` usa columnas existentes de `places`: `id`, `name`, `rating_avg`, `has_wifi`, `has_power`, `has_ac`, `noise_level`, `has_seating`, `has_restroom`, `capacity`, `is_private`, `has_printer`, `has_projector`, `price_label`, `updated_at`.
- `UserDataService` usa las relaciones existentes `favorites → places` y `places → place_activities`.
- `AuthService` usa Supabase Auth y el trigger de perfiles; no accede directamente a `auth.users` desde Flutter.
- La publicación usa `owner_id`, los campos de contacto existentes, `location geography(point,4326)` y `approval_status`.

### Discrepancias o riesgos

1. **`PlaceDto.availability` no es una columna de `places`.** El DTO acepta `availability` porque el RPC `nearby_places` puede devolver un valor calculado. Para una consulta directa de `places`, el DTO usa `unknown` si no viene en el resultado. No es un campo persistido de la tabla.

2. **`distance_m`, `distance_meters`, `distance`, `lat` y `lng` tampoco son columnas de `places`.** Son campos esperados opcionalmente desde `nearby_places`; la geometría persistida es `location`.

3. **La geometría puede llegar como WKT o GeoJSON.** `PlaceDto` interpreta GeoJSON (`{coordinates: [...]}`), pero una consulta PostgREST puede devolver `POINT(lng lat)` como texto dependiendo de la vista/RPC. Si el RPC devuelve WKT, debe normalizarse en el RPC o añadirse un parser WKT al DTO.

4. **`report_type` está incompleto en el esquema adjunto.** `place_reports.report_type` aparece como `USER-DEFINED`, pero la lista adjunta de enums solo incluye `app_role`, `approval_status` y `report_status`. El repositorio documenta un enum adicional `report_type` con `wrong_info`, `closed`, `duplicate`, `inappropriate`, `other`. La base debe tener ese tipo o la tabla no es reproducible desde el esquema adjunto.

5. **No hay modelo/servicio Flutter para varias tablas.** Actualmente no se consumen desde `lib/`: `categories`, `place_images`, `reviews`, `place_reports`, `map_releases`, `user_map_downloads` y `refresh_sessions`. Esto no es un error de esquema; son funcionalidades todavía no implementadas.

6. **Categorías no son necesarias en el flujo actual.** `category_id` existe y es nullable, pero el formulario actual clasifica mediante `place_activities` y filtros. No debe hacerse obligatorio sin cambiar el producto.

7. **No existe `is_staff()` en el repositorio.** Tampoco hay políticas documentadas que otorguen a `moderator`/`admin` acceso de backoffice. Las políticas actuales son de propietario/usuario. El backoffice necesitará una función helper y políticas staff en una migración separada.

## RLS que debe verificarse en Supabase

El repositorio no puede leer el catálogo de políticas remoto. En Supabase ejecuta:

```sql
select c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in (
    'profiles','categories','places','place_activities',
    'place_images','favorites','reviews','place_reports'
  )
order by c.relname;
```

Las ocho filas deben devolver `rls_enabled = true`.

Comprueba el helper y las políticas staff:

```sql
select n.nspname, p.proname
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.proname = 'is_staff';

select schemaname, tablename, policyname, roles, cmd
from pg_policies
where schemaname = 'public'
  and (policyname ilike '%staff%' or qual ilike '%is_staff%' or with_check ilike '%is_staff%');
```

Si ambas consultas no devuelven resultados, el helper/políticas de backoffice todavía no existen. No se deben simular en la UI: deben añadirse posteriormente como migración protegida.

