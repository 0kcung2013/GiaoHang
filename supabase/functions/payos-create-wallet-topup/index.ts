import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { signPayos } from "../_shared/payos_wallet.mjs";
import { json, payosRequest, requiredEnv, walletAdmin } from "../_shared/payos_wallet_api.ts";

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return json(null, 204, true);
  if (request.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405, true);
  const authorization = request.headers.get("Authorization");
  if (!authorization) return json({ error: "AUTH_REQUIRED" }, 401, true);
  let orderCode: number | undefined;
  try {
    const baseUrl = requiredEnv("SUPABASE_URL");
    const client = createClient(baseUrl, requiredEnv("SUPABASE_ANON_KEY"), {
      global: { headers: { Authorization: authorization } },
    });
    const { data: { user }, error: authError } = await client.auth.getUser();
    if (authError || !user) return json({ error: "AUTH_REQUIRED" }, 401, true);
    const body = await request.json().catch(() => null);
    const amount = body?.amount;
    const wallet = body?.wallet === undefined ? "driver" : body.wallet;
    if (wallet !== "driver" && wallet !== "business") {
      return json({ error: "TOPUP_WALLET_INVALID" }, 400, true);
    }
    if (typeof amount !== "number" || !Number.isSafeInteger(amount) || amount < 1) {
      return json({ error: "TOPUP_AMOUNT_INVALID" }, 400, true);
    }
    const secret = requiredEnv("PAYOS_CHECKSUM_KEY");
    requiredEnv("PAYOS_CLIENT_ID");
    requiredEnv("PAYOS_API_KEY");
    const admin = walletAdmin();
    const business = wallet === "business";
    const { data, error } = business
      ? await admin.rpc("create_payos_business_wallet_topup", {
          p_owner_id: user.id, p_amount: amount,
        })
      : await admin.rpc("create_payos_driver_wallet_topup", {
          p_driver_id: user.id, p_amount: amount,
        });
    if (error?.code === "42501") {
      return json({ error: business ? "BUSINESS_OWNER_REQUIRED" : "APPROVED_DRIVER_REQUIRED" }, 403, true);
    }
    if (error?.code === "22023") return json({ error: "TOPUP_AMOUNT_INVALID" }, 400, true);
    if (error || typeof data !== "number" || !Number.isSafeInteger(data)) {
      throw new Error("TOPUP_RESERVATION_FAILED");
    }
    orderCode = data;
    const appReturn = Deno.env.get(business ? "PAYOS_BUSINESS_WALLET_RETURN_URL" : "PAYOS_WALLET_RETURN_URL") ??
      baseUrl.replace(/\/$/, "") + "/functions/v1/payos-wallet-webhook";
    const signed = {
      amount,
      cancelUrl: appReturn,
      description: business ? "NAP VI DN" : "NAP VI",
      orderCode,
      returnUrl: appReturn,
    };
    const expiredAt = Math.floor(Date.now() / 1000) + 15 * 60;
    const payment = await payosRequest("/v2/payment-requests", {
      ...signed,
      expiredAt,
      signature: await signPayos(signed, secret),
    });
    const url = new URL(payment.checkoutUrl);
    if (url.origin !== "https://pay.payos.vn" || url.username || url.password ||
        payment.orderCode !== orderCode || payment.amount !== amount ||
        typeof payment.paymentLinkId !== "string" || !payment.paymentLinkId || payment.paymentLinkId.length > 128) {
      throw new Error("TOPUP_LINK_MISMATCH");
    }
    const linkMetadata = { payos_payment_link_id: payment.paymentLinkId, payos_expires_at: expiredAt };
    const update = business
      ? admin.from("customer_wallet_transactions")
        .update({ metadata: { ...linkMetadata, provider: "payos", provider_txn_ref: String(orderCode) } })
        .eq("customer_id", user.id).eq("transaction_type", "payos_topup")
        .eq("idempotency_key", "payos-business-topup:" + orderCode)
      : admin.from("driver_wallet_transactions")
        .update({ metadata: linkMetadata })
        .eq("provider", "payos").eq("provider_txn_ref", String(orderCode));
    const { data: updated, error: updateError } = await update
      .eq("status", "pending").select("id").single();
    if (updateError || !updated) throw new Error("TOPUP_LINK_BIND_FAILED");
    return json({
      payment_url: url.href, txn_ref: String(orderCode),
      expires_at: new Date(expiredAt * 1000).toISOString(),
    }, 200, true);
  } catch (error) {
    console.error("PAYOS_TOPUP_CREATE_FAILED", orderCode, error instanceof Error ? error.name : "Unknown");
    return json({ error: "TOPUP_CREATE_FAILED" }, 502, true);
  }
});
