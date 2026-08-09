const admin = require("firebase-admin");
const express = require("express");

// Initialize Firebase Admin SDK
// Render can load credentials from environment variables or a service account JSON file.
// In Render Dashboard, set an environment variable named SERVICE_ACCOUNT_JSON with the content of your Firebase service-account.json.
if (process.env.SERVICE_ACCOUNT_JSON) {
  try {
    const serviceAccount = JSON.parse(process.env.SERVICE_ACCOUNT_JSON);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount)
    });
    console.log("Firebase Admin successfully initialized via SERVICE_ACCOUNT_JSON.");
  } catch (err) {
    console.error("Error parsing SERVICE_ACCOUNT_JSON env variable:", err);
    admin.initializeApp();
  }
} else {
  // Local fallback (looks for GOOGLE_APPLICATION_CREDENTIALS or reads default project keys if logged in)
  console.warn("SERVICE_ACCOUNT_JSON not found. Initializing with default app credentials...");
  admin.initializeApp();
}

const db = admin.firestore();
const app = express();
app.use(express.json());

const PORT = process.env.PORT || 3000;

// Health Check Endpoint
app.get("/", (req, res) => {
  res.send("ONEID Notification Server is running 24/7 on Render!");
});

// Live Firestore Realtime Listener for invitations
console.log("Starting real-time listener for invitations collection...");
db.collection("invitations").onSnapshot((snapshot) => {
  snapshot.docChanges().forEach(async (change) => {
    // Only send notification when a new invitation is created/added
    if (change.type === "added") {
      const inviteData = change.doc.data();
      const inviteId = change.doc.id;
      
      const toPhone = inviteData.toPhone;
      const fromName = inviteData.fromName || "A family member";
      const relation = inviteData.relation || "Member";

      if (!toPhone) {
        console.log(`[Invitation ${inviteId}] No recipient phone number specified.`);
        return;
      }

      try {
        // Find the recipient user doc by phone number
        const usersRef = db.collection("users");
        const querySnapshot = await usersRef
          .where("phoneNumber", "==", toPhone)
          .limit(1)
          .get();

        if (querySnapshot.empty) {
          console.log(`[Invitation ${inviteId}] No user registered with phone number ${toPhone}. Remaining pending.`);
          return;
        }

        const recipientDoc = querySnapshot.docs[0];
        const recipientData = recipientDoc.data();
        const fcmToken = recipientData.fcmToken;

        if (!fcmToken) {
          console.log(`[Invitation ${inviteId}] User found for ${toPhone} but has no registered fcmToken.`);
          return;
        }

        // Construct and send push notification via FCM V1
        const message = {
          notification: {
            title: "ONEID - Family Ring Request",
            body: `${fromName} wants to link their vault with you as: ${relation}.`,
          },
          data: {
            click_action: "FLUTTER_NOTIFICATION_CLICK",
            type: "family_request",
            inviteId: inviteId,
          },
          token: fcmToken,
        };

        const response = await admin.messaging().send(message);
        console.log(`[Invitation ${inviteId}] Push notification successfully sent to ${toPhone}:`, response);
      } catch (error) {
        console.error(`[Invitation ${inviteId}] Error sending push notification:`, error);
      }
    }
  });
}, (error) => {
  console.error("Firestore listener encountered an error:", error);
});

// Start the server
app.listen(PORT, () => {
  console.log(`ONEID Express server listening on port ${PORT}`);
});
