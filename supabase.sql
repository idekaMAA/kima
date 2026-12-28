-- Ejecutar una sola vez en Supabase > SQL Editor.
create table public.animales (
  id bigint generated always as identity primary key,
  creado timestamptz not null default now(),
  especie text not null check (especie in ('Perro','Gato','Otro')),
  sexo text not null check (sexo in ('Macho','Hembra','No sé')),
  tamano text not null check (tamano in ('Chico','Mediano','Grande')),
  estado text not null check (estado in ('Perdido: lo buscan','Pendiente de rescate','Encontrado: busca dueño','En tránsito','En refugio','Reencontrado con su dueño')),
  descripcion text not null check (char_length(descripcion) between 5 and 600),
  domicilio text not null check (char_length(domicilio) between 3 and 200),
  fecha date not null,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  nombre text not null check (char_length(nombre) between 2 and 80),
  telefono text not null check (telefono ~ '^[0-9]{8,15}$'),
  fotos_animal text[] not null default '{}' check (cardinality(fotos_animal) between 1 and 4),
  fotos_lugar text[] not null default '{}' check (cardinality(fotos_lugar) <= 4),
  aprobado boolean not null default false
);

alter table public.animales enable row level security;
grant select, insert on public.animales to anon;

-- El público ve solo lo aprobado y solo puede cargar registros sin aprobar.
create policy "ver aprobados" on public.animales for select to anon using (aprobado);
create policy "cargar pendientes" on public.animales for insert to anon with check (not aprobado);

-- Fotos: máximo 2 MB, solo JPG.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', true, 2097152, array['image/jpeg']);
create policy "subir fotos" on storage.objects for insert to anon with check (bucket_id = 'fotos');

alter table public.animales add column clave uuid not null default gen_random_uuid() unique;
alter table public.animales add column actualizado timestamptz not null default now();

-- El público no puede leer la clave ni fijar fechas o aprobación.
revoke select, insert, update, delete on public.animales from anon, authenticated;
grant select (id,creado,actualizado,especie,sexo,tamano,estado,descripcion,domicilio,fecha,lat,lng,nombre,telefono,fotos_animal,fotos_lugar,aprobado) on public.animales to anon;
grant insert (especie,sexo,tamano,estado,descripcion,domicilio,fecha,lat,lng,nombre,telefono,fotos_animal,fotos_lugar,clave) on public.animales to anon;

-- Quien tiene la clave puede consultar su reporte, incluso sin aprobar.
create function public.mi_reporte(p_clave uuid)
returns table (id bigint, especie text, domicilio text, estado text, aprobado boolean, actualizado timestamptz)
language sql security definer set search_path = '' as $$
  select id, especie, domicilio, estado, aprobado, actualizado from public.animales where clave = p_clave;
$$;

-- Y cambiar solo su estado (un aviso de perdido solo puede pasar a reencontrado).
create function public.actualizar_estado(p_clave uuid, p_estado text)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  update public.animales set estado = p_estado, actualizado = now()
  where clave = p_clave and (
    p_estado = 'Reencontrado con su dueño'
    or (estado = 'Perdido: lo buscan' and p_estado = 'Perdido: lo buscan')
    or (estado <> 'Perdido: lo buscan' and p_estado in ('Pendiente de rescate','Encontrado: busca dueño','En tránsito','En refugio'))
  );
  return found;
end $$;

revoke execute on function public.mi_reporte(uuid), public.actualizar_estado(uuid,text) from public;
grant execute on function public.mi_reporte(uuid), public.actualizar_estado(uuid,text) to anon;

alter table public.animales add column publicado timestamptz;
alter table public.animales add column vistas integer not null default 0;
grant select (publicado) on public.animales to anon;
update public.animales set publicado = now() where aprobado;

create table public.historial (
  id bigint generated always as identity primary key,
  animal_id bigint not null references public.animales(id) on delete cascade,
  estado text not null,
  fecha timestamptz not null default now()
);
create index on public.historial (animal_id);
alter table public.historial enable row level security;
revoke all on public.historial from anon, authenticated;
grant select on public.historial to anon;
create policy "historial de aprobados" on public.historial for select to anon
  using (exists (select 1 from public.animales a where a.id = animal_id and a.aprobado));
insert into public.historial (animal_id, estado, fecha) select id, estado, actualizado from public.animales;

-- Fecha de publicación y de cambio, también cuando se edita desde el panel.
create function public.marcar_fechas() returns trigger language plpgsql set search_path = '' as $$
begin
  if new.aprobado and new.publicado is null then new.publicado = now(); end if;
  if tg_op = 'UPDATE' then
    if new.estado is distinct from old.estado then new.actualizado = now(); end if;
  end if;
  return new;
end $$;
create trigger fechas before insert or update on public.animales for each row execute function public.marcar_fechas();

create function public.guardar_historial() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.estado is not distinct from old.estado then return new; end if;
  end if;
  insert into public.historial (animal_id, estado) values (new.id, new.estado);
  return new;
end $$;
create trigger historial after insert or update on public.animales for each row execute function public.guardar_historial();
revoke execute on function public.guardar_historial() from public, anon, authenticated;

create function public.registrar_vista(p_id bigint) returns void language sql security definer set search_path = '' as $$
  update public.animales set vistas = vistas + 1 where id = p_id and aprobado;
$$;
drop function public.mi_reporte(uuid);
create function public.mi_reporte(p_clave uuid)
returns table (id bigint, especie text, domicilio text, estado text, aprobado boolean, actualizado timestamptz, creado timestamptz, publicado timestamptz, vistas integer)
language sql security definer set search_path = '' as $$
  select id, especie, domicilio, estado, aprobado, actualizado, creado, publicado, vistas from public.animales where clave = p_clave;
$$;
revoke execute on function public.mi_reporte(uuid), public.registrar_vista(bigint) from public;
grant execute on function public.mi_reporte(uuid), public.registrar_vista(bigint) to anon;

revoke truncate, references, trigger on public.animales, public.historial from anon, authenticated;
-- Solo fotos del almacenamiento propio (evita imágenes externas que rastreen visitas).
alter table public.animales add constraint fotos_propias check (
  array_to_string(fotos_animal || fotos_lugar, ' ') ~ '^(https://crwtfnfhaimetalknuty\.supabase\.co/storage/v1/object/public/fotos/[0-9a-f-]{36}\.jpg ?)*$'
);
-- En avisos de perdidos el punto se guarda aproximado (unos 100 m): puede ser la casa de alguien.
create function public.aproximar_perdidos() returns trigger language plpgsql set search_path = '' as $$
begin
  if new.estado = 'Perdido: lo buscan' then
    new.lat = round(new.lat::numeric, 3); new.lng = round(new.lng::numeric, 3);
  end if;
  return new;
end $$;
create trigger aproximar before insert on public.animales for each row execute function public.aproximar_perdidos();

-- ===== Avisos sin cuenta: correo opcional (privado) y cola de notificaciones =====
-- El correo NO se agrega a los permisos de lectura: nunca es público.
alter table public.animales add column email text
  check (email is null or (char_length(email) <= 120 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'));
grant insert (email) on public.animales to anon;

create table public.notificaciones (
  id bigint generated always as identity primary key,
  animal_id bigint not null references public.animales(id) on delete cascade,
  canal text not null check (canal in ('email','whatsapp')),
  destino text not null,
  asunto text not null,
  mensaje text not null,
  creado timestamptz not null default now(),
  enviado timestamptz,
  error text
);
alter table public.notificaciones enable row level security;
revoke all on public.notificaciones from anon, authenticated;

-- Encola un aviso al recibir el reporte, al publicarlo y cada vez que cambia de estado.
-- Va al correo si lo dejaron; si no, al WhatsApp del celular del reporte.
create function public.encolar_aviso() returns trigger language plpgsql security definer set search_path = '' as $$
declare
  asunto text; texto text;
  que text := lower(new.especie) || ' en ' || new.domicilio;
begin
  if tg_op = 'INSERT' then
    asunto := 'Recibimos tu reporte';
    texto := 'Recibimos tu reporte de ' || que || '. Te avisamos cuando esté publicado.';
  elsif new.aprobado and not old.aprobado then
    asunto := 'Tu reporte ya está publicado';
    texto := 'Tu reporte de ' || que || ' ya se ve en el mapa.';
  elsif new.estado is distinct from old.estado then
    asunto := 'Tu reporte cambió de estado';
    texto := 'El estado de tu reporte de ' || que || ' ahora es: ' || new.estado || '.';
  else
    return new;
  end if;
  texto := texto || ' Para verlo o actualizarlo (sin cuenta): https://idekamaa.github.io/rescate-animal-formosa/?r=' || new.clave;
  insert into public.notificaciones (animal_id, canal, destino, asunto, mensaje)
  values (new.id, case when new.email is null then 'whatsapp' else 'email' end,
          coalesce(new.email, '549' || new.telefono), asunto, texto);
  return new;
end $$;
create trigger avisar after insert or update on public.animales for each row execute function public.encolar_aviso();
revoke execute on function public.encolar_aviso() from public, anon, authenticated;

-- Recordatorio cada 24 h a quien tiene un "Pendiente de rescate" sin confirmar.
-- Requiere la extensión pg_cron (Database > Extensions). Descomentar para activarlo:
-- select cron.schedule('recordar-pendientes', '0 12 * * *', $$
--   insert into public.notificaciones (animal_id, canal, destino, asunto, mensaje)
--   select id, case when email is null then 'whatsapp' else 'email' end, coalesce(email, '549' || telefono),
--     '¿Sigue pendiente de rescate?',
--     '¿El ' || lower(especie) || ' de ' || domicilio || ' sigue pendiente? Confirmá o actualizá el estado: https://idekamaa.github.io/rescate-animal-formosa/?r=' || clave
--   from public.animales where estado = 'Pendiente de rescate' and actualizado < now() - interval '24 hours';
-- $$);

-- ===== Feedback / sugerencias (privado: el público solo puede enviar, nunca leer) =====
create table public.feedback (
  id bigint generated always as identity primary key,
  creado timestamptz not null default now(),
  tipo text not null check (tipo in ('Sugerencia','Error','Consulta')),
  mensaje text not null check (char_length(mensaje) between 5 and 800),
  contacto text check (contacto is null or char_length(contacto) <= 120),
  contexto text check (contexto is null or char_length(contexto) <= 200)
);
alter table public.feedback enable row level security;
revoke all on public.feedback from anon, authenticated;
grant insert (tipo, mensaje, contacto, contexto) on public.feedback to anon;
create policy "enviar feedback" on public.feedback for insert to anon with check (true);
