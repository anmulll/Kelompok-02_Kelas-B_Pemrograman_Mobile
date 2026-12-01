import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_bootstrap.dart';

/// Handler pesan FCM saat aplikasi berada di background / terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FirebaseBootstrap.ensureInitialized();
  debugPrint(
    'FCM background message: ${message.messageId} | ${message.notification?.title}',
  );
}

/// Layanan Push Notification CourtMate:
/// 1. Terhubung ke Firebase Cloud Messaging (FCM — gratis di Spark Plan) untuk
///    menerima push notification dari Firebase Console / server.
/// 2. Menampilkan notifikasi pop-up sistem Android (*heads-up notification*)
///    secara real-time untuk event booking, pembatalan, dan undangan bermain.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const String _channelId = 'courtmate_high_importance';
  static const String _channelName = 'Notifikasi CourtMate';
  static const String _channelDescription =
      'Notifikasi konfirmasi pembayaran DOKU, pembatalan, dan undangan bermain.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  String? _fcmToken;
  int _nextNotificationId = 1000;
  StreamSubscription<RemoteMessage>? _foregroundSub;

  bool get isInitialized => _isInitialized;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (_isInitialized || kIsWeb) return;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _localNotifications.initialize(
        settings: const InitializationSettings(android: androidInit),
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
        ),
      );
      await androidPlugin?.requestNotificationsPermission();

      _isInitialized = true;

      if (FirebaseBootstrap.isInitialized) {
        await _initializeFcm();
      }
    } catch (error) {
      debugPrint('PushNotificationService init info: $error');
    }
  }

  Future<void> _initializeFcm() async {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // ignore: deprecated_member_use
      _fcmToken = await messaging.getToken();
      if (_fcmToken != null && _fcmToken!.isNotEmpty) {
        debugPrint('PushNotificationService FCM Token: $_fcmToken');
      }

      _foregroundSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        final title =
            message.notification?.title ??
            (message.data['title'] as String?) ??
            'CourtMate';
        final body =
            message.notification?.body ??
            (message.data['body'] as String?) ??
            'Ada pembaruan baru pada reservasi Anda.';
        showLocalNotification(title: title, body: body);
      });
    } catch (error) {
      debugPrint('PushNotificationService FCM info: $error');
    }
  }

  /// Menampilkan pop-up notifikasi pada status bar Android.
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized || kIsWeb) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      );
      await _localNotifications.show(
        id: _nextNotificationId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (error) {
      debugPrint('PushNotificationService show info: $error');
    }
  }

  Future<void> dispose() async {
    await _foregroundSub?.cancel();
  }
}
