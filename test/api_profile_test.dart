import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/session_store.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/user/account/data/api_user_account_repository.dart';
import 'package:design_hub/features/user/account/domain/user_account.dart';

void main() {
  late List<Map<String, dynamic>> puts;
  late Map<String, dynamic> profile;
  late ApiUserAccountRepository repo;

  setUp(() {
    puts = [];
    profile = {
      'gender': 'FEMALE',
      'location': 'Mumbai',
      'interests': ['ETHNIC_WEAR', 'BRIDAL_WEAR'],
    };
    final server = MockClient((r) async {
      expect(r.headers['Authorization'], 'Bearer token-1');
      if (r.method == 'PUT') {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        if (body['location'] == 'x') {
          return http.Response(
            jsonEncode({'message': 'Location is invalid'}),
            400,
          );
        }
        puts.add(body);
        profile = {...profile, ...body};
      }
      return http.Response(
        jsonEncode({
          'fullName': 'Jane Doe',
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
    await repo.saveDetails(
      UserDetails(
        fullName: details.fullName,
        email: details.email,
        city: 'Pune',
        gender: Gender.preferNot,
      ),
    );
    expect(puts.single, {
      'gender': 'PREFER_NOT_TO_SAY',
      'location': 'Pune',
      'interests': ['ETHNIC_WEAR', 'BRIDAL_WEAR'],
    });
  });

  test('name changes are refused; server errors show their message', () {
    expect(
      () => repo.saveDetails(
        const UserDetails(
          fullName: 'Someone Else',
          email: 'janedoe@gmail.com',
          city: 'Pune',
        ),
      ),
      throwsA(isA<AccountException>()),
    );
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
}
