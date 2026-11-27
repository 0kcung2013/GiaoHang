import assert from "node:assert/strict";
import test from "node:test";
import { createHmac } from "node:crypto";
import { signPayos, verifiedPaymentAmount, verifyPayos } from "../_shared/payos_wallet.mjs";

test("signs creation fields in payOS order and verifies webhook signatures", async () => {
  const secret = "fixture-key";
  const data = { orderCode: 1700000000, amount: 5000, description: "NAP VI", reference: null };
  const expected = createHmac("sha256", secret)
    .update("amount=5000&description=NAP VI&orderCode=1700000000&reference=").digest("hex");
  assert.equal(await signPayos(data, secret), expected);
  assert.equal(await verifyPayos(data, expected, secret), true);
  assert.equal(await verifyPayos({ ...data, amount: 6000 }, expected, secret), false);
  assert.equal(await verifyPayos(data, "invalid", secret), false);
});

test("credits only the matching link with a fully paid amount", () => {
  const payment = { id: "link", orderCode: 1700000000, amount: 5000, status: "PAID",
    amountPaid: 5000, amountRemaining: 0 };
  const verified = (changes) => verifiedPaymentAmount({ ...payment, ...changes }, 1700000000, "link", 5000);
  assert.equal(verified({}), 5000);
  for (const changes of [
    { id: "other" }, { orderCode: 42 }, { amount: 6000 }, { status: "PROCESSING" },
    { amountPaid: 1000 }, { amountPaid: 6000 }, { amountRemaining: 4000 },
  ]) assert.equal(verified(changes), null);
});
