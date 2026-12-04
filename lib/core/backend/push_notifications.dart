import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/notification_preference.dart';
import 'package:searching_for_pets/core/router/app_router.dart';
import 'package:searching_for_pets/features/chat/presentation/chat_location.dart';
import 'package:searching_for_pets/firebase_options.dart';

const _api = ApiClient();
final _localNotifications = FlutterLocalNotificationsPlugin();
var _firebaseReady = false;
var _localReady = false;
var _listening = false;
String? _pendingLocation;

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await ensureFirebase();
}

Future<bool> ensureFirebase() async {
  if (_firebaseReady) return true;
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  final options = DefaultFirebaseOptions.android;
  if (options.apiKey.contains('ВСТАВЬТЕ') || options.projectId.contains('ВСТАВЬТЕ')) {
    return false;
  }
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
    _firebaseReady = true;
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    return true;
  } on Object catch (error, stackTrace) {
    debugPrint('Уведомления недоступны: $error\n$stackTrace');
    return false;
  }
}

class PushNotifications {
  static Future<void> attach() async {
    await pushSettings.load();
    PushSettings.onChanged = sync;
    if (!await ensureFirebase()) return;
    if (_listening) return;
    _listening = true;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _prepareLocalNotifications();
    FirebaseMessaging.onMessage.listen(_showForeground);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      openData(message.data);
    });
    // HTTP v1 принимает регистрационный токен устройства, не installation id.
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      if (!pushSettings.enabled || ApiSession.token == null) return;
      await _post(token, true);
    });
  }

  static Future<void> openInitialMessage() async {
    if (await ensureFirebase()) {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null) {
        openData(message.data);
      } else {
        await _openLocalLaunch();
      }
    }
    final pending = _pendingLocation;
    if (pending == null) return;
    _pendingLocation = null;
    appRouter.push(pending);
  }

  static Future<void> sync(bool enabled) async {
    try {
      await writeNotificationPreference(enabled);
      pushSettings.apply(enabled);
      if (ApiSession.token == null || !await ensureFirebase()) return;
      await _prepareLocalNotifications();
      if (enabled) {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      await _post(token ?? '', enabled);
      if (enabled && (token == null || token.isEmpty)) {
        debugPrint('FCM-токен не получен');
      }
    } on Object catch (error, stackTrace) {
      debugPrint('Токен уведомлений не сохранён: $error\n$stackTrace');
    }
  }

  static Future<void> unregister() async {
    try {
      if (ApiSession.token != null) {
        await _api.send('DELETE', '/users/fcm-token');
      }
    } on Object catch (error) {
      debugPrint('Токен уведомлений не удалён на сервере: $error');
    }
    try {
      if (await ensureFirebase()) {
        // ignore: deprecated_member_use
        await FirebaseMessaging.instance.deleteToken();
      }
    } on Object catch (error) {
      debugPrint('Локальный FCM-токен не удалён: $error');
    }
  }

  static Future<void> _post(String token, bool enabled) async {
    await _api.send(
      'POST',
      '/users/fcm-token',
      body: {'token': token, 'enabled': enabled},
    );
  }
}

Future<void> _openLocalLaunch() async {
  await _prepareLocalNotifications();
  final launch = await _localNotifications.getNotificationAppLaunchDetails();
  final payload = launch?.notificationResponse?.payload;
  if (launch?.didNotificationLaunchApp != true || payload == null || payload.isEmpty) {
    return;
  }
  final decoded = jsonDecode(payload);
  if (decoded is Map) openData(Map<String, dynamic>.from(decoded));
}

Future<void> _prepareLocalNotifications() async {
  if (_localReady) return;
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await _localNotifications.initialize(
    const InitializationSettings(android: android),
    onDidReceiveNotificationResponse: (response) {
      final payload = response.payload;
      if (payload == null || payload.isEmpty) return;
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        openData(Map<String, dynamic>.from(decoded));
      }
    },
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(
        const AndroidNotificationChannel(
          'chats',
          'Сообщения',
          description: 'Новые сообщения и отклики на объявления',
          importance: Importance.high,
        ),
      );
  _localReady = true;
}

Future<void> _showForeground(RemoteMessage message) async {
  if (!pushSettings.enabled) return;
  final title = message.notification?.title ?? '';
  final body = message.notification?.body ?? '';
  if (title.isEmpty && body.isEmpty) return;
  await _prepareLocalNotifications();
  await _localNotifications.show(
    message.hashCode,
    title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'chats',
        'Сообщения',
        channelDescription: 'Новые сообщения и отклики на объявления',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    payload: jsonEncode(message.data),
  );
}

void openData(Map<String, dynamic> data) {
  final announcementId = data['announcementId']?.toString() ?? '';
  if (announcementId.isEmpty) return;
  final location = chatLocation(
    announcementId: announcementId,
    authorId: data['authorId']?.toString() ?? '',
    authorName: data['authorName']?.toString() ?? '',
    title: data['announcementTitle']?.toString() ?? '',
    participantId: data['participantId']?.toString(),
  );
  try {
    appRouter.push(location);
  } on Object {
    _pendingLocation = location;
  }
}
