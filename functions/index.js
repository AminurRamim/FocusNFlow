const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, Timestamp, FieldValue } = require("firebase-admin/firestore");

initializeApp();
const db = getFirestore();
const FRESH_MS = 15 * 60 * 1000;

function requireAuth(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
  return request.auth.uid;
}

// Joins a group after checking capacity. Clients cannot write membership directly.
exports.joinGroup = onCall(async (request) => {
  const uid = requireAuth(request);
  const groupId = String(request.data?.groupId ?? "").trim();
  if (!groupId) throw new HttpsError("invalid-argument", "groupId is required.");

  const ref = db.collection("groups").doc(groupId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "Group not found.");
    const group = snap.data();
    if (group.members.includes(uid)) return;
    if (group.members.length >= group.capacity) {
      throw new HttpsError("resource-exhausted", "This group is full.");
    }
    tx.update(ref, { members: [...group.members, uid] });
  });
  return { ok: true };
});

// Leaves a group. Owners must delete the group instead of leaving it.
exports.leaveGroup = onCall(async (request) => {
  const uid = requireAuth(request);
  const groupId = String(request.data?.groupId ?? "").trim();
  if (!groupId) throw new HttpsError("invalid-argument", "groupId is required.");

  const ref = db.collection("groups").doc(groupId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "Group not found.");
    const group = snap.data();
    if (!group.members.includes(uid)) return;
    if (group.owner === uid) {
      throw new HttpsError("failed-precondition", "The owner cannot leave. Delete the group instead.");
    }
    tx.update(ref, { members: group.members.filter((m) => m !== uid) });
  });
  return { ok: true };
});

// Proposes a session after checking membership, room freshness, capacity, and conflicts.
exports.proposeSession = onCall(async (request) => {
  const uid = requireAuth(request);
  const { groupId, roomId, start, end } = request.data ?? {};
  const startDate = new Date(start);
  const endDate = new Date(end);

  if (
    !groupId || !roomId ||
    Number.isNaN(startDate.getTime()) || Number.isNaN(endDate.getTime()) ||
    endDate <= startDate
  ) {
    throw new HttpsError("invalid-argument", "Provide groupId, roomId, and a valid start and end.");
  }

  const groupSnap = await db.collection("groups").doc(groupId).get();
  if (!groupSnap.exists) throw new HttpsError("not-found", "Group not found.");
  const group = groupSnap.data();
  if (!group.members.includes(uid)) {
    throw new HttpsError("permission-denied", "Only members can propose sessions.");
  }

  const roomSnap = await db.collection("rooms").doc(roomId).get();
  if (!roomSnap.exists) throw new HttpsError("not-found", "Room not found.");
  const room = roomSnap.data();
  const updated = room.updatedAt && room.updatedAt.toDate ? room.updatedAt.toDate() : null;
  if (!updated || Date.now() - updated.getTime() > FRESH_MS) {
    throw new HttpsError("failed-precondition", "Room occupancy is stale or unknown.");
  }
  if (group.members.length > room.capacity) {
    throw new HttpsError("failed-precondition", "The room is too small for this group.");
  }

  // Overlap check: any live session that starts before the new end and ends after the new start.
  const candidates = await db.collection("studySessions")
    .where("start", "<", Timestamp.fromDate(endDate)).get();
  for (const doc of candidates.docs) {
    const s = doc.data();
    if (s.status === "cancelled") continue;
    if (!(s.end.toDate() > startDate)) continue;
    const roomClash = s.room === roomId;
    const attendeeClash = (s.attendees || []).some((id) => group.members.includes(id));
    if (roomClash || attendeeClash) {
      throw new HttpsError("already-exists", "This time conflicts with another session.");
    }
  }

  const sessionRef = db.collection("groups").doc(groupId).collection("sessions").doc();
  const payload = {
    groupId,
    start: Timestamp.fromDate(startDate),
    end: Timestamp.fromDate(endDate),
    room: roomId,
    attendees: group.members,
    status: "proposed",
    proposedBy: uid,
    createdAt: FieldValue.serverTimestamp(),
  };
  const batch = db.batch();
  batch.set(sessionRef, payload);
  batch.set(db.collection("studySessions").doc(sessionRef.id), payload);
  await batch.commit();
  return { sessionId: sessionRef.id };
});
