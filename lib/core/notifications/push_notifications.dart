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
import '../session/session_store.dart';
import '../session/user_role.dart';
import '../state/data_refresh.dart';

const _channelId = 'flaunze_notifications';
const _channelName = 'Flaunze Notifications';
const _channelDesc =
    'Welcome messages, account updates, and announcements from Flaunze.';

const _androidChannel = AndroidNotificationChannel(
  _channelId,
  _channelName,
  description: _channelDesc,
  importance: Importance.max,
);

const _notificationDetails = NotificationDetails(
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
);

/// Top-level background handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    // Data-only messages have no OS notification payload, so display them
    // locally when title/body are provided in `data`.
    if (message.notification == null) {
      final (title, body) = PushNotifications._extractText(message);
      if (title.isNotEmpty || body.isNotEmpty) {
        final local = FlutterLocalNotificationsPlugin();
        await local.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        );
        await local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(_androidChannel);
        await local.show(
          id: message.hashCode & 0x7fffffff,
          title: title.isEmpty ? 'Flaunze' : title,
          body: body,
          notificationDetails: _notificationDetails,
          payload: jsonEncode(message.data),
        );
      }
    }
  } catch (e) {
    debugPrint('PushNotifications: background handler error ($e)');
  }
}

/// Manages OS notification permission prompts, FCM token syncing with the
/// Flaunze backend, foreground heads-up pop-up banners, and notification taps.
class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();

  static const _deviceTokenPath = '/api/me/device-token';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _firebaseReady = false;
  bool _permissionAsked = false;
  bool _appMounted = false;
  String? _lastSentToken;
  Future<void>? _syncing;
  Map<String, dynamic>? _pendingLaunchData;

  Future<void> init() async {
    if (_initialized || isFlutterTest || kIsWeb) return;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
      debugPrint('PushNotifications: Firebase initialized');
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
      _pendingLaunchData = Map<String, dynamic>.from(initial.data);
    } else {
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _pendingLaunchData = _decodePayload(
          launch?.notificationResponse?.payload,
        );
      }
    }

    Session.changes.addListener(_onSessionChange);
    if (Session.isSignedIn && !Session.isGuest) {
      unawaited(requestPermissionAndSync());
    }
  }

  /// Called once [MaterialApp.router] has mounted its first frame so any
  /// notification that launched the app from a terminated state navigates
  /// cleanly instead of running before `runApp`.
  void handlePendingLaunchNavigation() {
    _appMounted = true;
    final data = _pendingLaunchData;
    if (data == null || !Session.isSignedIn) return;
    _pendingLaunchData = null;
    _navigateFromData(data);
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
        final data = _decodePayload(details.payload);
        if (data != null) {
          _navigateFromData(data);
        } else {
          _openNotificationsPage();
        }
      },
    );

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_androidChannel);
  }

  void _onSessionChange() {
    if (!_firebaseReady) return;
    if (Session.isSignedIn && !Session.isGuest) {
      unawaited(requestPermissionAndSync());
      if (_appMounted && _pendingLaunchData != null) {
        handlePendingLaunchNavigation();
      }
    }
  }

  /// Retries FCM token sync when returning to foreground if an earlier attempt
  /// failed (offline, delayed APNs token, or permission enabled in Settings).
  Future<void> syncIfNeeded() {
    if (!_firebaseReady || !Session.isSignedIn || Session.isGuest) {
      return Future.value();
    }
    return requestPermissionAndSync();
  }

  /// Requests OS notification permission (triggers the mobile pop-up dialog
  /// once per session) and sends the FCM device token to the backend.
  Future<void> requestPermissionAndSync() {
    if (!_firebaseReady) return Future.value();
    return _syncing ??= _requestPermissionAndSyncImpl().whenComplete(() {
      _syncing = null;
    });
  }

  Future<void> _requestPermissionAndSyncImpl() async {
    try {
      if (!_permissionAsked) {
        _permissionAsked = true;
        final settings = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        debugPrint(
          'PushNotifications: permission=${settings.authorizationStatus.name}',
        );
        await _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }
      final token = await _fetchFcmToken();
      if (token == null || token.isEmpty) {
        debugPrint('PushNotifications: FCM token not ready yet');
        return;
      }
      await _syncTokenToServer(token);
    } catch (e) {
      // Never block sign-in or home if permissions/FCM fail on a device.
      debugPrint('PushNotifications: permission/token setup failed ($e)');
    }
  }

  Future<String?> _fetchFcmToken() async {
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      // On iOS, APNs registration can finish shortly after requestPermission().
      for (var attempt = 0; attempt < 5; attempt++) {
        final apns = await FirebaseMessaging.instance.getAPNSToken();
        if (apns != null && apns.isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
    }
    return FirebaseMessaging.instance.getToken();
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
      debugPrint('PushNotifications: device token synced');
    } on ApiException catch (e) {
      // Ignore 404 silently until backend deploys POST /api/me/device-token.
      if (e.status != 404) {
        debugPrint(
          'PushNotifications: token sync failed (${e.status}: ${e.message})',
        );
      }
    } catch (e) {
      debugPrint('PushNotifications: token sync error ($e)');
    }
  }

  /// Called on logout before tokens are cleared so the server stops pushing
  /// to this device for the signed-out account.
  Future<void> unregisterToken([AuthTokens? tokens]) async {
    var token = _lastSentToken;
    _lastSentToken = null;
    if (ApiConfig.useMockData) return;
    if ((token == null || token.isEmpty) && _firebaseReady) {
      try {
        token = await FirebaseMessaging.instance.getToken();
      } catch (_) {}
    }
    if (token == null || token.isEmpty) return;
    try {
      await Services.apiClient.delete(
        '$_deviceTokenPath?token=${Uri.encodeQueryComponent(token)}',
        token: tokens?.accessToken,
      );
      debugPrint('PushNotifications: device token unregistered');
    } catch (e) {
      debugPrint('PushNotifications: token unregister failed ($e)');
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    final (title, body) = _extractText(message);
    if (title.isEmpty && body.isEmpty) return;

    // Refresh the active role's in-app notification badge & feed content.
    if (Session.isSignedIn && !Session.isGuest) {
      if (Session.role == UserRole.designer) {
        unawaited(Services.instance.designerNotifications.refresh());
      } else {
        unawaited(Services.instance.userNotifications.refresh());
      }
    }
    DataRefresh.instance.trigger();

    if (!shouldShowForegroundLocalBanner(message)) return;

    unawaited(
      _local
          .show(
            id: message.hashCode & 0x7fffffff,
            title: title.isEmpty ? 'Flaunze' : title,
            body: body,
            notificationDetails: _notificationDetails,
            payload: jsonEncode(message.data),
          )
          .catchError((Object e) {
            debugPrint('PushNotifications: foreground banner failed ($e)');
          }),
    );
  }

  /// Whether [_local.show] should present a foreground banner for [message].
  ///
  /// On Apple platforms, `setForegroundNotificationPresentationOptions` already
  /// displays messages that carry a `notification` payload, so calling
  /// `_local.show` as well causes a duplicate push notification on iOS/macOS.
  @visibleForTesting
  static bool shouldShowForegroundLocalBanner(
    RemoteMessage message, {
    TargetPlatform? platform,
  }) {
    final target = platform ?? defaultTargetPlatform;
    final isApple =
        target == TargetPlatform.iOS || target == TargetPlatform.macOS;
    if (isApple && message.notification != null) {
      return false;
    }
    return true;
  }

  static (String, String) _extractText(RemoteMessage message) {
    final n = message.notification;
    final title = (n?.title ?? '${message.data['title'] ?? ''}').trim();
    final body =
        (n?.body ?? '${message.data['body'] ?? message.data['message'] ?? ''}')
            .trim();
    return (title, body);
  }

  static Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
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
