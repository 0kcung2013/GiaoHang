const encoder = new TextEncoder();
export const firstWalletOrderCode = 1700000000;

function canonical(data) {
  return Object.keys(data).sort().map((key) => {
    let value = data[key];
    if (value == null || value === "null" || value === "undefined") value = "";
    if (Array.isArray(value)) {
      value = JSON.stringify(value.map((entry) =>
        entry && typeof entry === "object" && !Array.isArray(entry)
          ? Object.fromEntries(Object.keys(entry).sort().map((key) => [key, entry[key]]))
          : entry
      ));
    }
    return key + "=" + value;
  }).join("&");
}

async function hmacKey(secret, usage) {
  return await crypto.subtle.importKey(
    "raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, [usage],
  );
}

export async function signPayos(data, secret) {
  const signature = await crypto.subtle.sign(
    "HMAC", await hmacKey(secret, "sign"), encoder.encode(canonical(data)),
  );
  return Array.from(new Uint8Array(signature), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

export async function verifyPayos(data, signature, secret) {
  if (!data || typeof data !== "object" || Array.isArray(data) ||
      typeof signature !== "string" || !/^[0-9a-f]{64}$/i.test(signature)) return false;
  const bytes = Uint8Array.from(signature.match(/../g), (part) => parseInt(part, 16));
  return await crypto.subtle.verify(
    "HMAC", await hmacKey(secret, "verify"), bytes, encoder.encode(canonical(data)),
  );
}

export function verifiedPaymentAmount(payment, orderCode, linkId, amount) {
  if (payment.id !== linkId || payment.orderCode !== orderCode || payment.amount !== amount) {
    return null;
  }
  if (payment.status !== "PAID" || payment.amountPaid !== amount || payment.amountRemaining !== 0) {
    return null;
  }
  return amount;
}
