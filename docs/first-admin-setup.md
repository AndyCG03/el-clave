# Crear el primer administrador

Este procedimiento no inserta directamente en `auth.users` y no usa `service_role` en Flutter.

## 1. Crear la cuenta normalmente

Elige una de estas opciones:

- Regístrate desde la pantalla de registro de la aplicación.
- En Supabase abre **Authentication → Users → Add user** y crea el usuario.

El trigger `on_auth_user_created` debe crear automáticamente la fila correspondiente en `public.profiles`.

Verifica que exista:

```sql
select u.id, u.email, p.display_name, p.role
from auth.users u
left join public.profiles p on p.id = u.id
where u.email = 'MY_EMAIL_HERE';
```

## 2. Promover el perfil existente

Ejecuta manualmente en **Supabase → SQL Editor**, sustituyendo el correo:

```sql
update public.profiles
set role = 'admin', updated_at = now()
where id = (
  select id
  from auth.users
  where lower(email) = lower('MY_EMAIL_HERE')
);
```

Comprueba el resultado:

```sql
select u.email, p.id, p.display_name, p.role
from auth.users u
join public.profiles p on p.id = u.id
where lower(u.email) = lower('MY_EMAIL_HERE');
```

Debe devolver `role = admin`.

## 3. Entrar al backoffice

Inicia sesión en el backoffice con ese mismo correo y contraseña. El backoffice debe validar el rol mediante Supabase/RLS; ocultar botones en la interfaz no es una medida de seguridad.

## Importante

La aplicación actual no incluye una UI para que un admin promueva a otros usuarios a `moderator` o `admin`. Esa función requiere una operación protegida separada, normalmente una Edge Function con `service_role`, y no se debe implementar desde el cliente Flutter. Tampoco se debe insertar directamente en `auth.users` mediante SQL.

