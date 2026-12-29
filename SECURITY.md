# Seguridad

Si encuentras una vulnerabilidad, **no abras un issue público**. Repórtala en privado desde [Security → Report a vulnerability](https://github.com/AndyCG03/el-clave/security/advisories/new) con los pasos para reproducirla y su impacto.

La clave `anon` de Supabase es pública por diseño: la protección depende de las políticas RLS y de los permisos por columna de [`supabase/migrations`](supabase/migrations). Un fallo en ellos sí es una vulnerabilidad.
