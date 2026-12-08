import { firstWalletOrderCode, verifiedPaymentAmount, verifyPayos } from "../_shared/payos_wallet.mjs";
import { json, payosRequest, requiredEnv, walletAdmin } from "../_shared/payos_wallet_api.ts";

Deno.serve(async (request) => {
  if (request.method === "GET") {
    return new Response(
      "Hãy quay lại Ví tài xế hoặc Phòng tài chính của doanh nghiệp trong GiaoHang. Số dư sẽ cập nhật sau khi hệ thống xác nhận tiền về.",
      { headers: { "content-type": "text/plain; charset=utf-8", "cache-control": "no-store" } },
    );
  }
  if (request.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);
  const payload = await request.json().catch(() => null);
  let orderCode: number | undefined;
  try {
    if (!await verifyPayos(payload?.data, payload?.signature, requiredEnv("PAYOS_CHECKSUM_KEY"))) {
      return json({ error: "PAYOS_SIGNATURE_INVALID" }, 401);
    }
    const event = payload.data;
    orderCode = event.orderCode;
    if (typeof orderCode !== "number" || !Number.isSafeInteger(orderCode) ||
        orderCode < firstWalletOrderCode || event.code !== "00" || event.currency !== "VND") {
      return json({ received: true }); // Includes payOS's signed registration sample.
    }
    const admin = walletAdmin();
    const { data: driverTopup, error: lookupError } = await admin.from("driver_wallet_transactions")
      .select("amount,status,metadata").eq("provider", "payos")
      .eq("provider_txn_ref", String(orderCode)).maybeSingle();
    if (lookupError) throw new Error("TOPUP_LOOKUP_FAILED");
    let topup = driverTopup;
    let complete = "complete_payos_driver_wallet_topup";
    if (!topup) {
      const { data, error } = await admin.from("customer_wallet_transactions")
        .select("amount,status,metadata").eq("transaction_type", "payos_topup")
        .eq("idempotency_key", "payos-business-topup:" + orderCode).maybeSingle();
      if (error) throw new Error("TOPUP_LOOKUP_FAILED");
      topup = data;
      complete = "complete_payos_business_wallet_topup";
    }
    if (!topup || topup.status === "completed") return json({ received: true });
    const linkId = topup.metadata?.payos_payment_link_id;
    if (!linkId) return json({ error: "TOPUP_LINK_NOT_READY" }, 503);
    if (event.paymentLinkId !== linkId) {
      console.warn("PAYOS_WEBHOOK_LINK_MISMATCH", orderCode);
      return json({ received: true });
    }
    const payment = await payosRequest("/v2/payment-requests/" + orderCode);
    const amount = verifiedPaymentAmount(payment, orderCode, linkId, Number(topup.amount));
    if (amount === null) {
      if (payment.status === "PAID") console.warn("PAYOS_TOPUP_RECONCILIATION_REQUIRED", orderCode);
      if (["PENDING", "PROCESSING"].includes(payment.status) &&
          (Number(event.amount) >= Number(topup.amount) || payment.amountRemaining === 0)) {
        return json({ error: "PAYOS_PAYMENT_PROCESSING" }, 503);
      }
      return json({ received: true });
    }
    const { error } = await admin.rpc(complete, {
      p_order_code: orderCode, p_link_id: linkId, p_amount: amount,
    });
    if (error) throw new Error("TOPUP_COMPLETION_FAILED");
    return json({ received: true });
  } catch (error) {
    console.error("PAYOS_WEBHOOK_FAILED", orderCode, error instanceof Error ? error.name : "Unknown");
    return json({ error: "PAYOS_WEBHOOK_RETRY" }, 503);
  }
});
