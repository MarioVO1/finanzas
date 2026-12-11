-- Sección "Compras" (lista de deseos). Ejecutar en Supabase > SQL Editor.
-- Solo CREA cosas nuevas; no modifica movimientos ni las funciones existentes.
-- Se puede ejecutar más de una vez sin problema.

-- 1) Tabla -------------------------------------------------------------
create table if not exists public.compras (
  id            text primary key,
  producto      text    not null,
  categoria     text    not null check (categoria in ('Tecnología','Higiene','Decoración','Creador de contenido','Ropa','Otros')),
  precio        numeric not null default 0 check (precio >= 0),
  prioridad     text    not null default 'media' check (prioridad in ('alta','media','baja')),
  estado        text    not null default 'pendiente' check (estado in ('pendiente','comprado')),
  fecha_compra  date,
  creado        timestamptz not null default now()
);

-- Igual que el resto: nadie entra directo a la tabla, solo por las funciones con clave.
alter table public.compras enable row level security;
revoke all on table public.compras from anon, authenticated;

-- 2) Funciones (mismo chequeo de clave: public._auth) -------------------
create or replace function public.leer_compras(p_token text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', id, 'producto', producto, 'categoria', categoria, 'precio', precio,
      'prioridad', prioridad, 'estado', estado, 'fecha_compra', fecha_compra
    ) order by creado)
    from compras
  ), '[]'::jsonb);
end $function$;

create or replace function public.guardar_compra(p_token text, p_compra jsonb)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  insert into compras (id, producto, categoria, precio, prioridad, estado, fecha_compra)
  values (p_compra->>'id', p_compra->>'producto', p_compra->>'categoria',
          coalesce((p_compra->>'precio')::numeric, 0),
          coalesce(p_compra->>'prioridad', 'media'),
          coalesce(p_compra->>'estado', 'pendiente'),
          nullif(p_compra->>'fecha_compra', '')::date)
  on conflict (id) do update set producto=excluded.producto, categoria=excluded.categoria,
    precio=excluded.precio, prioridad=excluded.prioridad, estado=excluded.estado,
    fecha_compra=excluded.fecha_compra;
end $function$;

create or replace function public.borrar_compra(p_token text, p_id text)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
begin
  perform public._auth(p_token);
  delete from compras where id = p_id;
end $function$;
