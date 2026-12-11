-- Compras, parte 2: "Recurrentes" y "Suscripciones". Ejecutar en Supabase > SQL Editor.
-- Solo CREA cosas nuevas (no toca movimientos, compras ni funciones existentes).
-- Se puede ejecutar más de una vez sin problema.

-- 1) Recurrentes -------------------------------------------------------
create table if not exists public.recurrentes (
  id         text primary key,
  producto   text    not null,
  categoria  text    not null default 'Otros' check (categoria in ('Tecnología','Higiene','Decoración','Creador de contenido','Ropa','Otros')),
  dias       integer not null check (dias between 1 and 3650),
  precio     numeric not null default 0 check (precio >= 0),
  ultima     date    not null default current_date,
  creado     timestamptz not null default now()
);

-- 2) Suscripciones -----------------------------------------------------
create table if not exists public.suscripciones (
  id      text primary key,
  nombre  text    not null,
  monto   numeric not null default 0 check (monto >= 0),
  dia     integer not null check (dia between 1 and 31),
  estado  text    not null default 'activa' check (estado in ('activa','pausada')),
  creado  timestamptz not null default now()
);

-- Igual que el resto: nadie entra directo a las tablas, solo por funciones con clave.
alter table public.recurrentes   enable row level security;
alter table public.suscripciones enable row level security;
revoke all on table public.recurrentes   from anon, authenticated;
revoke all on table public.suscripciones from anon, authenticated;

-- 3) Funciones de recurrentes (chequeo de clave: public._auth) ---------
create or replace function public.leer_recurrentes(p_token text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', id, 'producto', producto, 'categoria', categoria,
      'dias', dias, 'precio', precio, 'ultima', ultima
    ) order by creado)
    from recurrentes
  ), '[]'::jsonb);
end $function$;

create or replace function public.guardar_recurrente(p_token text, p_rec jsonb)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  insert into recurrentes (id, producto, categoria, dias, precio, ultima)
  values (p_rec->>'id', p_rec->>'producto', coalesce(p_rec->>'categoria', 'Otros'),
          (p_rec->>'dias')::integer, coalesce((p_rec->>'precio')::numeric, 0),
          coalesce(nullif(p_rec->>'ultima', '')::date, current_date))
  on conflict (id) do update set producto=excluded.producto, categoria=excluded.categoria,
    dias=excluded.dias, precio=excluded.precio, ultima=excluded.ultima;
end $function$;

create or replace function public.borrar_recurrente(p_token text, p_id text)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  delete from recurrentes where id = p_id;
end $function$;

-- 4) Funciones de suscripciones ----------------------------------------
create or replace function public.leer_suscripciones(p_token text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', id, 'nombre', nombre, 'monto', monto, 'dia', dia, 'estado', estado
    ) order by creado)
    from suscripciones
  ), '[]'::jsonb);
end $function$;

create or replace function public.guardar_suscripcion(p_token text, p_sus jsonb)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  insert into suscripciones (id, nombre, monto, dia, estado)
  values (p_sus->>'id', p_sus->>'nombre', coalesce((p_sus->>'monto')::numeric, 0),
          (p_sus->>'dia')::integer, coalesce(p_sus->>'estado', 'activa'))
  on conflict (id) do update set nombre=excluded.nombre, monto=excluded.monto,
    dia=excluded.dia, estado=excluded.estado;
end $function$;

create or replace function public.borrar_suscripcion(p_token text, p_id text)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  delete from suscripciones where id = p_id;
end $function$;
