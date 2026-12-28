# KiMa — Rescate Animal Formosa
Mapa público y colaborativo de animales perdidos y encontrados en Formosa (nombrado en honor a Kira y Mamo).

## Moderar
En Supabase > Table Editor > `animales`, `aprobado = true` para publicar un registro.
Para cambiar el estado (por ejemplo, a "Reencontrado con su dueño"), se edita la columna `estado`.

## Privacidad
El teléfono, el nombre y el domicilio del hallazgo son públicos en los registros aprobados.
Las fotos quedan accesibles para quien tenga su enlace, incluso antes de aprobar el registro.
Cualquiera puede subir fotos al almacenamiento: revisar periódicamente.

## Mis reportes
Cada reporte tiene una clave privada guardada en el dispositivo (y en el enlace privado). Con ella se puede cambiar el estado sin cuenta.
Además de los avisos al abrir la página, cada reporte recibe notificaciones (sin cuenta ni contraseña).

Cada reporte guarda su historial de estados y un contador aproximado de aperturas. El recordatorio de pendientes es cada 24 h.

## Notificaciones (sin registro)
Al publicar se pide un correo **opcional**. Los avisos (reporte recibido, publicado y cada cambio de estado) van al correo; si no hay correo, al WhatsApp del celular del reporte. Cada aviso incluye el enlace privado para ver o actualizar el reporte desde cualquier dispositivo. El correo nunca es público.

Para activarlo (una sola vez):
1. Ejecutá en SQL Editor el último bloque de `supabase.sql` ("Avisos sin cuenta"). Hasta entonces la página funciona igual, pero sin guardar el correo.
2. Creá una cuenta gratis en [Resend](https://resend.com), verificá un dominio y copiá la API key.
3. Publicá la función: `supabase functions deploy avisar --no-verify-jwt` y cargá los secretos `AVISOS_SECRETO`, `RESEND_API_KEY` y `AVISOS_REMITENTE` (detalle en `supabase/functions/avisar/index.ts`).
4. Database > Webhooks > nuevo: tabla `notificaciones`, evento INSERT, tipo Supabase Edge Function `avisar`, con el encabezado `x-secreto` = tu `AVISOS_SECRETO`.
5. WhatsApp es opcional: necesita WhatsApp Cloud API de Meta con una plantilla aprobada (`WHATSAPP_TOKEN`, `WHATSAPP_PHONE_ID`, `WHATSAPP_PLANTILLA`). Sin eso, los avisos por WhatsApp quedan en la tabla `notificaciones` con el error, para mandarlos a mano.

## Mapa
Mapas vectoriales de [OpenFreeMap](https://openfreemap.org/) (Bright en modo claro, Dark en modo oscuro) con MapLibre GL JS y datos de OpenStreetMap; gratis, sin clave ni límites. El cursor del mapa usa una manito blanca con contorno negro visible en ambos modos.

## Íconos y actualizaciones
- Los 24 íconos minimalistas están en `iconos/*.svg` (incluye `huella.svg`, `huella-aviso.svg`, `logo.svg` como favicon adaptativo y `mensaje.svg` para sugerencias).
- Cuando se publica una versión nueva en GitHub Pages, la página detecta el cambio comparando el HTML y muestra un aviso con el botón **Recargar ahora**.

## Feedback y sugerencias
El botón de mensaje en la barra de búsqueda (y en *Mis reportes*) permite enviar sugerencias, errores o consultas sin iniciar sesión. Los mensajes son privados (el público solo puede insertar, nunca leer) y se revisan en Supabase > Table Editor > `feedback`.
Para activarlo (una sola vez), ejecutá el último bloque de `supabase.sql` ("Feedback / sugerencias") en SQL Editor.

## Diseño, semántica de colores y UX
- **Identidad:** **KiMa** (en honor a Kira y Mamo) usa una paleta verde naturaleza (`#223125` y `#729969`) con tipografía **Roboto** e íconos SVG minimalistas de 4 dedos en `iconos/*.svg`.
- **Código de colores de estados:**
  - **Rojo (`#d92d20`, texto blanco)** — *Pendiente de rescate*: alerta máxima para rescatar lo antes posible.
  - **Naranja suave (`#fdba74`)** — *En tránsito*: alerta media (hogar temporal por poco tiempo).
  - **Amarillo suave (`#f7dc94`)** — *Encontrado: busca dueño*: advertencia de animal encontrado buscando a su familia.
  - **Morado suave (`#d8b4fe`)** — *Perdido: lo buscan*: diferenciado visualmente del caso inverso.
  - **Celeste suave (`#93c5fd`)** — *En refugio*: animales resguardados en refugios.
  - **Verde suave (`#74c69d`)** — *Reencontrado con su dueño*: cierre positivo al volver con su familia.
- **Leyes de UX aplicadas:** **Fitts** (botones clave abajo al alcance del pulgar), **Hick** (sin registro ni cuentas; 2 opciones simples al publicar), **Jakob** (patrones familiares de Google Maps y WhatsApp) y **accesibilidad visual** (color + ícono + texto en cada estado).

## Documentación completa
Ver `DOCUMENTACION.docx` (y los diagramas en `docs/diagramas/`): incluye requisitos funcionales y no funcionales, flujo principal, tabla de decisión, DC, DFD, diccionario de datos, tabla de eventos, DER, tabla de atributos, casos de uso, diagrama de clases (UML), historial de commits, límites de GitHub Pages vs. Supabase y decisiones de diseño/UX.
