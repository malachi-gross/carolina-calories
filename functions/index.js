const functions = require("firebase-functions");
const admin = require("firebase-admin");
const {format} = require("date-fns");

admin.initializeApp();

exports.sendDailyLogReminder = functions.pubsub
    .schedule("every day 18:00") // Runs daily at 6 PM UTC (adjust if needed)
    .timeZone("America/New_York") // Set your timezone
    .onRun(async (context) => {
      const db = admin.firestore();
      const messaging = admin.messaging();
      const todayDate = format(new Date(), "yyyy-MM-dd");

      try {
        const usersSnapshot = await db.collection("users").get();
        const notificationPromises = [];

        usersSnapshot.forEach(async (userDoc) => {
          const userId = userDoc.id;
          const logDocRef = db.collection("users")
              .doc(userId)
              .collection("logs")
              .doc(todayDate);
          const logDoc = await logDocRef.get();

          let shouldSendNotification = false;
          if (!logDoc.exists || logDoc.data().totalCalories === 0) {
            shouldSendNotification = true;
          }

          if (shouldSendNotification) {
            console.log(`Sending notification to user ${userId}`);
            const payload = {
              notification: {
                title: "Don't forget to log your calories!",
                body: "You haven't logged anything yet today. Stay on track!",
              },
              token: userDoc.data().fcmToken,
            };

            notificationPromises.push(messaging.send(payload).catch((error) => {
              console.error(`Error sending to ${userId}: `, error);
            }));
          }
        });

        await Promise.all(notificationPromises);
        console.log("Daily log reminders sent successfully!");
      } catch (error) {
        console.error("Error sending notifications: ", error);
      }
    });
