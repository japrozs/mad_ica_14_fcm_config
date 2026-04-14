import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Holds the latest message so the UI can react to it.
class FCMMessage {
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final String state; // 'foreground' | 'background' | 'terminated'

  const FCMMessage({
    required this.title,
    required this.body,
    required this.data,
    required this.state,
  });
}

/// Central FCM service. Call [FCMService.init] once from main().
class FCMService {
  FCMService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Stream that the UI listens to for new messages
  static final StreamController<FCMMessage> _messageController =
      StreamController<FCMMessage>.broadcast();

  static Stream<FCMMessage> get messageStream => _messageController.stream;

  // Local notifications plugin (shows heads-up banners in foreground)
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'fcm_high_importance_channel',
    'High Importance Notifications',
    description: 'Used for FCM push notifications.',
    importance: Importance.high,
  );

  /// Call once from [main] before [runApp].
  static Future<void> init(
    Future<void> Function(RemoteMessage) backgroundHandler,
  ) async {
    // 1. Register background handler
    FirebaseMessaging.onBackgroundMessage(backgroundHandler);

    // 2. Request permission (iOS / Android 13+)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('[FCM] Permission status: ${settings.authorizationStatus}');

    // 3. Set up local notifications for foreground banner display
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(initSettings);

    // 4. Print the FCM registration token (copy from console for testing)
    final token = await _messaging.getToken();
    print('[FCM] Device token: $token');

    // 5. Wire up handlers for all three app states
    _handleForeground();
    _handleBackground();
    await _handleTerminated();
  }

  // ─── Foreground ────────────────────────────────────────────────────────────
  // Called while the app is open and in the foreground.
  static void _handleForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('[FCM] Foreground message: ${message.messageId}');

      // Show a local notification banner (FCM suppresses it in foreground)
      final notification = message.notification;
      if (notification != null) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );
      }

      _messageController.add(
        FCMMessage(
          title: notification?.title ?? '(no title)',
          body: notification?.body ?? '(no body)',
          data: message.data,
          state: 'foreground',
        ),
      );
    });
  }

  // ─── Background ────────────────────────────────────────────────────────────
  // Called when the user taps a notification and the app was in the background.
  static void _handleBackground() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('[FCM] Opened from background: ${message.messageId}');
      _messageController.add(
        FCMMessage(
          title: message.notification?.title ?? '(no title)',
          body: message.notification?.body ?? '(no body)',
          data: message.data,
          state: 'background',
        ),
      );
    });
  }

  // ─── Terminated ────────────────────────────────────────────────────────────
  // Called when the app was fully closed and the user tapped the notification.
  static Future<void> _handleTerminated() async {
    final RemoteMessage? initial = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initial != null) {
      print('[FCM] Launched from terminated: ${initial.messageId}');
      _messageController.add(
        FCMMessage(
          title: initial.notification?.title ?? '(no title)',
          body: initial.notification?.body ?? '(no body)',
          data: initial.data,
          state: 'terminated',
        ),
      );
    }
  }

  /// Expose the token for display in the UI
  static Future<String?> getToken() => _messaging.getToken();
}
