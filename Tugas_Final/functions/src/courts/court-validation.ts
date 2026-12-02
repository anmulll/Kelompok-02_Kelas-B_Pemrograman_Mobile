const verificationStatuses = [
  "pending_verification",
  "verified",
  "rejected",
] as const;

export class CourtValidationError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "CourtValidationError";
  }
}

function requiredString(value: unknown, field: string): string {
  if (typeof value !== "string" || !value.trim()) {
    throw new CourtValidationError(`${field} wajib diisi.`);
  }
  return value.trim();
}

function stringArray(value: unknown, field: string): string[] {
  if (!Array.isArray(value) || value.length === 0) {
    throw new CourtValidationError(`${field} wajib berisi minimal satu item.`);
  }
  if (!value.every((item) => typeof item === "string" && item.trim())) {
    throw new CourtValidationError(`${field} harus berupa array string.`);
  }
  return [...new Set(value.map((item: string) => item.trim()))];
}

function numberValue(value: unknown, field: string, min: number, max: number): number {
  if (typeof value !== "number" || !Number.isFinite(value) || value < min || value > max) {
    throw new CourtValidationError(`${field} tidak valid.`);
  }
  return value;
}

function objectValue(value: unknown, field: string): Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) {
    throw new CourtValidationError(`${field} harus berupa object.`);
  }
  return value as Record<string, unknown>;
}

function validateOpeningHours(value: unknown): Record<string, unknown> {
  const hours = objectValue(value, "openingHours");
  const open = requiredString(hours.open, "Jam buka");
  const close = requiredString(hours.close, "Jam tutup");
  const timePattern = /^([01]\d|2[0-3]):([0-5]\d)$/;

  if (!timePattern.test(open) || !timePattern.test(close)) {
    throw new CourtValidationError("Format jam harus HH:mm.");
  }
  if (open >= close) {
    throw new CourtValidationError("Jam tutup harus setelah jam buka.");
  }

  const days = hours.days;
  if (
    !Array.isArray(days) ||
    days.length === 0 ||
    !days.every((day) => typeof day === "string" && day.trim())
  ) {
    throw new CourtValidationError("Hari operasional wajib diisi.");
  }

  return {
    ...hours,
    open,
    close,
    days: days.map((day: string) => day.trim()),
    display: `${open} - ${close}`,
  };
}

export function validateCourtPayload(
  payload: Record<string, unknown>,
  existingData: Record<string, unknown>,
  uid: string,
): Record<string, unknown> {
  const name = requiredString(payload.name, "Nama lapangan");
  const addressDisplay = requiredString(payload.addressDisplay, "Alamat");
  const sportTypes = stringArray(payload.sportTypes, "Jenis olahraga");

  const rawFacilities = payload.facilities;
  let facilities: string[];

  if (rawFacilities === undefined || rawFacilities === null) {
    facilities = [];
  } else if (!Array.isArray(rawFacilities)) {
    throw new CourtValidationError("Fasilitas harus berupa array string.");
  } else if (rawFacilities.length === 0) {
    facilities = [];
  } else {
    facilities = stringArray(rawFacilities, "Fasilitas");
  }

const latitude = numberValue(
  payload.latitude ?? existingData.latitude ?? 0,
  "Latitude",
  -90,
  90,
);

const longitude = numberValue(
  payload.longitude ?? existingData.longitude ?? 0,
  "Longitude",
  -180,
  180,
);

const coordinatesExplicitlyProvided =
  payload.latitude !== undefined || payload.longitude !== undefined;

if (
  latitude === 0 &&
  longitude === 0 &&
  (Object.keys(existingData).length === 0 || coordinatesExplicitlyProvided)
) {
  throw new CourtValidationError("Titik koordinat lapangan tidak valid.");
}

  const priceRules = objectValue(payload.priceRules, "priceRules");
  if (
    Object.keys(priceRules).length === 0 ||
    Object.values(priceRules).some(
      (price) => typeof price !== "number" || !Number.isFinite(price) || price <= 0,
    )
  ) {
    throw new CourtValidationError("Harga harus berupa angka positif.");
  }

  const openingHours = validateOpeningHours(payload.openingHours);
  const slotDuration = numberValue(payload.slotDuration ?? 60, "Durasi slot", 15, 180);

  if (slotDuration % 15 !== 0) {
    throw new CourtValidationError("Durasi slot harus kelipatan 15 menit.");
  }

  const imageUrl = payload.imageUrl;
  if (imageUrl !== undefined && imageUrl !== null && typeof imageUrl !== "string") {
    throw new CourtValidationError("imageUrl tidak valid.");
  }

  const description = payload.description;
  if (description !== undefined && typeof description !== "string") {
    throw new CourtValidationError("description tidak valid.");
  }

  const verificationStatus =
    payload.verificationStatus ?? existingData.verificationStatus ?? "pending_verification";

  if (
    typeof verificationStatus !== "string" ||
    !verificationStatuses.includes(verificationStatus as typeof verificationStatuses[number])
  ) {
    throw new CourtValidationError("Status verifikasi tidak valid.");
  }

  const isActive = payload.isActive ?? existingData.isActive ?? false;
  if (typeof isActive !== "boolean") {
    throw new CourtValidationError("isActive harus berupa boolean.");
  }

  if (isActive && verificationStatus !== "verified") {
    throw new CourtValidationError(
      "Lapangan hanya dapat diaktifkan jika sudah terverifikasi.",
    );
  }

  return {
    name,
    placeId: payload.placeId ?? existingData.placeId ?? null,
    sportTypes,
    addressDisplay,
    latitude,
    longitude,
    priceRules,
    facilities,
    openingHours,
    ownerId: existingData.ownerId ?? uid,
    verificationStatus,
    isActive,
    imageUrl: imageUrl ?? existingData.imageUrl ?? null,
    description: description ?? existingData.description ?? "",
    slotDuration,
  };
}
