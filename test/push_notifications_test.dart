import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaunze/core/notifications/push_notifications.dart';

void main() {
  group('PushNotifications.shouldShowForegroundLocalBanner', () {
    const withNotification = RemoteMessage(
      notification: RemoteNotification(
        title: 'Booking confirmed',
        body: 'Your appointment is confirmed.',
      ),
      data: {'title': 'Booking confirmed', 'body': 'Your appointment is confirmed.'},
    );

    const dataOnly = RemoteMessage(
      data: {'title': 'Booking confirmed', 'body': 'Your appointment is confirmed.'},
    );

    test('skips local banner on iOS when OS notification payload exists', () {
      expect(
        PushNotifications.shouldShowForegroundLocalBanner(
          withNotification,
          platform: TargetPlatform.iOS,
        ),
        isFalse,
      );
    });

    test('skips local banner on macOS when OS notification payload exists', () {
      expect(
        PushNotifications.shouldShowForegroundLocalBanner(
          withNotification,
          platform: TargetPlatform.macOS,
        ),
        isFalse,
      );
    });

    test('shows local banner on iOS for data-only messages', () {
      expect(
        PushNotifications.shouldShowForegroundLocalBanner(
          dataOnly,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
    });

    test('shows local banner on Android for both payload types', () {
      expect(
        PushNotifications.shouldShowForegroundLocalBanner(
          withNotification,
          platform: TargetPlatform.android,
        ),
        isTrue,
      );
      expect(
        PushNotifications.shouldShowForegroundLocalBanner(
          dataOnly,
          platform: TargetPlatform.android,
        ),
        isTrue,
      );
    });
  });
}
