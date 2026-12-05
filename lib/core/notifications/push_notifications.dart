import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../app/di/services.dart';
import '../../app/router/app_router.dart';
import '../../app/router/app_routes.dart';
import '../config/api_config.dart';
import '../config/is_flutter_test_stub.dart'
    if (dart.library.io) '../config/is_flutter_test_io.dart';
import '../network/api_client.dart';
import '../session/session.dart';
import '../session/user_role.dart';
import '../state/data_refresh.dart';

/// Top-level background handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Missing Firebase config on this build: ignore safely.
  }
}

/// Manages OS notification permission prompts, FCM token syncing with the
/// Flaunze backend, foreground heads-up pop-up banners, and notification taps.
class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();

  static const _channelId = 'flaunze_notifications';
  static const _channelName = 'Flaunze Notifications';
  static const _channelDesc =
      'Welcome messages, account updates, and announcements from Flaunze.';
  static const _deviceTokenPath = '/api/me/device-token';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _firebaseReady = false;
  bool _permissionAsked = false;
  String? _lastSentToken;

  Future<void> init() async {
    if (_initialized || isFlutterTest || kIsWeb) return;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      // App still runs normally if google-services.json / GoogleService-Info.plist
      // has not been added yet.
      debugPrint('PushNotifications: Firebase not configured yet ($e)');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _initLocalNotifications();
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);
    FirebaseMessaging.instance.onTokenRefresh.listen(_syncTokenToServer);

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      _onMessageOpened(initial);
    }

    Session.changes.addListener(_onSessionChange);
    if (Session.isSignedIn && !Session.isGuest) {
      unawaited(requestPermissionAndSync());
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload == null || payload.isEmpty) {
          _openNotificationsPage();
          return;
        }
        try {
          final data = jsonDecode(payload);
          if (data is Map<String, dynamic>) {
            _navigateFromData(data);
            return;
          }
        } catch (_) {}
        _openNotificationsPage();
      },
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  void _onSessionChange() {
    if (!_firebaseReady) return;
    if (Session.isSignedIn && !Session.isGuest) {
      unawaited(requestPermissionAndSync());
    }
  }

  /// Requests OS notification permission (triggers the mobile pop-up dialog
  /// once per session) and sends the FCM device token to the backend.
  Future<void> requestPermissionAndSync() async {
    if (!_firebaseReady) return;
    try {
      if (!_permissionAsked) {
        _permissionAsked = true;
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        await _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _syncTokenToServer(token);
      }
    } catch (_) {
      // Never block sign-in or home if permissions/FCM fail on a device.
    }
  }

  Future<void> _syncTokenToServer(String token) async {
    if (ApiConfig.useMockData ||
        !Session.isSignedIn ||
        Session.isGuest ||
        token == _lastSentToken) {
      return;
    }
    try {
      await Services.apiClient.post(
        _deviceTokenPath,
        body: {
          'token': token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        },
      );
      _lastSentToken = token;
    } on ApiException catch (e) {
      // Ignore 404 silently until backend deploys POST /api/me/device-token.
      if (e.status != 404) {
        debugPrint('PushNotifications: token sync failed (${e.message})');
      }
    } catch (_) {}
  }

  /// Called on logout before tokens are cleared so the server stops pushing
  /// to this device for the signed-out account.
  Future<void> unregisterToken() async {
    final token = _lastSentToken;
    _lastSentToken = null;
    if (token == null || ApiConfig.useMockData) return;
    try {
      await Services.apiClient.delete(
        '$_deviceTokenPath?token=${Uri.encodeQueryComponent(token)}',
      );
    } catch (_) {}
  }

  void _onForegroundMessage(RemoteMessage message) {
    final n = message.notification;
    final title = (n?.title ?? '${message.data['title'] ?? ''}').trim();
    final body = (n?.body ?? '${message.data['body'] ?? message.data['message'] ?? ''}').trim();
    if (title.isEmpty && body.isEmpty) return;

    // Refresh in-app notification badge & home/feed content right away.
    unawaited(Services.instance.userNotifications.refresh());
    unawaited(Services.instance.designerNotifications.refresh());
    DataRefresh.instance.trigger();

    _local.show(
      id: message.hashCode,
      title: title.isEmpty ? 'Flaunze' : title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _onMessageOpened(RemoteMessage message) {
    _navigateFromData(message.data);
  }

  void _navigateFromData(Map<String, dynamic> data) {
    if (!Session.isSignedIn) return;
    final designerId = '${data['designerId'] ?? ''}'.trim();
    if (Session.role != UserRole.designer && designerId.isNotEmpty) {
      appRouter.push(AppRoutes.designerProfile(designerId));
      return;
    }
    _openNotificationsPage();
  }

  void _openNotificationsPage() {
    if (!Session.isSignedIn) return;
    if (Session.role == UserRole.designer) {
      appRouter.go(AppRoutes.designerNotifications);
    } else {
      appRouter.push(AppRoutes.userNotifications);
    }
  }
}
