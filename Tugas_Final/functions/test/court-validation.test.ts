import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  CourtValidationError,
  validateCourtPayload,
} from "../src/courts/court-validation";

const validPayload = {
  name: "CourtMate Futsal",
  addressDisplay: "Makassar, Sulawesi Selatan",
  sportTypes: ["Futsal"],
  facilities: ["Parkir", "Toilet"],
  latitude: -5.1477,
  longitude: 119.4327,
  priceRules: { hourly: 150000 },
  openingHours: {
    open: "08:00",
    close: "22:00",
    days: ["Monday", "Tuesday", "Wednesday"],
  },
  slotDuration: 60,
};

describe("validateCourtPayload", () => {
  it("accepts a valid new court payload", () => {
    const result = validateCourtPayload(validPayload, {}, "admin-uid");

    assert.equal(result.name, "CourtMate Futsal");
    assert.equal(result.ownerId, "admin-uid");
    assert.equal(result.verificationStatus, "pending_verification");
    assert.equal(result.isActive, false);
    assert.deepEqual(result.facilities, ["Parkir", "Toilet"]);
  });

  it("uses default values for optional fields", () => {
    const result = validateCourtPayload(
      {
        ...validPayload,
        facilities: undefined,
        slotDuration: undefined,
      },
      {},
      "admin-uid",
    );

    assert.deepEqual(result.facilities, []);
    assert.equal(result.slotDuration, 60);
    assert.equal(result.imageUrl, null);
    assert.equal(result.description, "");
  });

  it("rejects an empty court name", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, name: " " }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects an empty sport type list", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, sportTypes: [] }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects invalid facilities type", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, facilities: "Parkir" }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects invalid coordinates", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, latitude: 91 }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

    it("rejects zero-zero coordinates for a new court", () => {
    assert.throws(
      () =>
        validateCourtPayload(
          { ...validPayload, latitude: 0, longitude: 0 },
          {},
          "admin-uid",
        ),
      CourtValidationError,
    );
  });

  it("rejects explicitly submitted zero-zero coordinates during update", () => {
    assert.throws(
      () =>
        validateCourtPayload(
          { ...validPayload, latitude: 0, longitude: 0 },
          { latitude: -5.1234, longitude: 119.4567 },
          "admin-uid",
        ),
      CourtValidationError,
    );
  });

  it("preserves existing coordinates when omitted during update", () => {
    const result = validateCourtPayload(
      {
        ...validPayload,
        latitude: undefined,
        longitude: undefined,
      },
      {
        latitude: -5.1234,
        longitude: 119.4567,
      },
      "admin-uid",
    );

    assert.equal(result.latitude, -5.1234);
    assert.equal(result.longitude, 119.4567);
  });

  it("rejects invalid price rules", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, priceRules: { hourly: -100 } }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects invalid opening time format", () => {
    assert.throws(
      () => validateCourtPayload({
        ...validPayload,
        openingHours: { ...validPayload.openingHours, open: "8:00" },
      }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects closing time before opening time", () => {
    assert.throws(
      () => validateCourtPayload({
        ...validPayload,
        openingHours: { ...validPayload.openingHours, open: "22:00", close: "08:00" },
      }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects invalid slot duration", () => {
    assert.throws(
      () => validateCourtPayload({ ...validPayload, slotDuration: 50 }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("rejects activating an unverified court", () => {
    assert.throws(
      () => validateCourtPayload({
        ...validPayload,
        isActive: true,
        verificationStatus: "pending_verification",
      }, {}, "admin-uid"),
      CourtValidationError,
    );
  });

  it("allows an active verified court", () => {
    const result = validateCourtPayload({
      ...validPayload,
      isActive: true,
      verificationStatus: "verified",
    }, {}, "admin-uid");

    assert.equal(result.isActive, true);
    assert.equal(result.verificationStatus, "verified");
  });

  it("preserves existing owner and verification status when editing", () => {
    const result = validateCourtPayload(
      validPayload,
      {
        ownerId: "original-owner",
        verificationStatus: "verified",
        isActive: true,
      },
      "admin-uid",
    );

    assert.equal(result.ownerId, "original-owner");
    assert.equal(result.verificationStatus, "verified");
    assert.equal(result.isActive, true);
  });

  it("deduplicates sport types and facilities", () => {
    const result = validateCourtPayload({
      ...validPayload,
      sportTypes: ["Futsal", "Futsal"],
      facilities: ["Parkir", "Parkir", "Toilet"],
    }, {}, "admin-uid");

    assert.deepEqual(result.sportTypes, ["Futsal"]);
    assert.deepEqual(result.facilities, ["Parkir", "Toilet"]);
  });
});
