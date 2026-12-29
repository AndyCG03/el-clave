> **Documento histórico.** No ejecutes su SQL: está incompleto y tiene permisos demasiado amplios. El esquema vigente está en [`supabase/migrations/`](../../supabase/migrations/).

# El Clave — Plan de integración con Supabase

> Mapa (`.pmtiles`) = siempre local, en el dispositivo.
> Lugares, usuarios, guardados, reportes = Supabase.

---

## 0. Modelo de acceso: qué requiere cuenta y qué no

Antes de tocar código, define esta regla — es la base de todo lo demás:

| Acción | ¿Requiere login? |
|---|---|
| Ver el mapa | No |
| Explorar lugares, ver condiciones, disponibilidad | No |
| Buscar y filtrar | No |
| Ver detalle de un lugar | No |
| Guardar un lugar (❤️) | **Sí** |
| Reportar un cambio | **Sí** |
| Ver "Mis lugares" / perfil | **Sí** |
| Descargar mapas offline | No |

**Regla general:** todo lo que es *lectura pública* (explorar) funciona sin cuenta. Todo lo que *escribe algo asociado a una persona* (guardar, reportar, perfil) exige login. Esto se modela con **Supabase Auth + Row Level Security (RLS)**, no solo con lógica en la app — la base de datos rechaza la escritura si no hay sesión, aunque alguien intente saltarse la UI.

---

## 1. Crear el proyecto en Supabase

1. Ve a [supabase.com](https://supabase.com) → **New project**.
2. Nombre: `el-clave` (o el que prefieras).
3. Elige una contraseña de base de datos fuerte y **guárdala** (la necesitarás para conexiones directas, no solo para la API).
4. Región: la más cercana a tus usuarios reales (si la mayoría está en Cuba/Caribe, elige la región de US East o la más próxima disponible).
5. Espera 1-2 minutos a que aprovisione el proyecto.
6. En **Project Settings → API**, copia:
   - `Project URL`
   - `anon public key` (esta sí va en el cliente Flutter, es pública por diseño y se restringe con RLS)

---

## 2. Esquema de base de datos (SQL)

Ve a **SQL Editor** en el dashboard de Supabase y corre esto:

```sql
-- ─────────────────────────────────────────────
-- Tabla de lugares (lectura pública, escritura solo admin/reportes)
-- ─────────────────────────────────────────────
create table places (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  lat double precision not null,
  lng double precision not null,
  availability text not null default 'unknown'
    check (availability in ('available', 'partial', 'unavailable', 'unknown')),
  has_wifi boolean default false,
  has_power boolean default false,
  has_ac boolean default false,
  noise_level text default 'moderate'
    check (noise_level in ('silent', 'low', 'moderate', 'music')),
  has_seating boolean default true,
  has_restroom boolean default false,
  capacity int default 0,
  is_private boolean default false,
  has_printer boolean default false,
  has_projector boolean default false,
  price_label text default '',
  good_for text[] default '{}',           -- ej: {'trabajo','estudio'}
  rating numeric(2,1) default 0.0,
  updated_at timestamptz default now(),
  created_at timestamptz default now()
);

-- ─────────────────────────────────────────────
-- Lugares guardados por usuario (requiere auth)
-- ─────────────────────────────────────────────
create table saved_places (
  user_id uuid references auth.users(id) on delete cascade,
  place_id uuid references places(id) on delete cascade,
  saved_at timestamptz default now(),
  primary key (user_id, place_id)
);

-- ─────────────────────────────────────────────
-- Reportes comunitarios (requiere auth)
-- ─────────────────────────────────────────────
create table reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  place_id uuid references places(id) on delete cascade,
  message text,
  created_at timestamptz default now()
);

-- ─────────────────────────────────────────────
-- Perfil extendido (además de auth.users)
-- ─────────────────────────────────────────────
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  favorite_activity text,
  created_at timestamptz default now()
);
```

## 3. Row Level Security (RLS) — el modelo de acceso hecho regla de base de datos

```sql
-- Activa RLS en todas las tablas
alter table places enable row level security;
alter table saved_places enable row level security;
alter table reports enable row level security;
alter table profiles enable row level security;

-- places: cualquiera puede leer, nadie escribe desde el cliente (solo admin/backend)
create policy "places son públicos para leer"
  on places for select
  using (true);

-- saved_places: solo el dueño puede ver/crear/borrar sus propios guardados
create policy "usuario ve sus propios guardados"
  on saved_places for select
  using (auth.uid() = user_id);

create policy "usuario guarda sus propios lugares"
  on saved_places for insert
  with check (auth.uid() = user_id);

create policy "usuario borra sus propios guardados"
  on saved_places for delete
  using (auth.uid() = user_id);

-- reports: cualquier usuario autenticado puede crear, solo ve los suyos
create policy "usuario autenticado crea reportes"
  on reports for insert
  with check (auth.uid() = user_id);

create policy "usuario ve sus propios reportes"
  on reports for select
  using (auth.uid() = user_id);

-- profiles: cada quien ve y edita solo su propio perfil
create policy "usuario ve su propio perfil"
  on profiles for select
  using (auth.uid() = id);

create policy "usuario edita su propio perfil"
  on profiles for update
  using (auth.uid() = id);

create policy "usuario crea su propio perfil"
  on profiles for insert
  with check (auth.uid() = id);
```

> Con esto, aunque alguien manipule la app o llame a la API directamente, **no puede guardar lugares ni escribir reportes sin sesión** — la regla vive en la base de datos, no solo en la UI.

## 4. Storage para fotos de lugares

En **Storage** del dashboard:

1. Crea un bucket llamado `place-photos`.
2. Márcalo como **público** (lectura pública, ya que las fotos de lugares no son privadas).
3. Política de subida: solo usuarios autenticados pueden subir (si vas a permitir que la comunidad suba fotos junto con reportes).

```sql
create policy "cualquiera puede ver fotos de lugares"
  on storage.objects for select
  using (bucket_id = 'place-photos');

create policy "usuarios autenticados suben fotos"
  on storage.objects for insert
  with check (bucket_id = 'place-photos' and auth.role() = 'authenticated');
```

## 5. Configurar Auth en Supabase

En **Authentication → Providers**:

- Activa **Email** (magic link o email+contraseña, tu decisión).
- Opcional: activa **Google** / **Apple** para reducir fricción de registro (recomendado para una app de consumo como esta).

En **Authentication → URL Configuration**, agrega el deep link de tu app (para que el magic link o el callback de OAuth regrese a la app):

```
elclave://login-callback
```

---

## 6. Plan de trabajo con el agente (prompts sugeridos)

Dale estos prompts **en orden**, uno a la vez, revisando el resultado antes de pasar al siguiente. No le pidas todo junto — cada uno depende de que el anterior esté bien.

### Prompt 1 — Instalar el SDK y configurar el cliente

```
Agrega el paquete supabase_flutter a pubspec.yaml. Crea un archivo
lib/data/supabase_client.dart que inicialice Supabase con la URL y
anon key del proyecto (dejar como variables de entorno / constantes
separadas, no hardcodeadas en el código fuente). Inicialízalo en
main.dart antes de correr la app.
```

### Prompt 2 — Modelo de autenticación con modo invitado

```
Implementa un AuthService en lib/data/auth_service.dart usando
supabase_flutter, con:
- signInWithEmail(email) → magic link
- signOut()
- currentUser (stream que emite null si no hay sesión)
- isAuthenticated (bool)

En el HomeShell, el usuario puede navegar libremente por Explorar,
Mapa, y ver detalle de lugares SIN estar autenticado. Solo al intentar:
(a) guardar un lugar (botón corazón),
(b) reportar un cambio,
(c) entrar a la pestaña Perfil real (no como invitado),
debe interceptarse la acción y mostrar una pantalla/modal de login
obligatorio, con un botón "Continuar explorando" que lo regresa sin
loguearse. No uses guards agresivos en toda la app — solo en esas
tres acciones puntuales.
```

### Prompt 3 — Pantalla de login/registro

```
Crea lib/screens/auth_screen.dart con un diseño consistente con la
identidad de El Clave (paleta AppColors, tipografía Sora/Inter),
con:
- Campo de email + botón "Enviar enlace de acceso" (magic link)
- Texto "o continúa explorando sin cuenta" como link secundario que
  cierra la pantalla sin loguear
- Manejo de estado de carga y error (ej: email inválido, error de red)
No agregues contraseña tradicional a menos que lo pidas explícitamente
después — empezar solo con magic link simplifica el flujo.
```

### Prompt 4 — Reemplazar MockPlacesService por PlacesApiService real

```
En lib/data/places_service.dart, implementa PlacesApiService que
implemente la interfaz PlacesService existente, consultando la tabla
"places" de Supabase en vez de mock_places.dart. Mapea cada fila a
un objeto Place (mismos campos ya definidos en models/place.dart).
Mantén MockPlacesService intacto como fallback para desarrollo/tests
sin conexión a Supabase.
```

### Prompt 5 — Guardar lugares reales (requiere auth)

```
Implementa SavedPlacesService en lib/data/saved_places_service.dart
que:
- toggleSaved(placeId) → inserta o borra en la tabla saved_places
  usando el user_id de la sesión actual
- getSavedPlaces() → trae los lugares guardados del usuario actual
  (join con la tabla places)
Conecta esto al botón de guardar en place_detail_screen.dart y a la
lista real en saved_screen.dart, reemplazando los datos mock. Si el
usuario no está autenticado al tocar "Guardar", dispara el flujo de
auth_screen.dart en vez de intentar la escritura.
```

### Prompt 6 — Reportes comunitarios

```
Implementa ReportsService en lib/data/reports_service.dart con
createReport(placeId, message). Conecta el botón "Reportar cambio"
de place_detail_screen.dart a un modal simple de texto libre que
envía el reporte. Requiere autenticación igual que "Guardar".
```

### Prompt 7 — Cache local para modo offline (opcional pero recomendado)

```
Agrega el paquete hive (o sqflite) para cachear localmente la última
lista de lugares obtenida de Supabase. Cuando PlacesApiService no
pueda conectar (sin Internet), debe devolver automáticamente los
datos cacheados en vez de fallar, y la UI debe mostrar el
OfflineBanner existente indicando "Estás usando datos guardados".
```

### Prompt 8 — Perfil real

```
Reemplaza los datos mock de profile_screen.dart por datos reales de
la tabla profiles (nombre, actividad favorita) y del email de sesión
de Supabase Auth. Agrega botón de cerrar sesión. Si el usuario entró
en modo invitado (sin login), muestra en su lugar un estado vacío
invitando a crear cuenta, sin romper la navegación a Explorar/Mapa.
```

---

## 7. Checklist antes de pasar a producción

- [ ] RLS activado y probado en las 4 tablas (intenta escribir sin sesión desde otra herramienta como Postman — debe fallar)
- [ ] `anon key` en el código, nunca la `service_role key` (esa nunca va en el cliente)
- [ ] Bucket de fotos con política de lectura pública / escritura solo autenticada
- [ ] Deep link de auth callback configurado (Android/iOS)
- [ ] Modo invitado probado: explorar, ver mapa y detalle sin sesión funciona completo
- [ ] Acciones que requieren cuenta (guardar, reportar, perfil) redirigen correctamente a login
- [ ] Cache local funcionando cuando se corta la conexión a Supabase (no solo al mapa)
