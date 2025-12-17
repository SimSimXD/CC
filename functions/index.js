const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// Legacy SOS notification trigger (not used by new queue-based system)
exports.sendSOSNotification = functions.firestore
  .document("SOSAlerts/{sosId}")
  .onCreate(async (snapshot, context) => {
    const sosData = snapshot.data();
    const senderId = sosData.userId;

    console.log("New SOS from (legacy trigger):", senderId);
    // Kept for backward compatibility if you still use the SOSAlerts collection.
    return null;
  });

// New: process pushNotificationsQueue created by the app (SOSService._sendPushNotificationViaCloudFunction)
exports.processPushNotificationsQueue = functions.firestore
  .document("pushNotificationsQueue/{docId}")
  .onCreate(async (snapshot, context) => {
    const data = snapshot.data();
    const tokens = data.tokens || [];
    const title = data.title || "Notification";
    const body = data.body || "";
    const extraData = data.data || {};

    if (!tokens.length) {
      console.log("No tokens in pushNotificationsQueue doc", context.params.docId);
      await snapshot.ref.update({
        status: "no_tokens",
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return null;
    }

    const message = {
      tokens,
      notification: {
        title,
        body,
      },
      data: extraData,
    };

    try {
      const response = await admin.messaging().sendEachForMulticast(message);
      console.log("Push notifications sent:", response.successCount, "success,", response.failureCount, "failed");

      await snapshot.ref.update({
        status: "sent",
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
        successCount: response.successCount,
        failureCount: response.failureCount,
      });
    } catch (error) {
      console.error("Error sending push notifications from queue:", error);
      await snapshot.ref.update({
        status: "error",
        errorMessage: error.message || String(error),
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    return null;
  });
