// Envía los avisos de la tabla "notificaciones" (por correo o WhatsApp).
// Se dispara con un Database Webhook (INSERT en public.notificaciones) que manda
// el encabezado "x-secreto" igual al secreto AVISOS_SECRETO. Ver README.
//
// Secretos (Edge Functions > Secrets):
//   AVISOS_SECRETO       texto largo cualquiera, el mismo que en el webhook
//   RESEND_API_KEY       para correos (resend.com, plan gratis)
//   AVISOS_REMITENTE     p. ej. "Rescate Animal Formosa <avisos@tudominio.com>"
//   WHATSAPP_TOKEN       opcional, WhatsApp Cloud API (Meta)
//   WHATSAPP_PHONE_ID    opcional, id del número que envía
//   WHATSAPP_PLANTILLA   opcional, plantilla aprobada con un parámetro {{1}}
// SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY ya vienen cargados por Supabase.

const env = (k: string) => Deno.env.get(k) ?? "";

async function enviarCorreo(destino: string, asunto: string, mensaje: string) {
  if (!env("RESEND_API_KEY")) throw new Error("Falta RESEND_API_KEY");
  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${env("RESEND_API_KEY")}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from: env("AVISOS_REMITENTE"), to: [destino], subject: asunto, text: mensaje }),
  });
  if (!r.ok) throw new Error(`Resend ${r.status}: ${await r.text()}`);
}

async function enviarWhatsapp(destino: string, mensaje: string) {
  if (!env("WHATSAPP_TOKEN") || !env("WHATSAPP_PHONE_ID")) throw new Error("WhatsApp no configurado");
  // Meta solo permite iniciar conversaciones con plantillas aprobadas.
  const r = await fetch(`https://graph.facebook.com/v21.0/${env("WHATSAPP_PHONE_ID")}/messages`, {
    method: "POST",
    headers: { Authorization: `Bearer ${env("WHATSAPP_TOKEN")}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      to: destino,
      type: "template",
      template: {
        name: env("WHATSAPP_PLANTILLA"),
        language: { code: "es_AR" },
        components: [{ type: "body", parameters: [{ type: "text", text: mensaje.replace(/\s+/g, " ") }] }],
      },
    }),
  });
  if (!r.ok) throw new Error(`WhatsApp ${r.status}: ${await r.text()}`);
}

Deno.serve(async (req) => {
  if (!env("AVISOS_SECRETO") || req.headers.get("x-secreto") !== env("AVISOS_SECRETO")) {
    return new Response("no autorizado", { status: 401 });
  }
  const { record: n } = await req.json();
  let error: string | null = null;
  try {
    if (n.canal === "email") await enviarCorreo(n.destino, n.asunto, n.mensaje);
    else await enviarWhatsapp(n.destino, n.mensaje);
  } catch (e) {
    error = String(e instanceof Error ? e.message : e).slice(0, 500);
  }
  // Marca la notificación como enviada o guarda el error.
  await fetch(`${env("SUPABASE_URL")}/rest/v1/notificaciones?id=eq.${Number(n.id)}`, {
    method: "PATCH",
    headers: {
      apikey: env("SUPABASE_SERVICE_ROLE_KEY"),
      Authorization: `Bearer ${env("SUPABASE_SERVICE_ROLE_KEY")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(error ? { error } : { enviado: new Date().toISOString() }),
  });
  return new Response(error ?? "ok", { status: error ? 500 : 200 });
});
