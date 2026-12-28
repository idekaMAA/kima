-- Ejecutar en Supabase > SQL Editor para cargar 6 animales de ejemplo (uno de cada estado)
-- con el teléfono ficticio 1234567890 y aprobados para verlos al instante en el mapa y el feed.
-- Reutiliza una foto ya existente en el bucket "fotos" para cumplir la regla fotos_propias.
-- Si preferís usar tu número real, reemplazá '1234567890' antes de ejecutar.

with foto as (
  select fotos_animal[1] as url
  from public.animales
  where cardinality(fotos_animal) > 0
  order by id desc
  limit 1
)
insert into public.animales
  (especie, sexo, tamano, estado, descripcion, domicilio, fecha, lat, lng, nombre, telefono, fotos_animal, fotos_lugar, aprobado)
select
  v.especie, v.sexo, v.tamano, v.estado, v.descripcion, v.domicilio, v.fecha, v.lat, v.lng,
  v.nombre, '1234567890', array[foto.url], '{}', true
from foto
cross join (values
  ('Perro', 'Macho', 'Mediano', 'Perdido: lo buscan',
   'EJEMPLO: Perro mestizo marrón claro con collar azul, responde a Toby. Se asustó con la tormenta.',
   'Barrio San Martín (zona plaza)', date '2026-12-20', -26.183, -58.175, 'Ejemplo 1'),
  ('Gato', 'Hembra', 'Chico', 'Pendiente de rescate',
   'EJEMPLO: Gatita gris atigrada refugiada en un techo bajo, necesita traslado urgente.',
   'Barrio Liborsi, calle Maipú al 400', date '2026-12-22', -26.171, -58.191, 'Ejemplo 2'),
  ('Perro', 'Hembra', 'Grande', 'Encontrado: busca dueño',
   'EJEMPLO: Perra labradora dorada muy dócil, tenía pretal rojo gastado. Está resguardada y con agua.',
   'Barrio Independencia, Av. 25 de Mayo', date '2026-12-24', -26.179, -58.165, 'Ejemplo 3'),
  ('Gato', 'Macho', 'Chico', 'En tránsito',
   'EJEMPLO: Cachorro negro con patitas blancas, ya revisado por veterinario, en hogar de tránsito.',
   'Villa del Rosario, cerca de la escuela', date '2026-12-25', -26.166, -58.172, 'Ejemplo 4'),
  ('Otro', 'No sé', 'Chico', 'En refugio',
   'EJEMPLO: Conejito blanco encontrado en la vereda tras la lluvia, al cuidado de un refugio local.',
   'Barrio Guadalupe, manzana 14', date '2026-12-26', -26.191, -58.184, 'Ejemplo 5'),
  ('Perro', 'Macho', 'Chico', 'Reencontrado con su dueño',
   'EJEMPLO: Caniche blanco encontrado desorientado; ya volvió con su familia gracias al aviso.',
   'Centro, Av. 9 de Julio y Rivadavia', current_date, -26.184, -58.169, 'Ejemplo 6')
) as v(especie, sexo, tamano, estado, descripcion, domicilio, fecha, lat, lng, nombre);

-- Cuando termines de probar, borrá los 6 ejemplos ejecutando esta línea:
-- delete from public.animales where telefono = '1234567890';
