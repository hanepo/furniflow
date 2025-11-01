import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Request notification permissions
  Future<bool> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('User granted permission');
        return true;
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        debugPrint('User granted provisional permission');
        return true;
      } else {
        debugPrint('User declined or has not accepted permission');
        return false;
      }
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      return false;
    }
  }

  // Get FCM token
  Future<String?> getToken() async {
    try {
      final token = await _messaging.getToken();
      debugPrint('FCM Token: $token');
      return token;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  // Save FCM token to user document
  Future<void> saveTokenToDatabase(String userId) async {
    try {
      final token = await getToken();
      if (token != null) {
        await _db.collection('users').doc(userId).update({
          'fcmToken': token,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        });
        debugPrint('Token saved to database');
      }
    } catch (e) {
      debugPrint('Error saving token to database: $e');
    }
  }

  // Initialize push notifications
  Future<void> initialize(String userId) async {
    // Request permission
    final hasPermission = await requestPermission();
    if (!hasPermission) return;

    // Save token to database
    await saveTokenToDatabase(userId);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Got a message whilst in the foreground!');
      debugPrint('Message data: ${message.data}');

      if (message.notification != null) {
        debugPrint(
            'Message also contained a notification: ${message.notification}');
      }
    });

    // Handle background messages
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('A new onMessageOpenedApp event was published!');
      debugPrint('Message data: ${message.data}');
      // Handle navigation based on notification data
    });

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      _db.collection('users').doc(userId).update({
        'fcmToken': newToken,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('Token refreshed: $newToken');
    });
  }

  // Update notification preferences
  Future<void> updateNotificationPreference(String userId, bool enabled) async {
    try {
      await _db.collection('users').doc(userId).update({
        'notificationsEnabled': enabled,
      });

      if (enabled) {
        await saveTokenToDatabase(userId);
      } else {
        // Optionally delete token from database
        await _db.collection('users').doc(userId).update({
          'fcmToken': FieldValue.delete(),
        });
      }
    } catch (e) {
      debugPrint('Error updating notification preference: $e');
      rethrow;
    }
  }

  // Check if notifications are enabled for user
  Future<bool> areNotificationsEnabled(String userId) async {
    try {
      final doc = await _db.collection('users').doc(userId).get();
      return doc.data()?['notificationsEnabled'] ?? false;
    } catch (e) {
      debugPrint('Error checking notification preference: $e');
      return false;
    }
  }
}

// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling a background message: ${message.messageId}');
}
