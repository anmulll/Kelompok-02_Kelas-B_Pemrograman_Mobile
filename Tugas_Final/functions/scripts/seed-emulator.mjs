import { createRequire } from "node:module";
import { createConnection } from "node:net";

const require = createRequire(import.meta.url);
const admin = require("firebase-admin");
const { Timestamp } = require("firebase-admin/firestore");

const PROJECT_ID = "courtmate-40007";
const SEED_SOURCE = "courtmate-demo-v1";
const FIRESTORE_HOST = "127.0.0.1";
const FIRESTORE_PORT = 8080;
const AUTH_HOST = "127.0.0.1";
const AUTH_PORT = 9099;
const DEMO_PASSWORD = "CourtMateDemo123!";

if (
  process.env.FIREBASE_PROJECT_ID &&
  process.env.FIREBASE_PROJECT_ID !== PROJECT_ID
) {
  throw new Error("FIREBASE_PROJECT_ID tidak sesuai project Emulator CourtMate.");
}

process.env.FIRESTORE_EMULATOR_HOST =
  `${FIRESTORE_HOST}:${FIRESTORE_PORT}`;
process.env.FIREBASE_AUTH_EMULATOR_HOST =
  `${AUTH_HOST}:${AUTH_PORT}`;

admin.initializeApp({ projectId: PROJECT_ID });

const db = admin.firestore();
const auth = admin.auth();

const USERS = [
  {
    uid: "demo_mhs_001",
    name: "Andi Pratama",
    email: "andi.pratama@courtmate.test",
    phone: "081200000001",
    nimInstitution: "DEMO001",
  },
  {
    uid: "demo_mhs_002",
    name: "Nadia Putri",
    email: "nadia.putri@courtmate.test",
    phone: "081200000002",
    nimInstitution: "DEMO002",
  },
  {
    uid: "demo_mhs_003",
    name: "Fajar Ramadhan",
    email: "fajar.ramadhan@courtmate.test",
    phone: "081200000003",
    nimInstitution: "DEMO003",
  },
  {
    uid: "demo_mhs_004",
    name: "Salsa Anindya",
    email: "salsa.anindya@courtmate.test",
    phone: "081200000004",
    nimInstitution: "DEMO004",
  },
  {
    uid: "demo_mhs_005",
    name: "Rizky Maulana",
    email: "rizky.maulana@courtmate.test",
    phone: "081200000005",
    nimInstitution: "DEMO005",
  },
];

const ADMIN = {
  uid: "demo_admin_001",
  name: "CourtMate Administrator",
  email: "admin@courtmate.test",
  phone: "081200000000",
  nimInstitution: null,
  role: "admin",
};

const AUTH_USERS = [...USERS, ADMIN];

const COURTS = [
  {
    id: "demo-court-futsal-01",
    name: "Arena Futsal Demo A",
    sportTypes: ["Futsal"],
    addressDisplay: "Lokasi Simulasi CourtMate, Tamalanrea, Makassar",
    latitude: -5.1301,
    longitude: 119.4896,
    price: 150000,
    facilities: ["Parkir", "Toilet", "Mushola", "Lampu"],
    open: "06:00",
    close: "22:00",
    verificationStatus: "verified",
    isActive: true,
    description: "Lapangan futsal fiktif untuk pengujian aplikasi CourtMate.",
  },
  {
    id: "demo-court-badminton-01",
    name: "GOR Badminton Demo B",
    sportTypes: ["Badminton"],
    addressDisplay: "Lokasi Simulasi CourtMate, Panakkukang, Makassar",
    latitude: -5.1608,
    longitude: 119.4485,
    price: 60000,
    facilities: ["Parkir", "Toilet", "Kantin", "Sewa Raket"],
    open: "06:00",
    close: "22:00",
    verificationStatus: "verified",
    isActive: true,
    description: "GOR badminton fiktif untuk pengujian aplikasi CourtMate.",
  },
  {
    id: "demo-court-basket-01",
    name: "Basket Court Demo C",
    sportTypes: ["Basket"],
    addressDisplay: "Lokasi Simulasi CourtMate, Rappocini, Makassar",
    latitude: -5.175,
    longitude: 119.435,
    price: 100000,
    facilities: ["Parkir", "Toilet", "Outdoor", "Lampu"],
    open: "07:00",
    close: "21:00",
    verificationStatus: "verified",
    isActive: true,
    description: "Lapangan basket fiktif untuk pengujian aplikasi CourtMate.",
  },
  {
    id: "demo-court-tenis-01",
    name: "Tenis Court Demo D",
    sportTypes: ["Tenis"],
    addressDisplay: "Lokasi Simulasi CourtMate, Biringkanaya, Makassar",
    latitude: -5.085,
    longitude: 119.515,
    price: 130000,
    facilities: ["Parkir", "Toilet", "Outdoor", "Lampu"],
    open: "06:00",
    close: "21:00",
    verificationStatus: "verified",
    isActive: true,
    description: "Lapangan tenis fiktif untuk pengujian aplikasi CourtMate.",
  },
  {
    id: "demo-court-voli-01",
    name: "Voli Court Demo E",
    sportTypes: ["Voli"],
    addressDisplay: "Lokasi Simulasi CourtMate, Manggala, Makassar",
    latitude: -5.175,
    longitude: 119.49,
    price: 90000,
    facilities: ["Parkir", "Toilet", "Outdoor"],
    open: "07:00",
    close: "21:00",
    verificationStatus: "verified",
    isActive: true,
    description: "Lapangan voli fiktif untuk pengujian aplikasi CourtMate.",
  },
  {
    id: "demo-court-futsal-02",
    name: "Arena Futsal Demo F",
    sportTypes: ["Futsal"],
    addressDisplay: "Lokasi Simulasi CourtMate, Mariso, Makassar",
    latitude: -5.158,
    longitude: 119.41,
    price: 170000,
    facilities: ["Parkir", "Toilet", "Kantin"],
    open: "07:00",
    close: "22:00",
    verificationStatus: "pending_verification",
    isActive: false,
    description: "Lapangan simulasi dengan status menunggu verifikasi.",
  },
  {
    id: "demo-court-badminton-02",
    name: "GOR Badminton Demo G",
    sportTypes: ["Badminton"],
    addressDisplay: "Lokasi Simulasi CourtMate, Ujung Pandang, Makassar",
    latitude: -5.135,
    longitude: 119.405,
    price: 70000,
    facilities: ["Parkir", "Toilet", "Kantin"],
    open: "06:00",
    close: "22:00",
    verificationStatus: "pending_verification",
    isActive: false,
    description: "GOR simulasi dengan status menunggu verifikasi.",
  },
  {
    id: "demo-court-tenis-02",
    name: "Tenis Court Demo H",
    sportTypes: ["Tenis"],
    addressDisplay: "Lokasi Simulasi CourtMate, Wajo, Makassar",
    latitude: -5.125,
    longitude: 119.415,
    price: 110000,
    facilities: ["Parkir", "Toilet"],
    open: "06:00",
    close: "21:00",
    verificationStatus: "rejected",
    isActive: false,
    description: "Lapangan simulasi dengan status ditolak.",
  },
];

const BOOKING_SCENARIOS = [
  { id: "booking-001", user: 0, court: 0, day: 1, hour: 8, status: "confirmed" },
  { id: "booking-002", user: 1, court: 1, day: 1, hour: 10, status: "pending_payment" },
  { id: "booking-003", user: 2, court: 2, day: 2, hour: 14, status: "confirmed" },
  { id: "booking-004", user: 3, court: 3, day: 2, hour: 18, status: "cancelled" },
  { id: "booking-005", user: 4, court: 4, day: 3, hour: 8, status: "completed" },
  { id: "booking-006", user: 0, court: 1, day: 3, hour: 10, status: "expired" },
  { id: "booking-007", user: 1, court: 2, day: 4, hour: 14, status: "confirmed" },
  { id: "booking-008", user: 2, court: 3, day: 4, hour: 18, status: "payment_failed" },
  { id: "booking-009", user: 3, court: 0, day: 5, hour: 8, status: "pending_payment" },
  { id: "booking-010", user: 4, court: 4, day: 5, hour: 10, status: "confirmed" },
  { id: "booking-011", user: 0, court: 2, day: 6, hour: 14, status: "cancelled" },
  { id: "booking-012", user: 1, court: 3, day: 6, hour: 18, status: "confirmed" },
  { id: "booking-013", user: 2, court: 4, day: 1, hour: 8, status: "expired" },
  { id: "booking-014", user: 3, court: 0, day: 2, hour: 10, status: "payment_failed" },
  { id: "booking-015", user: 4, court: 1, day: 3, hour: 14, status: "confirmed" },
  { id: "booking-016", user: 0, court: 2, day: 4, hour: 18, status: "pending_payment" },
  { id: "booking-017", user: 1, court: 3, day: 5, hour: 8, status: "completed" },
  { id: "booking-018", user: 2, court: 4, day: 6, hour: 10, status: "cancelled" },
  { id: "booking-019", user: 3, court: 0, day: 1, hour: 14, status: "confirmed" },
  { id: "booking-020", user: 4, court: 1, day: 2, hour: 18, status: "expired" },
  { id: "booking-021", user: 0, court: 2, day: 3, hour: 8, status: "payment_failed" },
  { id: "booking-022", user: 1, court: 3, day: 4, hour: 10, status: "confirmed" },
  { id: "booking-023", user: 2, court: 4, day: 5, hour: 14, status: "pending_payment" },
  { id: "booking-024", user: 3, court: 0, day: 6, hour: 18, status: "confirmed" },
];

function checkEmulatorPort(host, port, label) {
  return new Promise((resolve, reject) => {
    const socket = createConnection({ host, port, timeout: 3000 });

    socket.once("connect", () => {
      socket.destroy();
      resolve();
    });

    socket.once("timeout", () => {
      socket.destroy();
      reject(new Error(`${label} tidak merespons pada ${host}:${port}`));
    });

    socket.once("error", () => {
      reject(new Error(`${label} tidak aktif pada ${host}:${port}`));
    });
  });
}

function dateAtOffset(dayOffset, hour, minute = 0) {
  const date = new Date();
  date.setDate(date.getDate() + dayOffset);
  date.setHours(hour, minute, 0, 0);
  return date;
}

function dateKey(date) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}${month}${day}`;
}

function slotId(courtId, date, hour) {
  return `${courtId}_${dateKey(date)}_${String(hour).padStart(2, "0")}`;
}

function timestamp(date) {
  return Timestamp.fromDate(date);
}

async function preflightAuthUsers() {
  const results = [];

  for (const user of AUTH_USERS) {
    let existingByUid = null;

    try {
      existingByUid = await auth.getUser(user.uid);
    } catch (error) {
      if (error.code !== "auth/user-not-found") {
        throw error;
      }
    }

    if (existingByUid) {
      if (existingByUid.email?.toLowerCase() !== user.email.toLowerCase()) {
        throw new Error(
          `UID ${user.uid} sudah digunakan oleh email berbeda. Seed dihentikan.`,
        );
      }

      results.push({
        user,
        exists: true,
      });

      continue;
    }

    try {
      const existingByEmail = await auth.getUserByEmail(user.email);

      if (existingByEmail.uid !== user.uid) {
        throw new Error(
          `Email ${user.email} sudah terhubung dengan UID berbeda. Seed dihentikan.`,
        );
      }

      results.push({
        user,
        exists: true,
      });
    } catch (error) {
      if (error.code !== "auth/user-not-found") {
        throw error;
      }

      results.push({
        user,
        exists: false,
      });
    }
  }

  console.log("Preflight Auth seluruh akun aman.");

  return results;
}

async function ensureAuthUser(user) {
  try {
    const authUser = await auth.getUser(user.uid);

    if (authUser.email?.toLowerCase() !== user.email.toLowerCase()) {
      throw new Error(
        `UID ${user.uid} sudah digunakan oleh email berbeda. Seed dihentikan.`,
      );
    }

    return authUser;
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw error;
    }
  }

  try {
    const emailUser = await auth.getUserByEmail(user.email);

    if (emailUser.uid !== user.uid) {
      throw new Error(
        `Email ${user.email} sudah terhubung dengan UID berbeda. Seed dihentikan.`,
      );
    }

    return emailUser;
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw error;
    }
  }

  return auth.createUser({
    uid: user.uid,
    email: user.email,
    password: DEMO_PASSWORD,
    displayName: user.name,
  });
}

async function commitInChunks(writes, chunkSize = 400) {
  for (let i = 0; i < writes.length; i += chunkSize) {
    const batch = db.batch();
    const chunk = writes.slice(i, i + chunkSize);

    for (const write of chunk) {
      batch.set(write.ref, write.data);
    }

    await batch.commit();
  }
}

async function seed() {
  console.log("Memeriksa koneksi Firebase Emulator...");

  await Promise.all([
    checkEmulatorPort(FIRESTORE_HOST, FIRESTORE_PORT, "Firestore Emulator"),
    checkEmulatorPort(AUTH_HOST, AUTH_PORT, "Auth Emulator"),
  ]);

  console.log("Port Emulator aktif.");

  // Read-only checks sebelum penulisan data apa pun.
  await Promise.all([
    db.collection("users").limit(1).get(),
    auth.listUsers(1),
  ]);

  console.log(`Project Emulator: ${PROJECT_ID}`);
  console.log("Pemeriksaan read-only berhasil.");

  await preflightAuthUsers();

   // Safety preflight: periksa semua target sebelum penulisan.
  const targetRefs = [
    ...AUTH_USERS.map((user) => db.collection("users").doc(user.uid)),
    ...COURTS.map((court) => db.collection("courts").doc(court.id)),
    ...BOOKING_SCENARIOS.map((scenario) => {
      const user = USERS[scenario.user];
      return db.collection("bookings").doc(`${user.uid}_${scenario.id}`);
    }),
  ];

  const existingDocs = await Promise.all(
    targetRefs.map((ref) => ref.get()),
  );

  const unsafeDocs = existingDocs.filter(
    (doc) => doc.exists && doc.data()?.seedSource !== SEED_SOURCE,
  );

  if (unsafeDocs.length > 0) {
    throw new Error(
      "Seed dihentikan: dokumen target existing tanpa marker seed. " +
      unsafeDocs.map((doc) => doc.ref.path).join(", "),
    );
  }

  console.log("Preflight users, courts, dan bookings aman.");
  console.log("Mulai menyiapkan data dummy...");

  const now = new Date();
  const nowTimestamp = timestamp(now);

  const firestoreWrites = [];
  const userUidByIndex = USERS.map((user) => user.uid);

  // Menyiapkan profil Firestore pengguna demo.
for (const user of USERS) {

    firestoreWrites.push({
      ref: db.collection("users").doc(user.uid),
      data: {
        uid: user.uid,
        name: user.name,
        email: user.email,
        phone: user.phone,
        nimInstitution: user.nimInstitution,
        role: "student",
        photoUrl: null,
        isActive: true,
        createdAt: nowTimestamp,
        updatedAt: nowTimestamp,
        seedSource: SEED_SOURCE,
        isDummy: true,
      },
    });
  }

    // Menyiapkan profil Firestore admin demo.
  firestoreWrites.push({
    ref: db.collection("users").doc(ADMIN.uid),
    data: {
      uid: ADMIN.uid,
      name: ADMIN.name,
      email: ADMIN.email,
      phone: ADMIN.phone,
      nimInstitution: ADMIN.nimInstitution,
      role: ADMIN.role,
      photoUrl: null,
      isActive: true,
      createdAt: nowTimestamp,
      updatedAt: nowTimestamp,
      seedSource: SEED_SOURCE,
      isDummy: true,
    },
  });

  // Lapangan.
  const defaultCourtImage = (sportTypes = []) => {
    const primary = (sportTypes[0] || "").toLowerCase();
    if (primary.includes("badminton")) {
      return "assets/images/courts/badminton_nusantara.jpg";
    }
    if (
      primary.includes("tenis") ||
      primary.includes("basket") ||
      primary.includes("voli")
    ) {
      return "assets/images/courts/tenis_senayan.jpg";
    }
    return "assets/images/courts/futsal_merdeka.jpg";
  };

  for (const court of COURTS) {
    firestoreWrites.push({
      ref: db.collection("courts").doc(court.id),
      data: {
        name: court.name,
        placeId: null,
        sportTypes: court.sportTypes,
        addressDisplay: court.addressDisplay,
        latitude: court.latitude,
        longitude: court.longitude,
        priceRules: { hourly: court.price },
        facilities: court.facilities,
        openingHours: {
          open: court.open,
          close: court.close,
          display: `${court.open} - ${court.close}`,
          days: ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"],
        },
        ownerId: USERS[0].uid,
        verificationStatus: court.verificationStatus,
        isActive: court.isActive,
        slotDuration: 60,
        imageUrl: court.imageUrl ?? defaultCourtImage(court.sportTypes),
        description: court.description,
        createdAt: nowTimestamp,
        updatedAt: nowTimestamp,
        seedSource: SEED_SOURCE,
        isDummy: true,
      },
    });
  }

  // Slot tanggal kemarin hingga 6 hari ke depan.
  const slotWrites = [];
  const slotLookup = new Map();

  for (const court of COURTS) {
    const [openHour] = court.open.split(":").map(Number);
    const [closeHour] = court.close.split(":").map(Number);

    for (let dayOffset = -1; dayOffset <= 6; dayOffset++) {
      for (let hour = openHour; hour < closeHour; hour++) {
        const startAt = dateAtOffset(dayOffset, hour);
        const endAt = dateAtOffset(dayOffset, hour + 1);
        const id = slotId(court.id, startAt, hour);

        const data = {
          courtId: court.id,
          startAt: timestamp(startAt),
          endAt: timestamp(endAt),
          price: court.price,
          currency: "IDR",
          status: "available",
          bookingId: null,
          holdExpiresAt: null,
          updatedAt: nowTimestamp,
          seedSource: SEED_SOURCE,
          isDummy: true,
        };

        slotLookup.set(id, data);

        slotWrites.push({
          ref: db.collection("slots").doc(id),
          data,
        });
      }
    }
  }

  // Safety preflight untuk seluruh slot target.
  for (let i = 0; i < slotWrites.length; i += 100) {
    const chunk = slotWrites.slice(i, i + 100);

    const existingSlots = await Promise.all(
      chunk.map((write) => write.ref.get()),
    );

    const unsafeSlots = existingSlots.filter(
      (doc) => doc.exists && doc.data()?.seedSource !== SEED_SOURCE,
    );

    if (unsafeSlots.length > 0) {
      throw new Error(
        "Seed dihentikan: ditemukan slot existing tanpa marker seed. " +
        unsafeSlots.map((doc) => doc.ref.path).join(", "),
      );
    }
  }

  console.log("Preflight slot aman.");

  // Slot unavailable untuk variasi tampilan kalender.
  for (const court of COURTS.slice(0, 5)) {
    const unavailableDate = dateAtOffset(2, 12);
    const unavailableId = slotId(court.id, unavailableDate, 12);
    const unavailableData = slotLookup.get(unavailableId);

    if (unavailableData) {
      unavailableData.status = "unavailable";
    }
  }

  // Booking dummy beserta konsistensi status slot.
  const bookingWrites = [];
  const processedBookingSlots = new Set();

  for (const scenario of BOOKING_SCENARIOS) {
    const court = COURTS[scenario.court];
    const user = USERS[scenario.user];

    const dayOffset =
      scenario.status === "completed" ? -1 : scenario.day;

    const startAt = dateAtOffset(dayOffset, scenario.hour);
    const endAt = dateAtOffset(dayOffset, scenario.hour + 1);

    const currentSlotId = slotId(court.id, startAt, scenario.hour);
    const currentSlot = slotLookup.get(currentSlotId);

    if (!currentSlot) {
      throw new Error(`Slot booking tidak ditemukan: ${currentSlotId}`);
    }

    const bookingDocId = `${user.uid}_${scenario.id}`;

    if (processedBookingSlots.has(currentSlotId)) {
      throw new Error(
        `Duplikasi skenario booking pada slot ${currentSlotId}: ${scenario.id}`,
      );
    }

    if (currentSlot.bookingId !== null || currentSlot.status !== "available") {
      throw new Error(
        `Slot tidak tersedia untuk skenario ${scenario.id}: ${currentSlotId}`,
      );
    }

    processedBookingSlots.add(currentSlotId);

    const isHeld = scenario.status === "pending_payment";
    const isBooked =
      scenario.status === "confirmed" ||
      scenario.status === "completed";

    currentSlot.status = isHeld ? "held" : isBooked ? "booked" : "available";
    currentSlot.bookingId = isHeld || isBooked ? bookingDocId : null;
    currentSlot.holdExpiresAt = isHeld
      ? timestamp(new Date(Date.now() + 7 * 60 * 1000))
      : null;

    const bookingData = {
      userId: user.uid,
      courtId: court.id,
      slotId: currentSlotId,
      courtName: court.name,
      startAt: timestamp(startAt),
      endAt: timestamp(endAt),
      amount: court.price,
      currency: "IDR",
      bookingStatus: scenario.status,
      paymentId: null,
      idempotencyKey: scenario.id,
      createdAt: timestamp(
  scenario.status === "completed"
    ? dateAtOffset(-2, 12)
    : now,
),
      updatedAt: nowTimestamp,
      confirmedAt: isBooked
  ? timestamp(
      scenario.status === "completed" ? startAt : now,
    )
  : null,
      holdExpiresAt: isHeld
        ? timestamp(new Date(Date.now() + 7 * 60 * 1000))
        : null,
      seedSource: SEED_SOURCE,
      isDummy: true,
    };

    if (scenario.status === "cancelled") {
      bookingData.cancelReason = "Simulasi pembatalan booking.";
    }

    if (scenario.status === "completed") {
      bookingData.confirmedAt = timestamp(startAt);
    }

    bookingWrites.push({
      ref: db.collection("bookings").doc(bookingDocId),
      data: bookingData,
    });
  }

  // Tulis slot yang sudah diperbarui dengan status booking.
  const finalSlotWrites = slotWrites.map((write) => {
    const id = write.ref.id;
    return {
      ref: write.ref,
      data: slotLookup.get(id),
    };
  });

  // Membuat akun demo setelah preflight seluruh dokumen lolos.
  for (const user of AUTH_USERS) {
    await ensureAuthUser(user);
  }
  await auth.setCustomUserClaims(ADMIN.uid, { role: "admin" });

  await commitInChunks(firestoreWrites);
  await commitInChunks(finalSlotWrites);
  await commitInChunks(bookingWrites);

  const statusCounts = BOOKING_SCENARIOS.reduce((counts, scenario) => {
    counts[scenario.status] = (counts[scenario.status] || 0) + 1;
    return counts;
  }, {});

  console.log("");
  console.log("========================================");
  console.log("COURTMATE EMULATOR SEED BERHASIL");
  console.log("========================================");
  console.log(`Project ID : ${PROJECT_ID}`);
  console.log(`Students  : ${USERS.length}`);
  console.log(`Admins    : 1`);
  console.log(`Total Auth: ${AUTH_USERS.length}`);
  console.log(`Courts     : ${COURTS.length}`);
  console.log(`Slots      : ${finalSlotWrites.length}`);
  console.log(`Bookings   : ${bookingWrites.length}`);
  console.log("");
  console.log("Booking per status:");

  for (const [status, count] of Object.entries(statusCounts)) {
    console.log(`  ${status}: ${count}`);
  }

  console.log("");
    console.log("Akun login demo (Auth Emulator):");

  console.log("Mahasiswa:");
  for (const user of USERS) {
    console.log(`  ${user.email} / ${DEMO_PASSWORD}`);
  }
  console.log("Admin:");
  console.log(`  ${ADMIN.email} / ${DEMO_PASSWORD}`);
  console.log("");
  console.log("Semua data Firestore memiliki marker:", SEED_SOURCE);
  console.log("Seeder tidak menghapus dokumen apa pun.");
}

seed()
  .catch((error) => {
    console.error("");
    console.error("SEED GAGAL:", error.message);
    process.exitCode = 1;
  })
  .finally(async () => {
    await admin.app().delete();
  });
