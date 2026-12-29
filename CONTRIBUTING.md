# Colaborar con El Clave

Gracias por estar aquí. Toda ayuda cuenta: código, diseño, textos, pruebas o una buena pregunta.

## Antes de empezar

- **Fallo o idea:** abre un [issue](https://github.com/AndyCG03/el-clave/issues/new/choose).
- **Cambio pequeño:** envía el pull request directamente.
- **Cambio grande:** abre primero un issue para acordar el enfoque y no trabajar en balde.
- **Fallo de seguridad:** no abras un issue; sigue [SECURITY.md](SECURITY.md).

## Preparar el entorno

Sigue [Empezar](README.md#empezar) con tu propio proyecto de Supabase. Para ejecutar solo las pruebas basta con copiar `.env.example` a `.env`.

## Enviar un cambio

1. Haz un fork y crea una rama: `git checkout -b mejora/filtro-de-precio`.
2. Haz el cambio, con una prueba si modificas lógica.
3. Comprueba que todo pasa:

   ```bash
   flutter analyze --no-fatal-infos
   flutter test
   ```

4. Abre el pull request explicando qué cambia y por qué. Si toca la interfaz, incluye capturas en modo claro y oscuro.

## Criterios del proyecto

- **Sin conexión primero.** Piensa qué ve la persona cuando no hay internet.
- **Colores** desde `AppColors`; no añadas otros ni gradientes.
- **Textos** en español, breves y con tildes.
- **Base de datos:** añade una migración nueva en `supabase/migrations`; no edites las anteriores. Toda tabla necesita RLS, y los campos sensibles, permisos por columna.
- **Secretos:** nunca subas `.env`, claves ni datos personales reales.

Al participar aceptas el [código de conducta](CODE_OF_CONDUCT.md) y que tu aporte se publique bajo la [licencia MIT](LICENSE).
