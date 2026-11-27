import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

export function requiredEnv(name: string) {
  const value = Deno.env.get(name);
  if (!value) throw new Error("MISSING_" + name);
  return value;
}

export function walletAdmin() {
  return createClient(requiredEnv("SUPABASE_URL"), requiredEnv("SUPABASE_SERVICE_ROLE_KEY"));
}

export async function payosRequest(path: string, body?: unknown) {
  const response = await fetch("https://api-merchant.payos.vn" + path, {
    method: body === undefined ? "GET" : "POST",
    headers: {
      "x-client-id": requiredEnv("PAYOS_CLIENT_ID"),
      "x-api-key": requiredEnv("PAYOS_API_KEY"),
      "content-type": "application/json",
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(12000),
  });
  const result = await response.json();
  if (!response.ok || result?.code !== "00" || !result.data || typeof result.data !== "object") {
    throw new Error("PAYOS_API_REJECTED_" + response.status);
  }
  return result.data;
}

export function json(data: unknown, status = 200, cors = false) {
  const headers = new Headers({ "content-type": "application/json", "cache-control": "no-store" });
  if (cors) {
    headers.set("access-control-allow-origin", "*");
    headers.set("access-control-allow-headers", "authorization, apikey, content-type, x-client-info");
    headers.set("access-control-allow-methods", "POST, OPTIONS");
  }
  return new Response(status === 204 ? null : JSON.stringify(data), { status, headers });
}
