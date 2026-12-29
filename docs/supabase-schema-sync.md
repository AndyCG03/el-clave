# Esquema Supabase sincronizado con la aplicación

Este es el esquema de referencia para la app Flutter actual. Ejecuta las migraciones en **Supabase → SQL Editor**. El script base es idempotente para tablas, funciones y políticas principales.

La app usa `SUPABASE_URL` y `SUPABASE_ANON_KEY`; nunca uses `service_role` dentro de Flutter.

El SQL vive en [`supabase/migrations/`](../supabase/migrations/). Ejecuta los archivos en orden; el último añade restricciones de seguridad necesarias.

## Contrato con Flutter

- `places.location` se envía como `POINT(longitude latitude)`.
- `owner_id` siempre es el usuario autenticado.
- La app publica con `approval_status = 'approved'` para visibilidad inmediata.
- Las actividades usan exactamente: `trabajo`, `futbol`, `estudio`, `reunion`, `crear`, `grabar`, `relajarte`, `otras`.
- `place_activities` se inserta después de crear el lugar y tiene una política RLS propia.
- Los campos opcionales de contacto soportados por la base son `phone` y `whatsapp`; no hay columnas `website` ni horario.
- El selector de categorías no es necesario para publicar; `category_id` puede quedar `NULL` y las actividades/filtros son la clasificación principal actual.

## Verificación rápida

Después de ejecutar el script, comprueba que el usuario actual tenga perfil:

```sql
select u.id, u.email, p.display_name
from auth.users u
left join public.profiles p on p.id = u.id
where u.email = 'TU_EMAIL';
```

Debe devolver una fila en `profiles`. Luego cierra sesión, inicia sesión otra vez y prueba publicar desde la app.
