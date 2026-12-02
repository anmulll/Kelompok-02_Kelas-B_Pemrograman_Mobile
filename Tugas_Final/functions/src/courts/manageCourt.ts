import * as admin from "firebase-admin";
import { Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { CourtValidationError, validateCourtPayload } from "./court-validation";

export const manageCourt = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Pengguna wajib login.");
  }

  const uid = request.auth.uid;
  const db = admin.firestore();
  const userSnap = await db.collection("users").doc(uid).get();

  if (!userSnap.exists || userSnap.data()?.isActive !== true) {
    throw new HttpsError("permission-denied", "Akun tidak aktif atau tidak terdaftar.");
  }

  const isAdmin =
    request.auth.token.role === "admin" || userSnap.data()?.role === "admin";
  if (!isAdmin) {
    throw new HttpsError("permission-denied", "Hanya Admin yang diizinkan.");
  }

  const action = String(request.data?.action ?? "");
  if (action !== "upsertCourt") {
    throw new HttpsError("invalid-argument", `Action '${action}' belum didukung.`);
  }

  const courtId = request.data?.courtId;
  if (courtId !== undefined && (typeof courtId !== "string" || !courtId.trim())) {
    throw new HttpsError("invalid-argument", "courtId tidak valid.");
  }

  const courtRef = courtId
    ? db.collection("courts").doc(courtId)
    : db.collection("courts").doc();

  const existingSnap = courtId ? await courtRef.get() : null;
  if (courtId && !existingSnap?.exists) {
    throw new HttpsError("not-found", "Lapangan tidak ditemukan.");
  }

  let courtData: Record<string, unknown>;
  try {
    courtData = validateCourtPayload(
      request.data,
      existingSnap?.data() ?? {},
      uid,
    );
  } catch (error) {
    if (error instanceof CourtValidationError) {
      throw new HttpsError("invalid-argument", error.message);
    }
    throw error;
  }

  const nowTs = Timestamp.now();
  await courtRef.set(
    {
      ...courtData,
      updatedAt: nowTs,
      ...(existingSnap?.exists ? {} : { createdAt: nowTs }),
    },
    { merge: true },
  );

  return { courtId: courtRef.id };
});
