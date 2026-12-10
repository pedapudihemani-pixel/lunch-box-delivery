import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../features/notifications/data/partner_notifications_repository.dart';
import '../network/session_store.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class IncomingPartnerPush {
  const IncomingPartnerPush({
    required this.title,
    required this.body,
    this.type = 'order_update',
    this.orderId,
    this.status,
  });

  final String title;
  final String body;
  final String type;
  final String? orderId;
  final String? status;
}

class FcmNotificationService {
  FcmNotificationService._();
  static final FcmNotificationService instance = FcmNotificationService._();

  static const AndroidNotificationChannel _alertsChannel =
      AndroidNotificationChannel(
    'lunchbox_alerts_v2',
    'Lunch Box Vizag Partner Alerts',
    description:
        'Real-time delivery assignments, OTP updates, payouts, and customer chats.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<IncomingPartnerPush> _alertController =
      StreamController<IncomingPartnerPush>.broadcast();
  final PartnerNotificationsRepository _notifRepo =
      PartnerNotificationsRepository();

  Stream<IncomingPartnerPush> get alertsStream => _alertController.stream;

  bool _initialized = false;
  bool _localReady = false;
  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  Future<void> _ensureLocalReady() async {
    if (_localReady) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _localNotifications.initialize(initSettings);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_alertsChannel);
      await androidPlugin?.requestNotificationsPermission();
      _localReady = true;
    } catch (e) {
      debugPrint('Partner local notifications init error: $e');
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _ensureLocalReady();

    try {

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      _fcmToken = await messaging.getToken().timeout(const Duration(seconds: 5));
      if (_fcmToken != null && _fcmToken!.isNotEmpty) {
        await SessionStore.instance.saveFcmToken(_fcmToken!);
        if (SessionStore.instance.hasSession) {
          unawaited(_syncTokenWithBackend(_fcmToken!));
        }
      }

      messaging.onTokenRefresh.listen((token) {
        _fcmToken = token;
        unawaited(SessionStore.instance.saveFcmToken(token));
        if (SessionStore.instance.hasSession) {
          unawaited(_syncTokenWithBackend(token));
        }
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Lunch Box Vizag Partner';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        final type = message.data['type']?.toString() ?? 'order_update';
        final orderId = message.data['orderId']?.toString();
        final status = message.data['status']?.toString();

        if (title.isNotEmpty || body.isNotEmpty) {
          unawaited(showLocalNotification(title: title, body: body));
          _alertController.add(
            IncomingPartnerPush(
              title: title,
              body: body,
              type: type,
              orderId: orderId,
              status: status,
            ),
          );
        }
      });
    } catch (e) {
      debugPrint('Partner FCM init fallback: $e');
    }
  }

  /// Registers the current FCM token with the NestJS backend (`POST /partner/fcm-token`).
  Future<void> registerCurrentToken() async {
    try {
      String? token = _fcmToken;
      if (token == null || token.isEmpty) {
        token = await FirebaseMessaging.instance
            .getToken()
            .timeout(const Duration(seconds: 5));
        _fcmToken = token;
      }
      if (token != null && token.isNotEmpty) {
        await SessionStore.instance.saveFcmToken(token);
        await _syncTokenWithBackend(token);
      }
    } catch (_) {}
  }

  Future<void> _syncTokenWithBackend(String token) async {
    try {
      await _notifRepo.registerFcmToken(token);
    } catch (_) {}
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _ensureLocalReady();
      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _alertsChannel.id,
            _alertsChannel.name,
            channelDescription: _alertsChannel.description,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
            ticker: title,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Partner showLocalNotification error: $e');
    }
  }
}
