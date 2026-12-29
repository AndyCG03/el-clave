# Arquitectura backend de El Clave

## 1. Resumen ejecutivo

El Clave es hoy un prototipo Flutter offline-first. La interfaz ya expresa los flujos principales, pero los datos todavía salen de `lib/data/mock_places.dart` y no existe autenticación.

La recomendación es:

| Capa | Tecnología | Motivo |
|---|---|---|
| Cliente | Flutter | Ya está implementado y funciona con PMTiles locales. |
| Backend | Supabase | Auth, Postgres, PostGIS, Storage, Realtime y REST generado. |
| Base de datos | PostgreSQL + PostGIS | Búsquedas por radio, índices geográficos y relaciones SQL. |
| Archivos | Supabase Storage + CDN | Imágenes de lugares y avatares sin servidor propio. |
| API | REST generado por PostgREST + Edge Functions | REST simple para CRUD; Functions para operaciones sensibles. |
| Hosting | Supabase Cloud; frontend de administración en Vercel | Coste inicial bajo y poco mantenimiento. |
| Mapas | PMTiles en Storage/CDN | El mapa base no depende de internet después de descargarlo. |
| Cache local | Drift/SQLite | Consultas, favoritos pendientes y cola de sincronización. |

No recomiendo comenzar con un backend Node.js separado: duplicaría Auth, validación, SQL, Storage y despliegue. Puede añadirse después como servicio de ingestión o moderación si el producto crece.

## 2. Estado actual del proyecto

### Modelos

`Place` contiene actualmente:

- identidad: `id`, `name`;
- ubicación: `lat`, `lng`;
- presentación: `placeholderColor`, `distanceMeters`, `updatedLabel`;
- valoración: `rating`;
- disponibilidad: `Availability` (`available`, `partial`, `unavailable`, `unknown`);
- condiciones: Wi-Fi, electricidad, aire acondicionado, asientos, baño;
- operación: capacidad, privacidad, impresora, proyector, `priceLabel`;
- clasificación: `NoiseLevel` y `List<ActivityTag> goodFor`.

`Availability`, `NoiseLevel` y `ActivityTag` son enums de UI. En backend deben persistirse como textos controlados o tablas de catálogo, no como colores ni etiquetas traducidas.

### Datos mock

`mock_places.dart` tiene seis lugares aproximados de La Habana. No contiene dirección normalizada, categoría, imágenes, propietario, descripción, reseñas ni historial de disponibilidad. La migración inicial debe conservar los seis registros como datos semilla, marcándolos como `source = 'prototype'` y `approval_status = 'approved'` solo para entorno de desarrollo.

### Flujos UI observados

- `MapScreen`: carga `assets/maps/havana.pmtiles`, muestra marcadores, búsqueda local, favoritos visuales, ubicación, brújula y navegación externa.
- `PlaceDetailScreen`: detalle, guardar, condiciones y botón “Cómo llegar”. El estado guardado todavía vive solo en memoria.
- `ExploreScreen`: lista de lugares mock.
- `SavedScreen`: usa `mockPlaces.take(3)`, por lo que debe pasar a una consulta de favoritos.
- `ProfileScreen`: perfil fijo, modo oscuro y accesos a lugares/reportes/mapa offline.
- `OwnerScreen`: formulario visual; actualmente no crea registros.
- `OfflineMapScreen`: flujo visual de descargas; La Habana está marcada como descargada, pero no existe catálogo/versionado remoto.
- `PlacesService`: ya define una frontera adecuada para reemplazar `MockPlacesService` por `SupabasePlacesService`.

## 3. Arquitectura lógica

```text
Flutter
  ├─ AuthRepository              Supabase Auth + sesión persistida
  ├─ PlacesRepository            REST/PostgREST + cache SQLite
  ├─ FavoritesRepository         mutations online/offline + outbox
  ├─ OwnerRepository             solicitudes y edición de negocios
  ├─ OfflineMapRepository        manifiestos PMTiles + descargas
  └─ SyncEngine                  reintentos, conflictos y conectividad
          │
          ├── Supabase Auth
          ├── PostgREST / RLS
          ├── Edge Functions
          ├── Postgres + PostGIS
          └── Storage/CDN
```

La app nunca debe leer directamente `mock_places.dart` desde widgets. El reemplazo debe conservar interfaces como `PlacesService`, para que la UI no cambie al cambiar el origen.

## 4. Modelo de datos PostgreSQL

Ejecutar en Supabase SQL Editor. `extensions` y RLS deben habilitarse antes de desplegar la app.

```sql
create extension if not exists pgcrypto;
create extension if not exists postgis;

create type public.app_role as enum ('user', 'owner', 'moderator', 'admin');
create type public.approval_status as enum ('pending', 'approved', 'rejected', 'suspended');
create type public.availability_type as enum ('available', 'partial', 'unavailable', 'unknown');
create type public.report_status as enum ('open', 'reviewing', 'resolved', 'dismissed');
create type public.report_type as enum ('wrong_info', 'closed', 'duplicate', 'inappropriate', 'other');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  phone text,
  avatar_path text,
  role public.app_role not null default 'user',
  home_point geography(point, 4326),
  preferences jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name_es text not null,
  icon_name text,
  sort_order int not null default 0,
  active boolean not null default true
);

create table public.places (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references public.profiles(id) on delete set null,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  slug text not null unique,
  description text,
  address text,
  municipality text,
  province text not null default 'La Habana',
  location geography(point, 4326) not null,
  phone text,
  whatsapp text,
  price_label text,
  noise_level text check (noise_level in ('silent','low','moderate','music')),
  capacity int check (capacity is null or capacity >= 0),
  is_private boolean not null default false,
  has_wifi boolean not null default false,
  has_power boolean not null default false,
  has_ac boolean not null default false,
  has_seating boolean not null default false,
  has_restroom boolean not null default false,
  has_printer boolean not null default false,
  has_projector boolean not null default false,
  approval_status public.approval_status not null default 'pending',
  source text not null default 'owner',
  rating_avg numeric(3,2) not null default 0,
  rating_count int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index places_location_gist on public.places using gist (location);
create index places_status_idx on public.places (approval_status, updated_at desc);
create index places_category_idx on public.places (category_id);
create index places_name_search_idx on public.places using gin (to_tsvector('simple', name || ' ' || coalesce(address, '')));

create table public.place_activities (
  place_id uuid references public.places(id) on delete cascade,
  activity text not null check (activity in ('trabajo','futbol','estudio','reunion','crear','grabar','relajarte','otras')),
  primary key (place_id, activity)
);

create table public.place_images (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  storage_path text not null,
  alt_text text,
  is_main boolean not null default false,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table public.favorites (
  user_id uuid references public.profiles(id) on delete cascade,
  place_id uuid references public.places(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, place_id)
);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  comment text check (char_length(comment) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, place_id)
);

create table public.availability_updates (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  availability public.availability_type not null,
  note text,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index availability_place_time_idx on public.availability_updates(place_id, created_at desc);

create table public.place_reports (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  report_type public.report_type not null,
  description text,
  status public.report_status not null default 'open',
  moderator_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table public.map_releases (
  id uuid primary key default gen_random_uuid(),
  region_slug text not null,
  version text not null,
  storage_path text not null,
  size_bytes bigint not null,
  sha256 text not null,
  min_zoom numeric not null,
  max_zoom numeric not null,
  bounds jsonb not null,
  published_at timestamptz not null default now(),
  unique(region_slug, version)
);

create table public.user_map_downloads (
  user_id uuid references public.profiles(id) on delete cascade,
  map_release_id uuid references public.map_releases(id) on delete cascade,
  downloaded_at timestamptz not null default now(),
  local_path text,
  primary key (user_id, map_release_id)
);

create table public.refresh_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token_hash text not null unique,
  device_id text,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
```

Supabase Auth ya gestiona los refresh tokens estándar. `refresh_sessions` solo hace falta si se necesita revocación por dispositivo o una API propia con refresh tokens rotativos.

## 5. Reglas de seguridad (RLS)

Activar RLS en todas las tablas. La API pública solo debe exponer lugares aprobados:

```sql
alter table public.profiles enable row level security;
alter table public.places enable row level security;
alter table public.favorites enable row level security;
alter table public.reviews enable row level security;
alter table public.place_reports enable row level security;

create policy "lugares aprobados son públicos"
on public.places for select
using (approval_status = 'approved' or owner_id = auth.uid());

create policy "cada usuario lee sus favoritos"
on public.favorites for select using (user_id = auth.uid());

create policy "cada usuario administra sus favoritos"
on public.favorites for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "cada usuario crea sus reseñas"
on public.reviews for insert with check (user_id = auth.uid());

create policy "cada usuario edita sus reseñas"
on public.reviews for update using (user_id = auth.uid());

create policy "cada usuario crea reportes"
on public.place_reports for insert with check (user_id = auth.uid());
```

Las operaciones de moderador/administrador deben ejecutarse en Edge Functions con la `service_role` key nunca incluida en Flutter.

## 6. Autenticación

### Flujo recomendado

1. `signUp(email, password, metadata: {display_name})` en Supabase Auth.
2. Trigger `auth.users` crea `profiles`.
3. Supabase devuelve access token y refresh token; el SDK los persiste de forma segura.
4. En cada arranque, `onAuthStateChange` restaura la sesión.
5. El cliente refresca tokens automáticamente; no debe guardar contraseñas.
6. Para cerrar sesión, `supabase.auth.signOut()` y limpiar cache privada.

### Recuperación y proveedores

- Password reset: `resetPasswordForEmail`, con deep link `elclave://reset-password`.
- Google y Apple: habilitarlos después del email/password; conservar `provider` en metadata.
- Teléfono: opcional; en Cuba puede depender de disponibilidad de SMS. No hacerlo requisito.
- Roles: `profiles.role`; cambiarlo solo desde una Function protegida. El cliente no puede autoasignarse `owner`.

### Validaciones

- Contraseña mínima de 10 caracteres.
- Normalizar email a minúsculas.
- Limitar intentos de login con rate limit del proveedor y un contador por IP/dispositivo en Edge Function.
- No registrar access tokens ni datos de ubicación exacta en logs.

## 7. API REST

Supabase expone CRUD de tablas bajo `/rest/v1`. Para una interfaz estable, crear vistas y Functions con nombres de dominio.

### Auth

```text
POST /auth/v1/signup
POST /auth/v1/token?grant_type=password
POST /auth/v1/token?grant_type=refresh_token
POST /auth/v1/recover
POST /functions/v1/logout-all-devices
```

### Usuario

```text
GET   /rest/v1/profiles?id=eq.{userId}
PATCH /rest/v1/profiles?id=eq.{userId}
GET   /rest/v1/favorites?user_id=eq.{userId}&select=place:places(*)
POST  /rest/v1/favorites
DELETE /rest/v1/favorites?user_id=eq.{userId}&place_id=eq.{placeId}
GET   /rest/v1/place_reports?user_id=eq.{userId}
```

### Lugares

Crear una Edge Function `places-search` para combinar texto, filtros y radio geográfico:

```text
GET /functions/v1/places-search?q=cafe&lat=23.1136&lng=-82.3666&radius=5000&category=work
GET /rest/v1/places/{id}                 (o vista RPC equivalente)
POST /functions/v1/owner-place-submit
PATCH /functions/v1/owner-place-update/{id}
POST /rest/v1/place_reports
```

RPC SQL para radio:

```sql
create or replace function public.nearby_places(
  lat double precision,
  lng double precision,
  radius_m integer default 5000
)
returns setof public.places
language sql stable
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
```

### Reseñas y disponibilidad

```text
GET  /rest/v1/reviews?place_id=eq.{id}&order=created_at.desc
POST /rest/v1/reviews
PATCH /rest/v1/reviews?id=eq.{reviewId}
DELETE /rest/v1/reviews?id=eq.{reviewId}
GET  /rest/v1/availability_updates?place_id=eq.{id}&order=created_at.desc&limit=1
POST /functions/v1/update-availability
```

### OpenAPI mínimo

```yaml
openapi: 3.0.3
info:
  title: El Clave API
  version: 1.0.0
servers:
  - url: https://PROJECT_REF.supabase.co
paths:
  /functions/v1/places-search:
    get:
      parameters:
        - {name: q, in: query, schema: {type: string}}
        - {name: lat, in: query, schema: {type: number}}
        - {name: lng, in: query, schema: {type: number}}
        - {name: radius, in: query, schema: {type: integer, default: 5000}}
      responses:
        '200':
          description: Lugares aprobados
  /rest/v1/favorites:
    post:
      security: [{bearerAuth: []}]
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required: [user_id, place_id]
              properties:
                user_id: {type: string, format: uuid}
                place_id: {type: string, format: uuid}
      responses:
        '201': {description: Favorito creado}
components:
  securitySchemes:
    bearerAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT
```

## 8. Integración Flutter

Añadir dependencias gradualmente:

```yaml
dependencies:
  supabase_flutter: ^2.0.0
  drift: ^2.0.0
  sqlite3_flutter_libs: ^0.5.0
  connectivity_plus: ^6.0.0
  flutter_secure_storage: ^9.0.0
```

Las versiones deben fijarse al resolverlas en el entorno CI. `supabase_flutter` ya incluye persistencia de sesión; `flutter_secure_storage` se reserva para secretos propios, no para duplicar el token del SDK.

Inicialización:

```dart
await Supabase.initialize(
  url: const String.fromEnvironment('SUPABASE_URL'),
  anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
);
final supabase = Supabase.instance.client;
```

No poner claves en el repositorio. La anon key puede estar en el binario porque RLS limita sus permisos; la service role key nunca.

`SupabasePlacesService` debe implementar el contrato existente:

```dart
class SupabasePlacesService implements PlacesService {
  final SupabaseClient client;
  SupabasePlacesService(this.client);

  @override
  Future<List<Place>> getNearbyPlaces() async {
    final rows = await client.rpc('nearby_places', params: {
      'lat': 23.1136,
      'lng': -82.3666,
      'radius_m': 5000,
    });
    return rows.map((row) => PlaceDto.fromJson(row).toModel()).toList();
  }

  @override
  Future<Place?> getPlaceById(String id) async {
    final row = await client
        .from('places')
        .select('*, place_activities(activity)')
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : PlaceDto.fromJson(row).toModel();
  }
}
```

Crear `PlaceDto` separado del modelo de UI. Así `Color placeholderColor` no contamina la API y los enums se convierten explícitamente.

## 9. Offline-first para Cuba

### Lectura

1. Abrir la app y mostrar inmediatamente el último snapshot SQLite.
2. Pintar PMTiles local sin esperar red.
3. Consultar API con timeout de 8-12 segundos.
4. Reemplazar el snapshot solo si la respuesta es válida y más nueva.
5. Mostrar estado offline solo cuando la conectividad real falle.

### Escrituras

Usar una tabla local `outbox`:

```text
id, operation, entity, entity_id, payload_json, attempts, next_retry_at, created_at
```

Favoritos, reseñas y reportes se escriben primero localmente con estado `pending`, actualizan la UI de inmediato y se reintentan con backoff 5s, 30s, 5m, 30m. Las operaciones idempotentes llevan `client_operation_id` único.

### Conflictos

- Favoritos: último estado por usuario/lugar; `DELETE` gana si tiene timestamp posterior.
- Reseñas: no sobrescribir silenciosamente; mostrar error si la versión cambió.
- Disponibilidad: conservar historial y ordenar por `created_at`; la moderación puede revertir.
- Lugares del dueño: servidor autoritativo; una edición offline vuelve a estado `pending`.

### Mapas

El PMTiles actual debe publicarse también en Storage/CDN con un manifiesto firmado (`map_releases`). Descargar a archivo temporal, comprobar SHA-256, renombrar atómicamente y conservar la versión anterior hasta validar la nueva. No descargar tiles individuales para el mapa offline.

## 10. Tiempo real

No usar WebSockets en la primera versión. Supabase Realtime puede suscribirse solo a `availability_updates` para lugares visibles, con debounce de UI. La fuente local sigue siendo válida si se pierde la conexión.

Activarlo cuando exista un caso de uso real:

```dart
supabase
    .channel('place-availability-$placeId')
    .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'availability_updates',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'place_id',
        value: placeId,
      ),
      callback: (_) => repository.refreshPlace(placeId),
    )
    .subscribe();
```

## 11. Imágenes y almacenamiento

Buckets privados para avatares y borradores; bucket público/CDN para imágenes aprobadas de lugares. El cliente sube a una ruta con UUID, nunca a un nombre controlado por el usuario:

```text
places/{place_id}/{uuid}.webp
avatars/{user_id}/{uuid}.webp
```

Limitar a WebP/JPEG, máximo 2-4 MB, redimensionar en cliente y validar MIME/tamaño en una Function. Guardar solo `storage_path` en Postgres; generar URLs firmadas cuando el bucket sea privado.

## 12. Seguridad y operación

- HTTPS obligatorio; no aceptar endpoints HTTP.
- RLS en todas las tablas y pruebas automatizadas de políticas.
- Validar JSON, longitud de textos, coordenadas dentro de Cuba/Habana y ratings 1-5.
- PostgREST parametrizado evita SQL injection; no concatenar SQL desde Flutter.
- Rate limit por IP y usuario para login, reportes, reseñas y subida de imágenes.
- Moderar contenido antes de hacerlo público.
- No guardar coordenadas exactas del usuario salvo consentimiento explícito; usar ubicación solo en memoria para cercanía/navegación.
- Rotar secretos de Functions, activar 2FA para administradores y separar proyectos `dev`, `staging`, `prod`.
- Backups diarios, PITR cuando el proyecto tenga usuarios reales y monitorización de errores.

## 13. Rendimiento y escalabilidad

Índices principales: GiST en `places.location`, B-tree en `approval_status/category_id`, GIN para búsqueda textual y `(place_id, created_at desc)` en disponibilidad/reseñas.

Para la primera etapa (cientos o pocos miles de lugares), Postgres directo es suficiente. Después:

- cachear consultas públicas populares durante 30-120 segundos;
- servir imágenes y PMTiles desde CDN;
- paginar por cursor, nunca cargar todos los lugares;
- limitar resultados geográficos a 50-100 elementos;
- mover importaciones y moderación pesada a Edge Functions/Jobs;
- añadir Redis solo cuando las métricas demuestren necesidad.

## 14. Migración desde mocks

1. Crear proyecto Supabase `dev` y ejecutar el esquema.
2. Sembrar categorías y los seis lugares de `mock_places.dart` con UUID deterministas, `source='prototype'` y coordenadas PostGIS.
3. Crear `PlaceDto` y tests de conversión enum/JSON.
4. Implementar `SupabasePlacesService` detrás del contrato `PlacesService`.
5. Cambiar `ExploreScreen`, `MapScreen` y `SavedScreen` a un repositorio compartido con estados `loading`, `stale`, `fresh`, `error`.
6. Integrar Auth y reemplazar el perfil fijo de `ProfileScreen`.
7. Persistir favoritos reales; eliminar `mockPlaces.take(3)`.
8. Conectar `PlaceDetailScreen` a reseñas, imágenes, disponibilidad y favorito remoto.
9. Convertir `OwnerScreen` en una solicitud `pending`; solo moderadores aprueban.
10. Publicar `havana.pmtiles` y reemplazar la lista visual de regiones por `map_releases`.
11. Añadir SQLite/outbox y pruebas sin red.
12. Migrar a producción con datos semilla separados y activar RLS/monitorización.

Durante la transición se puede usar un `HybridPlacesService`: API primero, cache SQLite segundo, mocks únicamente en `dev` cuando no exista cache.

## 15. Plan por entregas

### Entrega 1: base segura

- Supabase dev, esquema, RLS, seed y Auth email/password.
- Variables de entorno y cliente Flutter.
- Pruebas de registro, login, logout y recuperación.

### Entrega 2: lugares reales

- DTO/repository, búsqueda, radio PostGIS y paginación.
- Sustituir mocks de mapa/explorar/detalle.
- Storage para imágenes.

### Entrega 3: comunidad y propietarios

- Favoritos, reseñas, reportes y disponibilidad.
- Flujo `OwnerScreen` con aprobación y auditoría.
- Roles y panel de moderación mínimo.

### Entrega 4: offline-first

- Drift/SQLite, snapshot, outbox y reintentos.
- Manifiesto/versiones PMTiles y descargas verificadas.
- Pruebas con red intermitente, 2G simulado y batería limitada.

### Entrega 5: producción

- Staging/prod, backups, alertas, rate limits, CDN y métricas.
- Realtime solo para disponibilidad si el uso lo justifica.

## 16. Criterios de aceptación

- La app abre y muestra lugares/cache sin internet.
- Un usuario no puede leer lugares pendientes ni editar datos ajenos.
- Un favorito offline aparece inmediatamente y sincroniza después.
- Un dueño puede enviar un lugar, pero no publicarlo directamente.
- Las búsquedas por texto y radio devuelven resultados paginados en menos de 500 ms en backend.
- El PMTiles se valida por hash y nunca deja una descarga parcial activa.
- No hay secretos de servidor en el APK/IPA.

Esta arquitectura mantiene el coste y la complejidad bajos, aprovecha el código Flutter existente y deja una ruta clara hacia moderación, tiempo real y crecimiento sin rehacer el producto.
