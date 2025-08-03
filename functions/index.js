/************************************************
 *  Cloud Functions v2 – Firestore Triggers
 *  -------------------------------------------
 *  1. notifyAdminsOnNewIncident  (existing)
 *  2. notifyAllOnNewIncident     (NEW)
 *  3. notifyOwnerOnNewComment    (NEW)
 ************************************************/

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const functions = require("firebase-functions/v2");
const admin = require("firebase-admin");

admin.initializeApp();

/* ──────────────────────────────────────────────
   1. PANIC EVENTS  (unchanged)
────────────────────────────────────────────── */
exports.notifyAdminsOnNewIncident = onDocumentCreated(
  "Panic/{panicId}",
  async (event) => {
    const data = event.data?.fields;
    if (!data || data.removed?.booleanValue === true) return;

    const userEmail  = data.userEmail?.stringValue  ?? "Unknown";
    const timestamp  = data.timestamp?.timestampValue ?? "";
    const latitude   = data.latitude?.doubleValue?.toString()   ?? "";
    const longitude  = data.longitude?.doubleValue?.toString()  ?? "";

    const message = {
      notification: {
        title: "🚨 Panic Button Pressed",
        body : `By ${userEmail} at ${timestamp}`,
      },
      topic: "PanicEvents",          // Admins listen to this topic
      data : { userEmail, timestamp, latitude, longitude },
    };

    try {
      await admin.messaging().send(message);
      console.log("✅ Panic notification sent:", event.params.panicId);
    } catch (err) {
      console.error("❌ Failed to send panic notification:", err);
    }
  }
);

/* ──────────────────────────────────────────────
   2. INCIDENTS – notify EVERYONE on topic
   Collection: Incidents/{incidentId}
────────────────────────────────────────────── */
exports.notifyAllOnNewIncident = onDocumentCreated(
  "Incidents/{incidentId}",
  async (event) => {
    const data = event.data?.fields;
    if (!data) return;           // Defensive guard

    const incidentType = data.incidentType?.stringValue ?? "Incident";
    const timestamp    = data.time?.timestampValue      ?? ""; // your field name = "time"
    const reporter     = data.userEmail?.stringValue    ?? "Someone";

    const message = {
      notification: {
        title: `${incidentType} Reported`,
        body : `By ${reporter} at ${timestamp}`,
      },
      topic: "Incidents",        // Everybody who wants incident alerts subscribes
      data : { incidentType, timestamp, reporter },
    };

    try {
      await admin.messaging().send(message);
      console.log("✅ Incident broadcast sent:", event.params.incidentId);
    } catch (err) {
      console.error("❌ Failed to send incident broadcast:", err);
    }
  }
);

/* ──────────────────────────────────────────────
   3. COMMENTS – notify ONLY the incident owner
   Collection: Comments/{commentId}
   Expected comment doc fields:
     - incidentId   (string)
     - incidentType (string)   // cached for convenience
     - commenter    (string)   // email, name, or uid
────────────────────────────────────────────── */
exports.notifyOwnerOnNewComment = onDocumentCreated(
  "Comments/{commentId}",
  async (event) => {
    const commentData = event.data?.fields;
    if (!commentData) return;

    const incidentId   = commentData.incidentId?.stringValue  ?? null;
    const incidentType = commentData.incidentType?.stringValue ?? "your incident";
    const commenter    = commentData.commenter?.stringValue    ?? "Someone";

    if (!incidentId) return;

    try {
      /* 1. Fetch the incident to find the owner */
      const incidentSnap = await admin
        .firestore()
        .doc(`Incidents/${incidentId}`)
        .get();

      if (!incidentSnap.exists) {
        console.warn("Incident not found:", incidentId);
        return;
      }

      const incident = incidentSnap.data();
      const ownerUid   = incident?.userId   ?? null;     // adjust to your field names
      const ownerEmail = incident?.userEmail ?? null;

      if (!ownerUid) {
        console.warn("Owner uid missing for incident:", incidentId);
        return;
      }

      /* 2. Fetch the owner’s current FCM token(s) */
      const userSnap = await admin
        .firestore()
        .doc(`Users/${ownerUid}`)
        .get();

      if (!userSnap.exists) {
        console.warn("User doc not found:", ownerUid);
        return;
      }

      const tokens = userSnap.data()?.fcmTokens ?? [];   // array of strings
      if (tokens.length === 0) {
        console.warn("No FCM tokens for owner:", ownerUid);
        return;
      }

      /* 3. Build and send a multicast message */
      const msg = {
        notification: {
          title: "💬 New Comment",
          body : `${commenter} commented on your ${incidentType}`,
        },
        tokens,
        data: {
          incidentId,
          incidentType,
          commenter,
        },
      };

      const response = await admin.messaging().sendEachForMulticast(msg);
      console.log(`✅ Sent ${response.successCount}/${tokens.length} comment
notifications to ${ownerEmail || ownerUid}`);

    } catch (err) {
      console.error("❌ Failed to send comment notification:", err);
    }
  }
);
