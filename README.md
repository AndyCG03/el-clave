<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-blanco.png">
  <img src="docs/images/logo.png" alt="El Clave" width="420">
</picture>

### Donde se resuelve.

Encuentra dónde trabajar, estudiar, reunirte o crear en Cuba,<br>según lo que de verdad necesitas: Wi-Fi, corriente, aire, silencio.

[![CI](https://github.com/AndyCG03/el-clave/actions/workflows/ci.yml/badge.svg)](https://github.com/AndyCG03/el-clave/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-111111?logo=flutter&logoColor=B8F34A)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-PostGIS-111111?logo=supabase&logoColor=B8F34A)](https://supabase.com)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-B8F34A?labelColor=111111)](LICENSE)
[![PRs bienvenidos](https://img.shields.io/badge/PRs-bienvenidos-B8F34A?labelColor=111111)](CONTRIBUTING.md)

[Funciones](#funciones) · [Empezar](#empezar) · [Arquitectura](#arquitectura) · [Colaborar](#colabora)

</div>

<table>
  <tr>
    <td><img src="docs/images/bienvenida.png" alt="Pantalla de bienvenida"></td>
    <td><img src="docs/images/explorar.png" alt="Explorar lugares"></td>
    <td><img src="docs/images/filtros.png" alt="Filtros por condiciones"></td>
    <td><img src="docs/images/detalle.png" alt="Detalle de un lugar"></td>
  </tr>
  <tr>
    <td align="center">Bienvenida</td>
    <td align="center">Explorar</td>
    <td align="center">Filtros</td>
    <td align="center">Detalle</td>
  </tr>
</table>

<p align="center"><sub>Los lugares de las capturas son ficticios.</sub></p>

## Por qué existe

Un mapa común te dice dónde hay una cafetería. No te dice si hay corriente, si la Wi-Fi funciona o si se puede hablar por teléfono. El Clave parte de esa pregunta: **¿qué necesitas hacer hoy?**

## Funciones

- **Mapa de Cuba sin conexión.** Va dentro de la app, así que no hace falta descargar nada. Con internet puedes cambiar a OpenStreetMap para ver más detalle.
- **Búsqueda por actividad y condiciones.** Trabajo, estudio, reuniones o grabación, cruzados con Wi-Fi, electricidad, aire, ruido y privacidad.
- **Lugares cercanos** según tu ubicación, con distancia y ruta en Google Maps.
- **Modo invitado.** Explorar no exige cuenta; guardar y publicar, sí.
- **Publicar un lugar** colocando el pin exacto en el mapa.
- **Caché local**: si se va la conexión, sigues viendo los últimos lugares cargados.
- **Modo oscuro**, también en el mapa.

> [!NOTE]
> El Clave es un prototipo (v0.1.0). La plataforma de referencia es Android. La versión web tiene diseño propio con barra lateral: abre en un mapa online (OpenStreetMap) junto a la lista de lugares.

## Empezar

Necesitas [Flutter](https://docs.flutter.dev/get-started/install) 3.47 o posterior y un proyecto gratuito de [Supabase](https://supabase.com).

**1. Clona e instala**

```bash
git clone https://github.com/AndyCG03/el-clave.git
cd el-clave
flutter pub get
```

**2. Prepara la base de datos**

En **Supabase → SQL Editor**, ejecuta en orden los archivos de [`supabase/migrations`](supabase/migrations). Después añade `elclave://**` en **Authentication → URL Configuration → Redirect URLs**.

**3. Configura las claves**

```bash
cp .env.example .env
```

Rellena `.env` con la URL y la clave `anon` de tu proyecto. El archivo es obligatorio para compilar y Git lo ignora.

> [!WARNING]
> `.env` se empaqueta dentro de la app. Nunca pongas ahí la clave `service_role`.

**4. Ejecuta**

```bash
flutter run
```

La base empieza vacía: crea una cuenta y publica un lugar desde **Perfil** para verlo en Explorar.

## Arquitectura

```mermaid
flowchart LR
    UI["Pantallas<br/>lib/screens"] --> S["Servicios<br/>lib/data"]
    S --> C[("Caché local")]
    S --> B["Supabase<br/>Auth · Postgres · PostGIS"]
    UI --> M["Mapa PMTiles<br/>incluido en la app"]
    UI -. con conexión .-> O["OpenStreetMap"]
```

| Carpeta | Contenido |
|---|---|
| `lib/screens` | Explorar, mapa, detalle, filtros, guardados, perfil, publicar, acceso |
| `lib/data` | Supabase, autenticación, caché y conversión de datos |
| `lib/models` | `Place` y sus condiciones |
| `lib/theme`, `lib/widgets` | Identidad visual y componentes compartidos |
| `assets/maps` | Mapa vectorial de Cuba hasta zoom 12 |
| `supabase/migrations` | Esquema, búsqueda por radio y permisos |
| `docs` | [Diseño del backend, panel de administración y más](docs/README.md) |

## Colabora

**El Clave se construye mejor entre varios**, y no hace falta ser experto en Flutter. Si conoces Cuba, diseñas, escribes o pruebas apps, hay sitio para ti.

| Si te interesa… | Puedes empezar por… |
|---|---|
| **Flutter** | Mejorar la versión web; añadir pruebas de pantallas |
| **Supabase / SQL** | Reseñas y reportes: las tablas ya existen, falta la app |
| **Web** | El [panel de moderación](docs/backoffice-plan.md), por construir |
| **Diseño** | Fotos de lugares, ilustraciones, estados vacíos |
| **Mapas** | Más nivel de detalle sin disparar el tamaño de la app |
| **Probar** | Usarla en tu teléfono y [contar qué falla](https://github.com/AndyCG03/el-clave/issues/new/choose) |

Lee la [guía para colaborar](CONTRIBUTING.md), elige algo y abre un issue para contarlo. Las preguntas también son bienvenidas.

Si el proyecto te gusta, una ⭐ ayuda a que más gente lo encuentre.

## Licencia

Código bajo [licencia MIT](LICENSE). Los datos del mapa son © [colaboradores de OpenStreetMap](https://www.openstreetmap.org/copyright), bajo ODbL.

---

<p align="center">
  <sub>Desarrollado por <a href="https://andyclemente.com"><b>Andy Clemente Gago</b></a><br>
  <a href="https://andyclemente.com">andyclemente.com</a> · <a href="https://github.com/AndyCG03">GitHub</a> · <a href="https://www.linkedin.com/in/andy-clemente-gago/">LinkedIn</a></sub>
</p>
