# Plan de implementación del backoffice de El Clave

## Estado actual

- El primer usuario administrador ya fue creado en Supabase.
- La app móvil Flutter ya usa Supabase Auth con `anon key`.
- No existe todavía una interfaz de backoffice en el repositorio.
- No se debe poner `service_role` en Flutter, Flutter Web ni variables públicas.
- El flujo móvil actual publica lugares con `approval_status = 'approved'`; por tanto, el backoffice debe empezar como panel de control, revisión de reportes y mantenimiento de datos, no asumir que todos los lugares están pendientes.

## Decisión recomendada

Crear el backoffice como una aplicación web separada, dentro de una carpeta propia (`backoffice/`), usando Supabase Auth y las mismas tablas. Esto mantiene aisladas las rutas administrativas y evita llenar el flujo móvil con lógica de moderación.

La primera versión puede ser Flutter Web si se desea reutilizar Dart y la identidad visual. Si se prioriza una web interna más ligera, puede ser una aplicación web independiente con el cliente oficial de Supabase. La decisión de framework debe tomarse antes de instalar dependencias.

## Fase 0 — Seguridad y contrato de datos

Antes de crear pantallas:

1. Confirmar que el usuario admin tiene una fila en `public.profiles` con `role = 'admin'`.
2. Confirmar RLS habilitado en `profiles`, `categories`, `places`, `place_activities`, `place_images`, `favorites`, `reviews` y `place_reports`.
3. Confirmar que existe `public.is_staff()` y que devuelve `true` para `moderator` y `admin` usando `auth.uid()`.
4. Crear políticas staff explícitas para leer/actualizar los recursos del backoffice.
5. Confirmar que las operaciones de cambio de roles no se hagan desde el navegador con privilegios elevados.
6. Activar MFA para el usuario administrador.

Consulta de verificación del admin:

```sql
select u.id, u.email, p.display_name, p.role
from auth.users u
join public.profiles p on p.id = u.id
where lower(u.email) = lower('MY_EMAIL_HERE');
```

Contrato mínimo recomendado para `is_staff()`:

```sql
select public.is_staff();
```

La función debe consultar el perfil de `auth.uid()` y considerar staff únicamente a `moderator` y `admin`.

## Fase 1 — Shell y autenticación

- Pantalla de login exclusiva del backoffice.
- Restauración de sesión con Supabase Auth.
- Guard de ruta: sin sesión → login; sesión sin rol staff → acceso denegado.
- Cierre de sesión.
- Indicador del usuario y rol actual.
- Layout responsive con navegación lateral:
  - Dashboard
  - Lugares
  - Reportes
  - Usuarios
  - Categorías
  - Configuración

## Fase 2 — Dashboard

Tarjetas y consultas:

- Total de lugares.
- Lugares aprobados, pendientes, rechazados y suspendidos.
- Reportes abiertos y en revisión.
- Usuarios registrados recientemente.
- Últimos lugares creados.

Los datos deben venir de consultas RLS permitidas o de vistas/RPC protegidas; no de la `service_role key`.

## Fase 3 — Lugares

Listado con:

- Búsqueda por nombre, dirección y municipio.
- Filtro por `approval_status`.
- Filtro por actividades.
- Filtro por fecha de creación.
- Paginación.

Detalle con:

- Nombre, descripción, dirección y municipio.
- Coordenadas en mapa.
- Actividades y características.
- Teléfono/WhatsApp.
- Imágenes de `place_images`.
- Propietario desde `profiles`.

Acciones staff:

- Aprobar.
- Rechazar.
- Suspender.
- Restaurar.

Cada acción debe pedir confirmación y, para rechazar/suspender, un motivo. La tabla actual no tiene una columna de auditoría, por lo que el registro de actor/motivo requiere una tabla o mecanismo adicional antes de producción.

## Fase 4 — Reportes

- Lista de reportes `open` y `reviewing`.
- Filtro por `report_type`.
- Detalle del lugar y del usuario que reportó.
- Cambiar estado a `reviewing`, `resolved` o `dismissed`.
- Registrar una nota del moderador cuando el esquema lo permita.

La definición real de `report_type` debe confirmarse en Supabase. La documentación local espera: `wrong_info`, `closed`, `duplicate`, `inappropriate`, `other`.

## Fase 5 — Usuarios y roles

Primera versión de solo lectura:

- Buscar por email/nombre.
- Ver perfil y fecha de registro.
- Ver rol actual.

Promoción/degradación de roles:

- No debe ejecutarse con un `update` directo desde el cliente si el usuario puede manipular la petición.
- Requiere una Edge Function protegida o RPC `security definer` con validación estricta del admin actual.
- Esta función queda fuera de la primera entrega y no debe implementarse con `service_role` en el navegador.

## Fase 6 — Categorías e imágenes

- CRUD de categorías activas/inactivas.
- Orden de categorías.
- Gestión de imágenes y textos alternativos.
- Políticas de Storage separadas y verificadas.

## Criterios de aceptación

- Un usuario sin sesión no puede entrar al panel.
- Un usuario con rol `user` u `owner` recibe acceso denegado.
- `moderator` puede revisar lugares/reportes según sus políticas.
- `admin` puede acceder a todas las secciones autorizadas.
- Ninguna clave `service_role` aparece en código cliente, assets, `.env` público o build.
- Los cambios fallidos muestran el error de Supabase sin filtrar secretos.
- Las listas tienen estados de carga, vacío y error.
- Las acciones destructivas requieren confirmación.

## Orden recomendado de ejecución

1. Verificar `role = admin`, RLS, `is_staff()` y políticas remotas.
2. Elegir Flutter Web o web independiente.
3. Crear shell/login protegido.
4. Construir dashboard.
5. Construir lugares.
6. Construir reportes.
7. Añadir usuarios en modo lectura.
8. Añadir categorías/imágenes.
9. Diseñar la operación protegida de cambio de roles.
10. Probar con cuentas `user`, `moderator` y `admin`.

