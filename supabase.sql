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
