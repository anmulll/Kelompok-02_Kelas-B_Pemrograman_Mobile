import assert from "node:assert/strict";
import * as fs from "node:fs";
import * as path from "node:path";
import { describe, it } from "node:test";
import { executeCancelBooking } from "../src/booking/cancel-booking";
import { executeCreateBooking } from "../src/booking/create-booking";
import { DokuCheckoutGateway, executeCreateDokuPayment } from "../src/doku/create-payment";
import { DokuStatusGateway, executeReconcilePayment } from "../src/doku/reconcile-payment";
import { generateDokuGetSignature, generateDokuSignature } from "../src/doku/signature";
import { executeDokuWebhook } from "../src/doku/webhook";
import { executeCleanupExpiredHolds } from "../src/scheduler/cleanup-expired-holds";
import { InMemoryBackendStore } from "./in-memory-store";

const NOW_MS = Date.parse("2026-11-25T12:00:00Z");
const TEST_CLIENT_ID = "BRN-0001-SANDBOX";
const TEST_SECRET_KEY = "test-only-ephemeral-hmac-key";

function seedStore(): InMemoryBackendStore {
  const store = new InMemoryBackendStore();
  store.users.set("mhs_1", { uid: "mhs_1", role: "student", isActive: true });
  store.users.set("mhs_2", { uid: "mhs_2", role: "student", isActive: true });
  store.courts.set("court_1", {
    id: "court_1",
    name: "GOR Kampus Arena",
    isActive: true,
    verificationStatus: "verified",
    ownerId: "admin_1",
  });
  store.slots.set("slot_1", {
    id: "slot_1",
    courtId: "court_1",
    startAtMs: NOW_MS + 2 * 60 * 60 * 1000,
    endAtMs: NOW_MS + 3 * 60 * 60 * 1000,
    price: 150_000,
    currency: "IDR",
    status: "available",
    bookingId: null,
    holdExpiresAtMs: null,
    updatedAtMs: NOW_MS,
  });
  return store;
}

const mockDokuGateway: DokuCheckoutGateway = {
  async createCheckoutSession(payload) {
    return {
      paymentUrl: `https://sandbox.doku.com/checkout-link/${payload.providerOrderId}`,
    };
  },
};

function makeSignedWebhookRequest(params: {
  invoiceNumber: string;
  amount: number;
  currency?: string;
  status: string;
  requestId?: string;
  overrideSignature?: string;
}) {
  const requestId = params.requestId ?? "req-webhook-001";
  const requestTimestamp = "2026-11-25T12:02:00Z";
  const requestTarget = "/dokuWebhook";
  const bodyObj = {
    order: {
      invoice_number: params.invoiceNumber,
      amount: params.amount,
      currency: params.currency ?? "IDR",
    },
    transaction: {
      status: params.status,
      original_request_id: requestId,
    },
  };
  const rawBody = JSON.stringify(bodyObj);
  const signature =
    params.overrideSignature ??
    generateDokuSignature({
      clientId: TEST_CLIENT_ID,
      requestId,
      requestTimestamp,
      requestTarget,
      rawBody,
      secretKey: TEST_SECRET_KEY,
    });

  return {
    method: "POST",
    requestTarget,
    headers: {
      clientId: TEST_CLIENT_ID,
      requestId,
      requestTimestamp,
      signature,
    },
    rawBody,
    body: bodyObj,
  };
}

describe("Modul Anmul — Booking, DOKU Checkout & Backend (AT-01 s.d. AT-12)", () => {
  it("AT-01 & AT-04: Slot available dipesan -> pending_payment, slot held, dan manipulasi harga klien diabaikan", async () => {
    const store = seedStore();
    const payloadFromClient = {
      uid: "mhs_1",
      courtId: "court_1",
      slotId: "slot_1",
      idempotencyKey: "idem-001",
      amount: 1_000, // Manipulasi nominal dari klien
      price: 1_000,
    };

    const res = await executeCreateBooking(store, payloadFromClient, NOW_MS);
    assert.equal(res.bookingStatus, "pending_payment");
    assert.equal(res.amount, 150_000); // Tetap memakai harga server!
    assert.equal(res.currency, "IDR");
    assert.ok(res.holdExpiresAt);

    const slot = store.slots.get("slot_1")!;
    assert.equal(slot.status, "held");
    assert.equal(slot.bookingId, res.bookingId);
  });

  it("AT-02: Slot yang sedang held atau booked menolak pemesanan kedua", async () => {
    const store = seedStore();
    await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-a" },
      NOW_MS
    );

    await assert.rejects(
      () =>
        executeCreateBooking(
          store,
          { uid: "mhs_2", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-b" },
          NOW_MS + 30_000
        ),
      (err: { code?: string }) => err.code === "already-exists"
    );
  });

  it("AT-03: Dua request simultan pada slot yang sama hanya menghasilkan satu hold berhasil", async () => {
    const store = seedStore();

    const results = await Promise.allSettled([
      executeCreateBooking(
        store,
        { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "race-1" },
        NOW_MS
      ),
      executeCreateBooking(
        store,
        { uid: "mhs_2", courtId: "court_1", slotId: "slot_1", idempotencyKey: "race-2" },
        NOW_MS
      ),
    ]);

    const fulfilled = results.filter((r) => r.status === "fulfilled");
    const rejected = results.filter((r) => r.status === "rejected");

    assert.equal(fulfilled.length, 1);
    assert.equal(rejected.length, 1);
    assert.equal(store.bookings.size, 1);
  });

  it("PAY-01: Dua request create payment simultan hanya membuat satu payment", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay-race",
      },
      NOW_MS
    );

    let gatewayCalls = 0;

    const raceGateway: DokuCheckoutGateway = {
      async createCheckoutSession(payload) {
        gatewayCalls += 1;

        await new Promise<void>((resolve) => setImmediate(resolve));

        return {
          paymentUrl: `https://sandbox.doku.com/checkout-link/${payload.providerOrderId}`,
        };
      },
    };

    const results = await Promise.allSettled([
      executeCreateDokuPayment(
        store,
        raceGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 5_000
      ),
      executeCreateDokuPayment(
        store,
        raceGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 5_000
      ),
    ]);

    assert.equal(
      results.filter((result) => result.status === "fulfilled").length,
      1
    );
    assert.equal(
      results.filter((result) => result.status === "rejected").length,
      1
    );
    assert.equal(gatewayCalls, 1);
    assert.equal(store.payments.size, 1);

    const savedBooking = store.bookings.get(booking.bookingId)!;
    assert.ok(savedBooking.paymentId);

    const savedPayment = store.payments.get(savedBooking.paymentId)!;
    assert.equal(savedPayment.paymentStatus, "pending");
    assert.ok(savedPayment.checkoutUrl);

    const successfulResult = results.find(
      (result) => result.status === "fulfilled"
    );

    assert.ok(successfulResult);
    if (successfulResult.status === "fulfilled") {
      assert.equal(successfulResult.value.paymentId, savedPayment.id);
      assert.equal(
        successfulResult.value.providerOrderId,
        savedPayment.providerOrderId
      );
    }
  });

    it("PAY-02: Pembayaran tidak aktif jika hold kedaluwarsa saat DOKU memproses checkout", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay-expired-during-checkout",
      },
      NOW_MS
    );

    let currentTime = NOW_MS + 5_000;

    const delayedGateway: DokuCheckoutGateway = {
      async createCheckoutSession(payload) {
        const slot = store.slots.get("slot_1")!;
        currentTime = slot.holdExpiresAtMs! + 1;

        return {
          paymentUrl: `https://sandbox.doku.com/checkout-link/${payload.providerOrderId}`,
        };
      },
    };

    await assert.rejects(
      executeCreateDokuPayment(
        store,
        delayedGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 5_000,
        () => currentTime
      ),
      { code: "failed-precondition" }
    );

    const savedBooking = store.bookings.get(booking.bookingId)!;
    const savedPayment = store.payments.get(savedBooking.paymentId!)!;
    const savedSlot = store.slots.get("slot_1")!;

    assert.equal(savedBooking.bookingStatus, "expired");
    assert.equal(savedPayment.paymentStatus, "expired");
    assert.ok(savedPayment.checkoutUrl);
    assert.equal(savedSlot.status, "available");
    assert.equal(savedSlot.bookingId, null);
    assert.equal(savedSlot.holdExpiresAtMs, null);
  });

    it("PAY-03: Finalisasi pembayaran tidak menimpa slot yang statusnya berubah", async () => {
    for (const changedStatus of ["booked", "unavailable"] as const) {
      const store = seedStore();

      const booking = await executeCreateBooking(
        store,
        {
          uid: "mhs_1",
          courtId: "court_1",
          slotId: "slot_1",
          idempotencyKey: `pay-slot-changed-${changedStatus}`,
        },
        NOW_MS
      );

      const changedBookingId =
        changedStatus === "booked" ? "other_booking" : null;

      const changedGateway: DokuCheckoutGateway = {
        async createCheckoutSession(payload) {
          const slot = store.slots.get("slot_1")!;

          store.slots.set("slot_1", {
            ...slot,
            status: changedStatus,
            bookingId: changedBookingId,
            holdExpiresAtMs: null,
            updatedAtMs: NOW_MS + 10_000,
          });

          return {
            paymentUrl: `https://sandbox.doku.com/checkout-link/${payload.providerOrderId}`,
          };
        },
      };

      await assert.rejects(
        executeCreateDokuPayment(
          store,
          changedGateway,
          { uid: "mhs_1", bookingId: booking.bookingId },
          NOW_MS + 5_000
        ),
        { code: "failed-precondition" }
      );

      const savedBooking = store.bookings.get(booking.bookingId)!;
      const savedPayment = store.payments.get(savedBooking.paymentId!)!;
      const savedSlot = store.slots.get("slot_1")!;

      assert.equal(savedBooking.bookingStatus, "pending_payment");
      assert.equal(savedSlot.status, changedStatus);
      assert.equal(savedSlot.bookingId, changedBookingId);
      assert.equal(savedSlot.holdExpiresAtMs, null);
      assert.equal(savedPayment.paymentStatus, "created");
    }
  });

    it("PAY-04: Network error saat checkout dapat dipulihkan melalui rekonsiliasi DOKU", async () => {
    const store = seedStore();

    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay-network-error-recovery",
      },
      NOW_MS
    );

    const failedGateway: DokuCheckoutGateway = {
      async createCheckoutSession() {
        throw new Error("Simulated network failure");
      },
    };

    await assert.rejects(
      executeCreateDokuPayment(
        store,
        failedGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 5_000
      ),
      /Simulated network failure/
    );

    const bookingAfterFailure = store.bookings.get(booking.bookingId)!;
    const paymentAfterFailure = store.payments.get(
      bookingAfterFailure.paymentId!
    )!;
    const slotAfterFailure = store.slots.get("slot_1")!;

    assert.equal(bookingAfterFailure.bookingStatus, "pending_payment");
    assert.equal(paymentAfterFailure.paymentStatus, "created");
    assert.equal(paymentAfterFailure.checkoutUrl, "");
    assert.equal(slotAfterFailure.status, "held");
    assert.equal(slotAfterFailure.bookingId, booking.bookingId);

    const successStatusGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        return {
          invoiceNumber,
          amount: paymentAfterFailure.amount,
          orderStatus: "SUCCESS",
          transactionStatus: "SUCCESS",
          providerTransactionId: "doku-tx-pay04",
        };
      },
    };

    const result = await executeReconcilePayment(
      store,
      successStatusGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 20_000
    );

    assert.equal(result.outcome, "confirmed");
    assert.equal(result.bookingStatus, "confirmed");
    assert.equal(
      store.bookings.get(booking.bookingId)!.bookingStatus,
      "confirmed"
    );
    assert.equal(
      store.payments.get(paymentAfterFailure.id)!.paymentStatus,
      "paid"
    );
    assert.equal(store.slots.get("slot_1")!.status, "booked");
  });

    it("PAY-05: Finalisasi checkout tidak mengaktifkan kembali booking yang dibatalkan", async () => {
    const store = seedStore();

    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay-cancel-during-checkout",
      },
      NOW_MS
    );

    const cancelDuringCheckoutGateway: DokuCheckoutGateway = {
      async createCheckoutSession(payload) {
        await executeCancelBooking(
          store,
          {
            uid: "mhs_1",
            bookingId: booking.bookingId,
            reason: "Dibatalkan saat checkout berlangsung",
          },
          NOW_MS + 10_000
        );

        return {
          paymentUrl: `https://sandbox.doku.com/checkout-link/${payload.providerOrderId}`,
        };
      },
    };

    await assert.rejects(
      executeCreateDokuPayment(
        store,
        cancelDuringCheckoutGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 5_000
      ),
      { code: "failed-precondition" }
    );

    const savedBooking = store.bookings.get(booking.bookingId)!;
    const savedPayment = store.payments.get(savedBooking.paymentId!)!;
    const savedSlot = store.slots.get("slot_1")!;

    assert.equal(savedBooking.bookingStatus, "cancelled");
    assert.equal(savedPayment.paymentStatus, "cancelled");
    assert.ok(savedPayment.checkoutUrl);
    assert.equal(savedSlot.status, "available");
    assert.equal(savedSlot.bookingId, null);
    assert.equal(savedSlot.holdExpiresAtMs, null);
  });

  it("AT-05 & AT-06: Create DOKU payment Sandbox & Webhook valid mengonfirmasi booking menjadi confirmed", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-pay" },
      NOW_MS
    );

    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 10_000
    );

    assert.ok(payment.paymentUrl.startsWith("https://sandbox.doku.com/"));

    // AT-11: Sebelum webhook masuk, status tetap pending_payment meskipun paymentUrl sudah dibuat
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "pending_payment");

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
      }),
      NOW_MS + 60_000
    );

    assert.equal(webhookRes.httpStatus, 200);
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "confirmed");
    assert.equal(store.payments.get(payment.paymentId)!.paymentStatus, "paid");
    assert.equal(store.slots.get("slot_1")!.status, "booked");
    assert.equal(store.notifications.length, 1);
  });

  it("AT-07: Signature tidak valid ditolak (401) dan tidak mengubah status booking", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-sig" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        overrideSignature: "HMACSHA256=invalid_forged_signature",
      }),
      NOW_MS + 20_000
    );

    assert.equal(webhookRes.httpStatus, 401);
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "pending_payment");
    assert.equal(store.slots.get("slot_1")!.status, "held");
  });

  it("AT-08: Amount mismatch ditolak (400) dan dicatat pada payment_events tanpa konfirmasi", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-mismatch" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 50_000, // Mismatch dari 150_000!
        status: "SUCCESS",
      }),
      NOW_MS + 20_000
    );

    assert.equal(webhookRes.httpStatus, 400);
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "pending_payment");
    assert.equal(store.paymentEvents.size, 1);
  });

  it("AT-09: Webhook duplikat bersifat idempoten dan hanya diproses satu kali", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-dup" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const req = makeSignedWebhookRequest({
      invoiceNumber: payment.providerOrderId,
      amount: 150_000,
      status: "SUCCESS",
      requestId: "dup-event-99",
    });

    const first = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      req,
      NOW_MS + 30_000
    );
    const second = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      req,
      NOW_MS + 45_000
    );

    assert.equal(first.httpStatus, 200);
    assert.equal(second.httpStatus, 200);
    assert.equal(second.body.duplicate, true);
    assert.equal(store.notifications.length, 1); // Tidak membuat notifikasi ganda
  });



  it("PAY-11: SUCCESS webhook dengan Request-Id berbeda tidak membuat notifikasi konfirmasi ganda", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "pay11-different-request-id" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const first = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        requestId: "pay11-success-001",
      }),
      NOW_MS + 30_000
    );

    const second = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        requestId: "pay11-success-002",
      }),
      NOW_MS + 45_000
    );

    assert.equal(first.httpStatus, 200);
    assert.equal(second.httpStatus, 200);
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "confirmed");
    assert.equal(store.notifications.length, 1);
  });
  it("PAY-08: Webhook PENDING setelah booking confirmed tidak mengubah status pembayaran", async () => {
  const store = seedStore();

  const booking = await executeCreateBooking(
    store,
    {
      uid: "mhs_1",
      courtId: "court_1",
      slotId: "slot_1",
      idempotencyKey: "pay08-pending-after-confirmed",
    },
    NOW_MS
  );

  const payment = await executeCreateDokuPayment(
    store,
    mockDokuGateway,
    { uid: "mhs_1", bookingId: booking.bookingId },
    NOW_MS + 5_000
  );

  // Webhook SUCCESS mengonfirmasi booking terlebih dahulu
  await executeDokuWebhook(
    store,
    { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
    makeSignedWebhookRequest({
      invoiceNumber: payment.providerOrderId,
      amount: 150_000,
      status: "SUCCESS",
      requestId: "pay08-success-first",
    }),
    NOW_MS + 10_000
  );

  // Webhook PENDING terlambat masuk
  const pendingWebhookRes = await executeDokuWebhook(
    store,
    { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
    makeSignedWebhookRequest({
      invoiceNumber: payment.providerOrderId,
      amount: 150_000,
      status: "PENDING",
      requestId: "pay08-pending-late",
    }),
    NOW_MS + 20_000
  );

  const updatedBooking = store.bookings.get(booking.bookingId)!;
  const updatedPayment = store.payments.get(payment.paymentId)!;
  const updatedSlot = store.slots.get("slot_1")!;

  assert.equal(pendingWebhookRes.httpStatus, 200);
  assert.equal(pendingWebhookRes.body.outcome, "ignored");
  assert.equal(updatedBooking.bookingStatus, "confirmed");
  assert.equal(updatedPayment.paymentStatus, "paid");
  assert.equal(updatedSlot.status, "booked");
  assert.equal(updatedSlot.bookingId, booking.bookingId);
});

    it("PAY-07: Webhook FAILED setelah booking cancelled tidak menimpa status pembatalan", async () => {
    const store = seedStore();

    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay07-failed-after-cancel",
      },
      NOW_MS
    );

    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    await executeCancelBooking(
      store,
      {
        uid: "mhs_1",
        bookingId: booking.bookingId,
        reason: "Pembatalan sebelum webhook",
      },
      NOW_MS + 10_000
    );

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "FAILED",
        requestId: "pay07-failed-after-cancel",
      }),
      NOW_MS + 60_000
    );

    const updatedBooking = store.bookings.get(booking.bookingId)!;
    const updatedPayment = store.payments.get(payment.paymentId)!;
    const updatedSlot = store.slots.get("slot_1")!;

    assert.equal(webhookRes.httpStatus, 200);
    assert.equal(updatedBooking.bookingStatus, "cancelled");
    assert.equal(updatedPayment.paymentStatus, "cancelled");
    assert.equal(updatedSlot.status, "available");
    assert.equal(updatedSlot.bookingId, null);
  });

    it("PAY-06: Webhook SUCCESS setelah booking expired memerlukan rekonsiliasi", async () => {
    const store = seedStore();

    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay06-expired-booking",
      },
      NOW_MS
    );

    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const afterExpiryMs = NOW_MS + 11 * 60 * 1000;
    await executeCleanupExpiredHolds(store, afterExpiryMs);

    assert.equal(
      store.bookings.get(booking.bookingId)!.bookingStatus,
      "expired"
    );
    assert.equal(
      store.payments.get(payment.paymentId)!.paymentStatus,
      "expired"
    );
    assert.equal(store.slots.get("slot_1")!.status, "available");

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        requestId: "pay06-late-success",
      }),
      afterExpiryMs + 60_000
    );

    const updatedBooking = store.bookings.get(booking.bookingId)!;
    const updatedPayment = store.payments.get(payment.paymentId)!;
    const updatedSlot = store.slots.get("slot_1")!;

    assert.equal(webhookRes.httpStatus, 200);
    assert.equal(webhookRes.body.outcome, "reconciliation_required");
    assert.equal(updatedBooking.bookingStatus, "expired");
    assert.equal(updatedBooking.reconciliationRequired, true);
    assert.equal(
      updatedBooking.reconciliationReason,
      "late_payment_expired_booking"
    );
    assert.equal(updatedBooking.refundStatus, "manual_review_required");
    assert.equal(updatedPayment.paymentStatus, "paid");
    assert.equal(updatedSlot.status, "available");
    assert.equal(updatedSlot.bookingId, null);
  });

  it("AT-10 & A-12: Cleanup hold expired melepaskan slot kembali ke available dan menandai booking expired", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "idem-exp" },
      NOW_MS
    );

    // 11 menit kemudian (lewat dari masa hold 10 menit)
    const afterExpiryMs = NOW_MS + 11 * 60 * 1000;
    const summary = await executeCleanupExpiredHolds(store, afterExpiryMs);

    assert.equal(summary.releasedCount, 1);
    assert.equal(store.slots.get("slot_1")!.status, "available");
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "expired");
  });

    it("PAY-12: Concurrent reconciliation SUCCESS hanya menghasilkan satu notifikasi konfirmasi", async () => {
    const store = seedStore();

    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay12-concurrent-reconcile",
      },
      NOW_MS
    );

    await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    let gatewayCalls = 0;
    let releaseBarrier!: () => void;

    const barrier = new Promise<void>((resolve) => {
      releaseBarrier = resolve;
    });

    const successGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        gatewayCalls++;

        if (gatewayCalls === 2) {
          releaseBarrier();
        }

        await barrier;

        return {
          invoiceNumber,
          amount: 150_000,
          orderStatus: "ORDER_GENERATED",
          transactionStatus: "SUCCESS",
          providerTransactionId: "pay12-concurrent-success",
        };
      },
    };

    const [res1, res2] = await Promise.all([
      executeReconcilePayment(
        store,
        successGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 30_000
      ),
      executeReconcilePayment(
        store,
        successGateway,
        { uid: "mhs_1", bookingId: booking.bookingId },
        NOW_MS + 31_000
      ),
    ]);

    assert.equal(gatewayCalls, 2);

    assert.deepEqual(
      [res1.outcome, res2.outcome].sort(),
      ["already_confirmed", "confirmed"]
    );

    assert.equal(
      store.bookings.get(booking.bookingId)!.bookingStatus,
      "confirmed"
    );

    assert.equal(
      store.payments.values().next().value!.paymentStatus,
      "paid"
    );

    assert.equal(store.slots.get("slot_1")!.status, "booked");
    assert.equal(store.notifications.length, 1);
  });

  it("Bab 10 Rekonsiliasi: Pembayaran sukses terlambat saat slot sudah dipesan user lain tidak menimpa slot", async () => {
    const store = seedStore();
    const firstBooking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "late-1" },
      NOW_MS
    );
    const firstPayment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: firstBooking.bookingId },
      NOW_MS + 5_000
    );

    // Hold mhs_1 habis pada menit ke-11, lalu mhs_2 memesan slot yang sama
    const t11m = NOW_MS + 11 * 60 * 1000;
    await executeCleanupExpiredHolds(store, t11m);
    const secondBooking = await executeCreateBooking(
      store,
      { uid: "mhs_2", courtId: "court_1", slotId: "slot_1", idempotencyKey: "new-holder" },
      t11m + 1_000
    );

    // Tiba-tiba webhook SUCCESS terlambat untuk firstPayment masuk pada menit ke-12
    const lateRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: firstPayment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        requestId: "late-tx-01",
      }),
      t11m + 60_000
    );

    assert.equal(lateRes.httpStatus, 200);
    assert.equal(lateRes.body.outcome, "reconciliation_required");
    // Slot tetap milik mhs_2 (tidak tertimpa!)
    assert.equal(store.slots.get("slot_1")!.bookingId, secondBooking.bookingId);
    // Booking pertama tetap tidak confirmed dan ditandai butuh rekonsiliasi manual
    const updatedFirst = store.bookings.get(firstBooking.bookingId)!;
    assert.notEqual(updatedFirst.bookingStatus, "confirmed");
    assert.equal(updatedFirst.reconciliationRequired, true);
  });

  it("A-10: Pembatalan booking pending_payment melepas slot secara langsung", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "cancel-1" },
      NOW_MS
    );

    const cancelRes = await executeCancelBooking(
      store,
      { uid: "mhs_1", bookingId: booking.bookingId, reason: "Jadwal kuliah bentrok" },
      NOW_MS + 30_000
    );

    assert.equal(cancelRes.bookingStatus, "cancelled");
    assert.equal(store.slots.get("slot_1")!.status, "available");
  });

  it("PAY-09: Webhook SUCCESS setelah booking cancelled tidak mengaktifkan kembali booking", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "pay09-cancel" },
      NOW_MS
    );

    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    await executeCancelBooking(
      store,
      { uid: "mhs_1", bookingId: booking.bookingId, reason: "Jadwal berubah" },
      NOW_MS + 10_000
    );

    const webhookRes = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      makeSignedWebhookRequest({
        invoiceNumber: payment.providerOrderId,
        amount: 150_000,
        status: "SUCCESS",
        requestId: "pay09-late-success",
      }),
      NOW_MS + 60_000
    );

    const updatedBooking = store.bookings.get(booking.bookingId)!;
    const updatedPayment = store.payments.get(payment.paymentId)!;
    const updatedSlot = store.slots.get("slot_1")!;

    assert.equal(webhookRes.httpStatus, 200);
    assert.equal(webhookRes.body.outcome, "reconciliation_required");
    assert.equal(updatedBooking.bookingStatus, "cancelled");
    assert.equal(updatedBooking.reconciliationRequired, true);
    assert.equal(updatedBooking.reconciliationReason, "late_payment_cancelled_booking");
    assert.equal(updatedBooking.refundStatus, "manual_review_required");
    assert.equal(updatedPayment.paymentStatus, "paid");
    assert.equal(updatedSlot.status, "available");
    assert.equal(updatedSlot.bookingId, null);
  });

  it("Cloud Run Request-Target '/': webhook bertanda tangan /dokuWebhook tetap diterima saat diteruskan sebagai '/'", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "cloudrun-1" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const signedForDokuPath = makeSignedWebhookRequest({
      invoiceNumber: payment.providerOrderId,
      amount: 150_000,
      status: "SUCCESS",
      requestId: "cloudrun-req-1",
    });

    const res = await executeDokuWebhook(
      store,
      { expectedClientId: TEST_CLIENT_ID, secretKey: TEST_SECRET_KEY },
      { ...signedForDokuPath, requestTarget: "/?utm_source=cloudrun" },
      NOW_MS + 30_000
    );

    assert.equal(res.httpStatus, 200);
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "confirmed");
  });

  it("reconcilePayment: generateDokuGetSignature deterministik dan status SUCCESS mengonfirmasi booking", async () => {
    const sig1 = generateDokuGetSignature({
      clientId: TEST_CLIENT_ID,
      requestId: "req-get-1",
      requestTimestamp: "2026-11-26T01:00:00Z",
      requestTarget: "/orders/v1/status/CM-ORDER-1",
      secretKey: TEST_SECRET_KEY,
    });
    const sig2 = generateDokuGetSignature({
      clientId: TEST_CLIENT_ID,
      requestId: "req-get-1",
      requestTimestamp: "2026-11-26T01:00:00Z",
      requestTarget: "/orders/v1/status/CM-ORDER-1",
      secretKey: TEST_SECRET_KEY,
    });
    assert.ok(sig1.startsWith("HMACSHA256="));
    assert.equal(sig1, sig2);

    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "rec-ok" },
      NOW_MS
    );
    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const successGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        return {
          invoiceNumber,
          amount: 150_000,
          orderStatus: "ORDER_GENERATED",
          transactionStatus: "SUCCESS",
          providerTransactionId: "doku-tx-rec-1",
        };
      },
    };

    const res = await executeReconcilePayment(
      store,
      successGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 30_000
    );

    assert.equal(res.bookingStatus, "confirmed");
    assert.equal(res.outcome, "confirmed");
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "confirmed");
    assert.equal(store.payments.get(payment.paymentId)!.paymentStatus, "paid");
    assert.equal(store.slots.get("slot_1")!.status, "booked");
    assert.equal(store.notifications.length, 1);
  });

    it("PAY-10: Reconcile SUCCESS setelah booking cancelled tidak mengaktifkan kembali booking", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      {
        uid: "mhs_1",
        courtId: "court_1",
        slotId: "slot_1",
        idempotencyKey: "pay10-reconcile-cancel-race",
      },
      NOW_MS
    );

    const payment = await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const successGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        await executeCancelBooking(
          store,
          {
            uid: "mhs_1",
            bookingId: booking.bookingId,
            reason: "Cancel during reconciliation",
          },
          NOW_MS + 15_000
        );

        return {
          invoiceNumber,
          amount: 150_000,
          orderStatus: "ORDER_GENERATED",
          transactionStatus: "SUCCESS",
          providerTransactionId: "pay10-reconcile-late-success",
        };
      },
    };

    const res = await executeReconcilePayment(
      store,
      successGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 10_000
    );

    const updatedBooking = store.bookings.get(booking.bookingId)!;
    const updatedPayment = store.payments.get(payment.paymentId)!;
    const updatedSlot = store.slots.get("slot_1")!;

    assert.equal(res.outcome, "reconciliation_required");
    assert.equal(updatedBooking.bookingStatus, "cancelled");
    assert.equal(updatedBooking.reconciliationRequired, true);
    assert.equal(
      updatedBooking.reconciliationReason,
      "late_payment_cancelled_booking"
    );
    assert.equal(updatedBooking.refundStatus, "manual_review_required");
    assert.equal(updatedPayment.paymentStatus, "paid");
    assert.equal(updatedSlot.status, "available");
    assert.equal(updatedSlot.bookingId, null);
  });

  it("reconcilePayment: status PENDING dari DOKU tetap menahan pending_payment (AT-11)", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "rec-pend" },
      NOW_MS
    );
    await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const pendingGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        return {
          invoiceNumber,
          orderStatus: "ORDER_GENERATED",
          transactionStatus: "PENDING",
        };
      },
    };

    const res = await executeReconcilePayment(
      store,
      pendingGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 20_000
    );

    assert.equal(res.bookingStatus, "pending_payment");
    assert.equal(res.outcome, "still_pending");
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "pending_payment");
  });

  it("reconcilePayment: nominal mismatch dari DOKU Status API ditolak", async () => {
    const store = seedStore();
    const booking = await executeCreateBooking(
      store,
      { uid: "mhs_1", courtId: "court_1", slotId: "slot_1", idempotencyKey: "rec-mismatch" },
      NOW_MS
    );
    await executeCreateDokuPayment(
      store,
      mockDokuGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 5_000
    );

    const mismatchGateway: DokuStatusGateway = {
      async checkOrderStatus(invoiceNumber) {
        return {
          invoiceNumber,
          amount: 10_000,
          transactionStatus: "SUCCESS",
        };
      },
    };

    const res = await executeReconcilePayment(
      store,
      mismatchGateway,
      { uid: "mhs_1", bookingId: booking.bookingId },
      NOW_MS + 20_000
    );

    assert.equal(res.outcome, "rejected_mismatch");
    assert.equal(store.bookings.get(booking.bookingId)!.bookingStatus, "pending_payment");
  });

  it("AT-12: Secret scan pada kode aplikasi Flutter (lib/) tidak mengandung DOKU_SECRET_KEY", () => {
    const libDir = path.resolve(__dirname, "../../../lib");
    const files: string[] = [];

    function walk(dir: string) {
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full);
        else if (entry.name.endsWith(".dart")) files.push(full);
      }
    }

    walk(libDir);
    assert.ok(files.length > 0);
    for (const file of files) {
      const content = fs.readFileSync(file, "utf8");
      assert.equal(
        content.includes("DOKU_SECRET_KEY"),
        false,
        `File klien ${file} tidak boleh mereferensikan DOKU_SECRET_KEY`
      );
    }
  });
});
