import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/core/media/media_picker.dart';
import 'package:flaunze/core/media/memory_images.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/core/utils/names.dart';
import 'package:flaunze/features/user/account/data/api_user_account_repository.dart';
import 'package:flaunze/features/user/account/domain/user_account.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Map<String, dynamic>> puts;
  late Map<String, dynamic> profile;
  late ApiUserAccountRepository repo;
  late bool rejectName;
  late String serverName;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    puts = [];
    rejectName = false;
    serverName = 'Jane Doe';
    profile = {
      'gender': 'FEMALE',
      'location': 'Mumbai',
      'interests': ['ETHNIC_WEAR', 'BRIDAL_WEAR'],
    };
    final server = MockClient((r) async {
      expect(r.headers['Authorization'], 'Bearer token-1');
      if (r.method == 'PUT') {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        if (rejectName && body.containsKey('fullName')) {
          return http.Response(
            jsonEncode({'message': '"fullName" is not allowed'}),
            400,
          );
        }
        if (body['location'] == 'x') {
          return http.Response(
            jsonEncode({'message': 'Location is invalid'}),
            400,
          );
        }
        // Like the live server (2026-11-16): 1–6 interests on every save.
        if (body['interests'] is! List || (body['interests'] as List).isEmpty) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'message': 'Select 1–6 distinct valid fashion interests',
              }),
            ),
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        puts.add(body);
        if (body['fullName'] case final String n) serverName = n;
        profile = {...profile, ...body}..remove('fullName');
      }
      return http.Response(
        jsonEncode({
          'fullName': serverName,
          'email': 'janedoe@gmail.com',
          'profile': profile,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    repo = ApiUserAccountRepository(
      ApiClient(baseUrl: 'https://api.test', client: server),
    );
    Session.signIn(
      const SignedInUser(
        id: 'api-14',
        role: UserRole.user,
        fullName: 'Jane Doe',
        email: 'janedoe@gmail.com',
        city: '',
      ),
      tokens: const AuthTokens(accessToken: 'token-1', refreshToken: 'r'),
    );
  });
  tearDown(Session.signOut);

  test('Profile Setup sends gender, city and interests', () async {
    await repo.saveSetup(
      gender: Gender.male,
      city: 'Jaipur',
      interests: {FashionInterest.westernWear, FashionInterest.customDesign},
    );
    expect(puts.single, {
      'gender': 'MALE',
      'location': 'Jaipur',
      'interests': ['WESTERN_WEAR', 'CUSTOM_DESIGN'],
    });
    expect(Session.city, 'Jaipur');
  });

  test('Edit Profile reads the server and keeps the interests', () async {
    final details = await repo.loadDetails();
    expect(details.gender, Gender.female);
    expect(details.city, 'Mumbai');
    expect(details.interests, {
      FashionInterest.ethnicWear,
      FashionInterest.bridalWear,
    });
    await repo.saveDetails(
      UserDetails(
        fullName: details.fullName,
        email: details.email,
        city: 'Pune',
        gender: Gender.preferNot,
        interests: details.interests,
      ),
    );
    expect(puts.single, {
      'gender': 'PREFER_NOT_TO_SAY',
      'location': 'Pune',
      'interests': ['ETHNIC_WEAR', 'BRIDAL_WEAR'],
    });
  });

  test('a new name is saved on the server and shown at once', () async {
    final details = await repo.loadDetails();
    await repo.saveDetails(
      UserDetails(
        fullName: 'Jane Rao',
        email: details.email,
        city: 'Mumbai',
        interests: details.interests,
      ),
    );
    expect(puts.single['fullName'], 'Jane Rao');
    expect(serverName, 'Jane Rao');
    expect(Session.fullName, 'Jane Rao');
  });

  test('the email cannot be changed', () {
    expect(
      () => repo.saveDetails(
        const UserDetails(
          fullName: 'Jane Doe',
          email: 'someone@gmail.com',
          city: 'Pune',
        ),
      ),
      throwsA(
        isA<AccountException>().having(
          (e) => e.message,
          'message',
          'Your email cannot be changed.',
        ),
      ),
    );
  });

  test('a server without fullName: the rest saves, name kept here', () async {
    rejectName = true;
    final details = await repo.loadDetails();
    await repo.saveDetails(
      UserDetails(
        fullName: 'Jane Rao',
        email: details.email,
        city: 'Pune',
        interests: details.interests,
      ),
    );
    expect(puts.single.containsKey('fullName'), isFalse);
    expect(puts.single['location'], 'Pune');
    expect(Session.fullName, 'Jane Rao');
    expect((await repo.loadDetails()).fullName, 'Jane Rao');
  });

  test('server returning "Only gender, interests and location can be updated" keeps new name locally', () async {
    final server = MockClient((r) async {
      if (r.method == 'PUT') {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        if (body.containsKey('fullName')) {
          return http.Response(
            jsonEncode({
              'message': 'Only gender, interests and location can be updated',
            }),
            400,
          );
        }
        puts.add(body);
      }
      return http.Response(
        jsonEncode({
          'fullName': 'rohan Kumar',
          'email': 'rohan@gmail.com',
          'profile': profile,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final customRepo = ApiUserAccountRepository(
      ApiClient(baseUrl: 'https://api.test', client: server),
    );
    Session.signIn(
      const SignedInUser(
        id: 'api-15',
        role: UserRole.user,
        fullName: 'rohan Kumar',
        email: 'rohan@gmail.com',
        city: '',
      ),
      tokens: const AuthTokens(accessToken: 'token-1', refreshToken: 'r'),
    );
    final details = await customRepo.loadDetails();
    await customRepo.saveDetails(
      UserDetails(
        fullName: 'Rohan Sharma',
        email: details.email,
        city: 'Delhi',
        gender: Gender.male,
        interests: details.interests,
      ),
    );
    expect(puts.single.containsKey('fullName'), isFalse);
    expect(puts.single['location'], 'Delhi');
    expect(Session.fullName, 'Rohan Sharma');
    expect((await customRepo.loadDetails()).fullName, 'Rohan Sharma');
  });

  test('a name stored as the email counts as no name', () async {
    serverName = 'janedoe@gmail.com';
    expect(realName('janedoe@gmail.com', 'janedoe@gmail.com'), '');
    expect(realName('other@gmail.com', 'janedoe@gmail.com'), '');
    expect(realName('  Jane  ', 'janedoe@gmail.com'), 'Jane');
    Session.update(fullName: '');
    expect((await repo.loadDetails()).fullName, '');
  });

  test('server errors show their message', () {
    expect(
      () => repo.saveSetup(city: 'x', interests: const {}),
      throwsA(
        isA<AccountException>().having(
          (e) => e.message,
          'message',
          'Location is invalid',
        ),
      ),
    );
  });

  group('skipped interests at setup', () {
    setUp(() => profile = {'location': 'Gorakhpur'});

    test('setup without interests still goes on', () async {
      await repo.saveSetup(
        gender: Gender.male,
        city: 'Gorakhpur',
        interests: const {},
      );
      expect(puts, isEmpty); // refused by the server, kept on the phone
    });

    test('Edit Profile without interests: a clear message', () async {
      final details = await repo.loadDetails();
      expect(details.interests, isEmpty);
      expect(
        () => repo.saveDetails(
          UserDetails(
            fullName: details.fullName,
            email: details.email,
            city: 'Gorakhpur',
            gender: Gender.male,
          ),
        ),
        throwsA(
          isA<AccountException>().having(
            (e) => e.message,
            'message',
            interestsNeededMessage,
          ),
        ),
      );
    });

    test('Edit Profile with interests picked: saved', () async {
      final details = await repo.loadDetails();
      await repo.saveDetails(
        UserDetails(
          fullName: details.fullName,
          email: details.email,
          city: 'Gorakhpur',
          gender: Gender.male,
          interests: const {FashionInterest.ethnicWear},
        ),
      );
      expect(puts.single, {
        'gender': 'MALE',
        'location': 'Gorakhpur',
        'interests': ['ETHNIC_WEAR'],
      });
    });

    test('saved customer avatar photo persists locally across restarts', () async {
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
      );
      final details = await repo.loadDetails();
      await repo.saveDetails(
        UserDetails(
          fullName: details.fullName,
          email: details.email,
          city: 'Gorakhpur',
          gender: Gender.male,
          interests: const {FashionInterest.ethnicWear},
        ),
        newAvatar: PickedImage(name: 'avatar.png', bytes: png),
      );
      expect(MemoryImages.get(Session.avatarUrl!), isNotNull);

      // Simulate cold start before MemoryImages has anything in RAM.
      Session.update(avatarUrl: '');
      expect(Session.avatarUrl, isEmpty);
      await ApiUserAccountRepository.restoreLocalAvatar();
      expect(Session.avatarUrl, startsWith(MemoryImages.scheme));
      expect(MemoryImages.get(Session.avatarUrl!), equals(png));
    });
  });
}
