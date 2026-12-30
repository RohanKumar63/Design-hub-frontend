import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/core/utils/formatters.dart';
import 'package:flaunze/features/designer/notifications/data/api_designer_notification_repository.dart';
import 'package:flaunze/features/designer/notifications/domain/designer_notification.dart';
import 'package:flaunze/features/user/notifications/data/api_user_notification_repository.dart';
import 'package:flaunze/features/user/notifications/domain/user_notification.dart';

void main() {
  tearDown(Session.signOut);

  test('User notifications read /api/me/notifications and mark read', () async {
    final calls = <String>[];
    final client = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        calls.add('${r.method} ${r.url.path}');
        if (r.method == 'GET' && r.url.path == '/api/me/notifications') {
          return http.Response(
            jsonEncode({
              'notifications': [
                {
                  'id': 'n1',
                  'type': 'WELCOME',
                  'title': 'Welcome to Flaunze!',
                  'body': 'Discover curated designers near you.',
                  'isRead': false,
                  'createdAt': '2026-12-03T04:00:00.000Z',
                },
                {
                  'id': 'n2',
                  'type': 'BULK_ANNOUNCEMENT',
                  'title': 'Festive Edit Live',
                  'body': 'Check out new bridal collections.',
                  'isRead': true,
                  'createdAt': '2026-12-02T04:00:00.000Z',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );

    final repo = ApiUserNotificationRepository(client);
    // Signed-out / guest returns empty without hitting server.
    Session.signOut();
    expect(await repo.loadNotifications(), isEmpty);
    expect(calls, isEmpty);

    Session.signIn(
      const SignedInUser(
        id: '14',
        role: UserRole.user,
        fullName: 'Jane',
        email: 'jane@example.com',
        city: 'Mumbai',
      ),
      tokens: const AuthTokens(accessToken: 'tok', refreshToken: 'ref'),
    );

    final list = await repo.loadNotifications();
    expect(list.length, 2);
    expect(list.first.title, 'Welcome to Flaunze!');
    expect(list.first.type, UserNotificationType.system);
    expect(list.first.read, isFalse);

    await repo.markRead('n1');
    await repo.markAllRead();
    expect(calls, [
      'GET /api/me/notifications',
      'PATCH /api/me/notifications/n1/read',
      'PATCH /api/me/notifications/read-all',
    ]);
  });

  test('Designer notifications read /api/designer/notifications and fallback POST',
      () async {
    final calls = <String>[];
    final client = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        calls.add('${r.method} ${r.url.path}');
        if (r.method == 'GET' && r.url.path == '/api/designer/notifications') {
          return http.Response(
            jsonEncode({
              'data': {
                'notifications': [
                  {
                    'id': 'd1',
                    'type': 'admin_broadcast',
                    'title': 'New Feature Update',
                    'message': 'You can now manage price ranges.',
                    'read': false,
                    'createdAt': '2026-12-03T04:00:00.000Z',
                  },
                ],
              },
            }),
            200,
          );
        }
        if (r.method == 'PATCH') {
          return http.Response(jsonEncode({'message': 'Not found'}), 404);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );

    Session.signIn(
      const SignedInUser(
        id: '5',
        role: UserRole.designer,
        fullName: 'Rohan',
        email: 'rohan@gmail.com',
        city: 'Gorakhpur',
        designerId: '5',
      ),
      tokens: const AuthTokens(accessToken: 'tok', refreshToken: 'ref'),
    );

    final repo = ApiDesignerNotificationRepository(client);
    final list = await repo.loadNotifications();
    expect(list.single.title, 'New Feature Update');
    expect(list.single.body, 'You can now manage price ranges.');
    expect(list.single.type, NotificationType.system);

    await repo.markRead('d1');
    await repo.markAllRead();
    expect(calls, [
      'GET /api/designer/notifications',
      'PATCH /api/designer/notifications/d1/read',
      'POST /api/designer/notifications/d1/read',
      'PATCH /api/designer/notifications/read-all',
      'POST /api/designer/notifications/read-all',
    ]);
  });

  test('UTC createdAt and ISO timestamps in body are converted to local time', () {
    const iso = '2026-12-30T19:17:32.205Z';
    final expectedLocal = DateTime.parse(iso).toLocal();
    final designerItems = ApiDesignerNotificationRepository.fromJson({
      'notifications': [
        {
          'id': 's1',
          'type': 'SIGN_IN_ALERT',
          'title': 'New Sign-In Alert',
          'body': 'New sign-in to your Flaunze account from iPhone at $iso.',
          'createdAt': iso,
        },
      ],
    });
    expect(designerItems.single.createdAt.isUtc, isFalse);
    expect(designerItems.single.createdAt, expectedLocal);
    expect(designerItems.single.body, isNot(contains(iso)));

    final userItems = ApiUserNotificationRepository.fromJson({
      'notifications': [
        {
          'id': 's2',
          'type': 'SIGN_IN_ALERT',
          'title': 'New Sign-In Alert',
          'body': 'New sign-in to your Flaunze account from Android at $iso.',
          'createdAt': iso,
        },
      ],
    });
    expect(userItems.single.createdAt.isUtc, isFalse);
    expect(userItems.single.createdAt, expectedLocal);
    expect(userItems.single.body, isNot(contains(iso)));

    final utcSample = DateTime.utc(2026, 12, 30, 19, 17);
    final nowLocal = utcSample.toLocal().add(const Duration(minutes: 5));
    expect(
      Formatters.notificationTime(utcSample, now: nowLocal),
      '5 min ago',
    );
  });
}
