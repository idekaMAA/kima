# Rescate Animal Formosa
Mapa público de animales perdidos y encontrados durante la inundación.

## Publicar en GitHub Pages
1. Subí estos archivos a la raíz del repositorio (rama `main`).
2. Settings > Pages > Deploy from a branch > `main` / `(root)`.

## Base de datos
Ya está creada (proyecto `rescate-animal-formosa` en Supabase) y `config.js` apunta a ella.
`supabase.sql` queda como copia del esquema; no hace falta volver a ejecutarlo.

## Moderar
En Supabase > Table Editor > `animales`, poné `aprobado = true` para publicar un registro.
Para cambiar el estado (por ejemplo, a "Reencontrado con su dueño"), editá la columna `estado`.

## Privacidad
El teléfono, el nombre y el domicilio del hallazgo son públicos en los registros aprobados.
Las fotos quedan accesibles para quien tenga su enlace, incluso antes de aprobar el registro.
Cualquiera puede subir fotos al almacenamiento: revisalo cada tanto.

## Mis reportes
Cada reporte tiene una clave privada guardada en el dispositivo (y en el enlace privado). Con ella se puede cambiar el estado sin cuenta.
Los avisos aparecen solo al abrir la página; todavía no hay notificaciones al celular.

Cada reporte guarda su historial de estados y un contador aproximado de aperturas. El recordatorio de pendientes es cada 24 h.
