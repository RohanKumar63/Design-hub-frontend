import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/features/auth/data/api_auth_repository.dart';
import 'package:flaunze/features/auth/domain/auth_repository.dart';
import 'package:flaunze/features/designer/account/data/api_account_settings_repository.dart';
import 'package:flaunze/features/designer/account/domain/account_settings.dart'
    as designer_account;
import 'package:flaunze/features/designer/auth/data/api_designer_auth_repository.dart';
import 'package:flaunze/features/designer/auth/domain/designer_auth_repository.dart';
import 'package:flaunze/features/user/account/data/api_user_account_repository.dart';
import 'package:flaunze/features/user/account/domain/user_account.dart'
    as user_account;

/// A fake Flaunze server that answers like the README describes.
class _Server {
  final calls = <http.Request>[];
  var access = 'access-1';
  var refresh = 'refresh-1';
  var refreshAllowed = true;
  var meCalls = 0;
  var designerStatus = 'PENDING';
  var refusePhone = false;

  /// Fields the register route refuses, with [refuseMessage].
  var refusedFields = <String>{};
  var refuseMessage = 'Only designer signup fields are allowed';

  http.Response _json(Object body, int status, {String? cookie}) =>
      http.Response(
        jsonEncode(body),
        status,
        headers: {
          'content-type': 'application/json',
          'set-cookie': ?(cookie == null
              ? null
              : 'refreshToken=$cookie; Path=/api/auth; HttpOnly'),
        },
      );

  late final client = MockClient((r) async {
    calls.add(r);
    final body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body);
    switch ('${r.method} ${r.url.path}') {
      case 'POST /api/auth/login':
        if (body['password'] != 'Password123!') {
          return _json({'message': 'Invalid email or password'}, 401);
        }
        return _json(
          {
            'accessToken': access,
            'user': {
              'id': 14,
              'fullName': 'Jane Doe',
              'email': 'janedoe@gmail.com',
              'role': 'USER',
            },
          },
          200,
          cookie: refresh,
        );
      case 'POST /api/auth/designer/login':
        return _json({
          'message': designerStatus == 'PENDING'
              ? 'Your designer application is currently under review.'
              : 'Your designer account is $designerStatus.',
          'approvalStatus': designerStatus,
        }, 403);
      case 'GET /api/profile':
        return _json({
          'profile': {'location': 'Mumbai'},
        }, 200);
      case 'POST /api/auth/designer/register'
          when refusePhone && (body as Map).containsKey('phoneNumber'):
        return _json({'message': '"phoneNumber" is not allowed'}, 400);
      case 'POST /api/auth/designer/register'
          when (body as Map).keys.any(refusedFields.contains):
        return _json({'message': refuseMessage}, 400);
      case 'POST /api/auth/register':
      case 'POST /api/auth/designer/register':
        return _json({
          'email': 'janedoe@gmail.com',
          'expiresInMinutes': 10,
          'registrationToken': 'reg-1',
        }, 202);
      case 'POST /api/auth/verify-email':
        if (body['otp'] != '123456' || body['registrationToken'] != 'reg-1') {
          return _json({'message': 'Invalid verification code'}, 400);
        }
        return _json({'message': 'ok'}, 201);
      case 'POST /api/auth/forgot-password/verify-otp':
        if (body['otp'] != '123456') {
          return _json({'message': 'Invalid or expired OTP'}, 400);
        }
        return _json({'message': 'OTP verified'}, 200);
      case 'POST /api/auth/refresh':
        if (!refreshAllowed || r.headers['Cookie'] != 'refreshToken=$refresh') {
          return _json({'message': 'Missing or invalid refresh token'}, 401);
        }
        access = 'access-2';
        refresh = 'refresh-2';
        return _json({'accessToken': access}, 200, cookie: refresh);
      case 'GET /api/auth/me':
        meCalls++;
        if (r.headers['Authorization'] != 'Bearer $access') {
          return _json({'message': 'expired'}, 401);
        }
        return _json({
          'user': {
            'id': 14,
            'fullName': 'Jane D',
            'email': 'janedoe@gmail.com',
            'role': 'USER',
          },
        }, 200);
    }
    return _json({'message': 'Not found'}, 404);
  });
}

void main() {
  late _Server server;
  late ApiClient api;
  late ApiAuthRepository auth;

  setUp(() {
    server = _Server();
    api = ApiClient(baseUrl: 'https://api.test/', client: server.client);
    auth = ApiAuthRepository(api);
  });
  tearDown(Session.signOut);

  test('login keeps the access token and the refresh cookie', () async {
    final user = await auth.login(
      email: 'janedoe@gmail.com',
      password: 'Password123!',
      role: UserRole.user,
    );
    Session.signIn(user); // what the login screen does
    expect(user.id, '14');
    expect(user.city, 'Mumbai');
    expect(Session.accessToken, 'access-1');
    expect(Session.refreshToken, 'refresh-1');
    expect(server.calls.first.headers['ngrok-skip-browser-warning'], 'true');
  });

  test('the server message is shown for a wrong password', () async {
    expect(
      () => auth.login(
        email: 'janedoe@gmail.com',
        password: 'nope',
        role: UserRole.user,
      ),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          'Invalid email or password',
        ),
      ),
    );
  });

  test('a pending designer gets the review message', () async {
    expect(
      () => auth.login(
        email: 'a@gmail.com',
        password: 'Password123!',
        role: UserRole.designer,
      ),
      throwsA(
        isA<AccountUnderReviewException>().having(
          (e) => e.message,
          'message',
          contains('under review'),
        ),
      ),
    );
  });

  test('rejected / suspended designers stay on the login form', () async {
    for (final status in ['REJECTED', 'SUSPENDED']) {
      server.designerStatus = status;
      await expectLater(
        auth.login(
          email: 'a@gmail.com',
          password: 'Password123!',
          role: UserRole.designer,
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e is AccountUnderReviewException, 'review', false)
              .having((e) => e.message, 'message', contains(status)),
        ),
      );
    }
  });

  test(
    'designer sign-up never sends the phone (the server refuses it)',
    () async {
      server.refusePhone = true;
      final designer = ApiDesignerAuthRepository(api, auth);
      final challenge = await designer.register(
        const DesignerRegistration(
          fullName: 'Rohit Verma',
          email: 'rohitcouture@gmail.com',
          mobile: '9876543210',
          password: 'DesignPassword123!',
          brandName: 'Rohit Verma Couture',
          category: 'Bridal Wear',
          gstNumber: '27ABCDE1234F1Z5',
          address: 'Mumbai',
          location: 'Bandra West, Mumbai, Maharashtra 400050, India',
        ),
      );
      expect(challenge, isNotNull);
      // One request: nothing had to be retried.
      expect(
        server.calls.where((c) => c.url.path.endsWith('/register')),
        hasLength(1),
      );
      final sent = jsonDecode(server.calls.last.body) as Map;
      expect(sent.containsKey('phoneNumber'), isFalse);
    },
  );

  test('designer sign-up: "Only designer signup fields are allowed" retries '
      'without the newest fields, one group at a time', () async {
    const form = DesignerRegistration(
      fullName: 'Rohit Verma',
      email: 'rohitcouture@gmail.com',
      mobile: '6391415866',
      password: 'Rk@12345',
      brandName: 'test',
      category: 'Saree',
      gstNumber: '27AAACH7409R1Z1',
      address: 'test',
      location: 'Noida, Uttar Pradesh 201301, India',
      latitude: 28.57,
      longitude: 77.32,
    );
    final designer = ApiDesignerAuthRepository(api, auth);

    // A server on the old code: no location fields yet.
    server.refusedFields = {'latitude', 'longitude', 'location'};
    expect(await designer.register(form), isNotNull);
    var sent = jsonDecode(server.calls.last.body) as Map;
    expect(sent.keys, isNot(contains('location')));
    expect(sent.keys, isNot(contains('latitude')));
    expect(sent['confirmPassword'], 'Rk@12345');
    expect(sent['address'], 'test');

    // Only the pin refused: the place name still goes.
    server.refusedFields = {'latitude', 'longitude'};
    expect(await designer.register(form), isNotNull);
    sent = jsonDecode(server.calls.last.body) as Map;
    expect(sent['location'], 'Noida, Uttar Pradesh 201301, India');

    // An even older server: no confirmPassword either.
    server.refusedFields = {
      'location',
      'latitude',
      'longitude',
      'confirmPassword',
    };
    expect(await designer.register(form), isNotNull);
    sent = jsonDecode(server.calls.last.body) as Map;
    expect(sent.keys, isNot(contains('confirmPassword')));
    expect(sent['category'], 'Saree');

    // Any other refusal is shown, not retried.
    server.refusedFields = {'category'};
    server.refuseMessage = 'Choose a valid category';
    final before = server.calls.length;
    await expectLater(designer.register(form), throwsA(isA<AuthException>()));
    expect(server.calls.length, before + 1);
  });

  test('an expired token is refreshed once and the call retried', () async {
    Session.signIn(
      await auth.login(
        email: 'janedoe@gmail.com',
        password: 'Password123!',
        role: UserRole.user,
      ),
    );
    server.access = 'access-rotated'; // the old token no longer works
    final json = await api.get('/api/auth/me');
    expect(json['user']['fullName'], 'Jane D');
    expect(Session.accessToken, 'access-2');
    expect(Session.refreshToken, 'refresh-2');
  });

  test('a refused refresh signs out', () async {
    Session.signIn(
      await auth.login(
        email: 'janedoe@gmail.com',
        password: 'Password123!',
        role: UserRole.user,
      ),
    );
    server
      ..access = 'other'
      ..refreshAllowed = false;
    await expectLater(api.get('/api/auth/me'), throwsA(isA<ApiException>()));
    expect(Session.isSignedIn, isFalse);
  });

  test('sign-up: code verified, then signed in', () async {
    final challenge = await auth.registerUser(
      fullName: 'Jane Doe',
      email: 'jane.doe@gmail.com',
      password: 'Password123!',
    );
    expect(challenge.email, 'janedoe@gmail.com');
    await expectLater(
      auth.verifySignupOtp(email: challenge.email, otp: '000000'),
      throwsA(isA<OtpException>()),
    );
    final user = await auth.verifySignupOtp(
      email: challenge.email,
      otp: '123456',
    );
    expect(user.fullName, 'Jane Doe');
  });

  test('designer sign-up returns the email-code step', () async {
    final designer = ApiDesignerAuthRepository(api, auth);
    final challenge = await designer.register(
      const DesignerRegistration(
        fullName: 'Rohit Verma',
        email: 'rohitcouture@gmail.com',
        mobile: '9876543210',
        password: 'DesignPassword123!',
        brandName: 'Rohit Verma Couture',
        category: 'Bridal Wear',
        gstNumber: '27ABCDE1234F1Z5',
        address: 'Shop 14, Linking Road',
        location: 'Bandra West, Mumbai, Maharashtra 400050, India',
        latitude: 19.0596,
        longitude: 72.8295,
      ),
    );
    expect(challenge!.role, UserRole.designer);
    final sent = jsonDecode(server.calls.last.body) as Map;
    expect(sent['businessName'], 'Rohit Verma Couture');
    expect(sent['confirmPassword'], 'DesignPassword123!');
    expect(sent.containsKey('phoneNumber'), isFalse);
    // Registration v2 (2026-11-14): typed address + GPS place name + pin.
    expect(sent['address'], 'Shop 14, Linking Road');
    expect(sent['location'], 'Bandra West, Mumbai, Maharashtra 400050, India');
    expect(sent['latitude'], 19.0596);
    expect(sent['longitude'], 72.8295);
    await designer.verifyEmail(email: challenge.email, otp: '123456');
  });

  test('account deletion handles 401 invalid password, 429, and 200 OK for customer and designer', () async {
    final calls = <http.Request>[];
    final deleteServer = MockClient((r) async {
      calls.add(r);
      if (r.url.path == '/api/auth/delete-account') {
        expect(r.method, 'POST');
        expect(r.headers['Authorization'], 'Bearer access-1');
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        if (body['password'] == 'wrong') {
          return http.Response(
            jsonEncode({'message': 'Invalid password'}),
            401,
          );
        }
        if (body['password'] == 'ratelimit') {
          return http.Response(
            jsonEncode({'message': 'Too many requests. Please try again later.'}),
            429,
          );
        }
        return http.Response(
          jsonEncode({
            'message':
                'Your account has been scheduled for permanent deletion in 3 days and you have been logged out.',
            'gracePeriodDays': 3,
          }),
          200,
        );
      }
      if (r.url.path == '/api/auth/login') {
        return http.Response(
          jsonEncode({
            'accessToken': 'access-2',
            'deletionCancelled': true,
            'user': {
              'id': 14,
              'fullName': 'Jane Doe',
              'email': 'janedoe@gmail.com',
              'role': 'USER',
            },
          }),
          200,
        );
      }
      if (r.url.path == '/api/profile') {
        return http.Response(jsonEncode({'profile': {'location': 'Mumbai'}}), 200);
      }
      return http.Response('{}', 404);
    });
    final deleteApi = ApiClient(baseUrl: 'https://api.test', client: deleteServer);
    Session.signIn(
      const SignedInUser(
        id: '14',
        role: UserRole.user,
        fullName: 'Jane Doe',
        email: 'janedoe@gmail.com',
        city: 'Mumbai',
      ),
      tokens: const AuthTokens(accessToken: 'access-1', refreshToken: ''),
    );

    final userRepo = ApiUserAccountRepository(deleteApi);
    final designerRepo = ApiAccountSettingsRepository(deleteApi);

    // 401 "Invalid password" should NOT trigger refresh/signOut, and keeps session signed in.
    await expectLater(
      userRepo.deleteAccount(password: 'wrong'),
      throwsA(
        isA<user_account.AccountException>().having(
          (e) => e.message,
          'message',
          'Invalid password',
        ),
      ),
    );
    expect(Session.isSignedIn, isTrue);
    expect(calls.where((c) => c.url.path == '/api/auth/refresh'), isEmpty);

    // 429 Too Many Requests surfaces rate-limit message.
    await expectLater(
      designerRepo.deleteAccount(password: 'ratelimit'),
      throwsA(
        isA<designer_account.AccountException>().having(
          (e) => e.message,
          'message',
          'Too many requests. Please try again later.',
        ),
      ),
    );

    // 200 OK returns the backend message for both customer and designer.
    final userMsg = await userRepo.deleteAccount(password: 'CorrectPass@1');
    expect(userMsg, contains('scheduled for permanent deletion in 3 days'));
    final designerMsg = await designerRepo.deleteAccount(password: 'CorrectPass@1');
    expect(designerMsg, contains('scheduled for permanent deletion in 3 days'));

    // Re-login within 3 days detects deletionCancelled: true.
    final deleteAuth = ApiAuthRepository(deleteApi);
    final relogged = await deleteAuth.login(
      email: 'janedoe@gmail.com',
      password: 'CorrectPass@1',
      role: UserRole.user,
    );
    expect(relogged.deletionCancelled, isTrue);
  });

  test('verifyOtp validates OTP against /api/auth/forgot-password/verify-otp',
      () async {
    await expectLater(
      auth.verifyOtp(email: 'janedoe@gmail.com', otp: '000000'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          'Invalid or expired OTP',
        ),
      ),
    );
    await expectLater(
      auth.verifyOtp(email: 'janedoe@gmail.com', otp: '123456'),
      completes,
    );

    // 404 compatibility fallback when server only checks OTP in resetPassword.
    final legacyAuth = ApiAuthRepository(
      ApiClient(
        baseUrl: 'https://api.test/',
        client: MockClient((_) async => http.Response('{"message":"Not found"}', 404)),
      ),
    );
    await expectLater(
      legacyAuth.verifyOtp(email: 'janedoe@gmail.com', otp: '111111'),
      completes,
    );
  });
}
