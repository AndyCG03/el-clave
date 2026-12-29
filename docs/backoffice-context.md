# Contexto para construir un backoffice de El Clave

## Objetivo

Construir una web interna para revisar la información de la app, aprobar lugares, moderar reportes y consultar usuarios. No debe ser pública ni usar la `service_role key` en el navegador.

## Fuente de datos

Supabase PostgreSQL es la fuente de verdad. El móvil usa la clave `anon`; el backoffice debe usar Supabase Auth y RLS. Las operaciones sensibles pueden pasar por Edge Functions protegidas.

## Tablas principales

- `profiles`: usuario, nombre y rol (`user`, `owner`, `moderator`, `admin`).
- `places`: lugares enviados; `approval_status` es `pending`, `approved`, `rejected` o `suspended`.
- `categories`, `place_activities`, `place_images`: clasificación y contenido.
- `favorites`, `reviews`, `availability_updates`: actividad de la comunidad.
- `place_reports`: reportes que deben revisar los moderadores.

## Módulos mínimos

1. Dashboard con pendientes, reportes abiertos y usuarios recientes.
2. Lugares con búsqueda, filtros por estado y detalle editable.
3. Moderación: aprobar, rechazar o suspender con motivo.
4. Reportes: cambiar a `reviewing`, `resolved` o `dismissed`.
5. Usuarios: consultar perfiles y cambiar roles solo desde una acción protegida.
6. Categorías e imágenes.

## Flujo de publicación

1. Un propietario autenticado crea un lugar en estado `pending`.
2. El backoffice revisa datos, coordenadas e imágenes.
3. Un moderador decide `approved`, `rejected` o `suspended`.
4. Solo los lugares `approved` aparecen en la lectura pública.
5. Registrar actor, fecha y motivo en una auditoría antes de producción.

## Consultas iniciales

```sql
select p.*, pr.display_name as owner_name
from public.places p
left join public.profiles pr on pr.id = p.owner_id
where p.approval_status = 'pending'
order by p.created_at asc;

select r.*, p.name as place_name, pr.display_name as reporter_name
from public.place_reports r
join public.places p on p.id = r.place_id
join public.profiles pr on pr.id = r.user_id
where r.status in ('open', 'reviewing')
order by r.created_at asc;

select
  count(*) filter (where approval_status = 'pending') as pending_places,
  count(*) filter (where approval_status = 'approved') as approved_places,
  count(*) filter (where approval_status = 'suspended') as suspended_places
from public.places;
```

## Seguridad

- Proteger todas las rutas con Supabase Auth.
- Permitir acceso solo a `moderator` y `admin`.
- Validar el rol en backend o Edge Functions, no solo en la UI.
- Nunca exponer `service_role` en variables públicas.
- Activar MFA para administradores.

## Primera entrega

Login, dashboard, lugares pendientes, detalle con mapa, aprobar/rechazar y reportes abiertos. Dejar reseñas avanzadas, Storage y analíticas para una segunda entrega.
