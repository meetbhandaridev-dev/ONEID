import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:googleapis_auth/auth_io.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase if not already initialized
  await Firebase.initializeApp();
  debugPrint('Handling a background message: ${message.messageId}');
}

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // 1. Request Push Notification permissions (Android 13+ and iOS)
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('User granted push notification permission');
    } else {
      debugPrint('User declined or has not accepted push notification permission');
    }

    // 2. Setup Firebase Background Handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 3. Initialize Local Notifications Plugin
    const AndroidInitializationSettings androidInitSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const DarwinInitializationSettings iosInitSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidInitSettings,
      iOS: iosInitSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        debugPrint('Notification clicked with payload: ${details.payload}');
      },
    );

    // 4. Create high importance channel for Android heads-up notifications
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important notifications.',
      importance: Importance.max,
      playSound: true,
    );

    await _localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

    // 5. Handle Foreground Messages (FCM does not show banners automatically in foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Got a message whilst in the foreground!');
      debugPrint('Message data: ${message.data}');

      if (message.notification != null) {
        debugPrint('Message also contained a notification: ${message.notification?.title}');
        _showLocalNotification(message, channel);
      }
    });

    // 6. Get FCM Token and register in Firestore (for testing/realtime alerts)
    try {
      final token = await _fcm.getToken();
      debugPrint("FCM Registration Token: $token");
      if (token != null) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'fcmToken': token,
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint("Failed to get or save FCM token: $e");
    }

    // 7. Listen for auth state changes to update the FCM token in Firestore when user logs in
    FirebaseAuth.instance.authStateChanges().listen((User? user) async {
      if (user != null) {
        try {
          final token = await _fcm.getToken();
          if (token != null) {
            await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
              'fcmToken': token,
            }, SetOptions(merge: true));
            debugPrint("FCM token updated in Firestore for logged-in user: ${user.uid}");
          }
        } catch (e) {
          debugPrint("Failed to update FCM token on auth change: $e");
        }
      }
    });

    _initialized = true;
  }

  void _showLocalNotification(RemoteMessage message, AndroidNotificationChannel channel) {
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null) {
      _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: android?.smallIcon ?? '@mipmap/launcher_icon',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data.toString(),
      );
    }
  }

  /// Sends a push notification directly using FCM V1 API with local service account credentials.
  /// WARNING: Bundling service-account.json in the client app is a critical security risk.
  /// For production, notifications should be sent via a secure server environment or Firebase Cloud Functions.
  Future<void> sendPushNotification({
    required String token,
    required String title,
    required String body,
  }) async {
    try {
      // 1. Load the service account JSON from assets if available
      String jsonString;
      try {
        jsonString = await rootBundle.loadString('assets/service-account.json');
      } catch (e) {
        debugPrint("[SECURITY WARNING] service-account.json not found in assets. Skipping client-side FCM V1 call. "
            "To send real push notifications, trigger them via a secure backend/Cloud Function.");
        return;
      }
      final Map<String, dynamic> credentials = json.decode(jsonString);

      // 2. Define the Firebase Messaging scope
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

      // 3. Obtain an authenticated client
      final client = await clientViaServiceAccount(
        ServiceAccountCredentials.fromJson(credentials),
        scopes,
      );

      final projectId = credentials['project_id'];

      // 4. Send the post request to the FCM v1 endpoint
      final response = await client.post(
        Uri.parse('https://fcm.googleapis.com/v1/projects/$projectId/messages:send'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': {
            'token': token,
            'notification': {
              'title': title,
              'body': body,
            },
            'data': {
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              'status': 'done',
            },
            'android': {
              'priority': 'high',
              'notification': {
                'channel_id': 'high_importance_channel',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              },
            },
            'apns': {
              'payload': {
                'aps': {
                  'category': 'FLUTTER_NOTIFICATION_CLICK',
                },
              },
            },
          }
        }),
      );

      client.close();

      if (response.statusCode == 200) {
        debugPrint("FCM V1 notification sent successfully.");
      } else {
        debugPrint("Failed to send FCM V1 notification: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error sending FCM V1 notification: $e");
    }
  }

  /// Displays an immediate local notification warning about an expiring document
  Future<void> showExpiryAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'expiry_alerts_channel',
            'Document Expiry Alerts',
            channelDescription: 'Alerts when a document is expiring soon',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint("Failed to show local expiry alert: $e");
    }
  }
}
