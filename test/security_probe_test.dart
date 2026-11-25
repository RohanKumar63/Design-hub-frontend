// Negative / abuse probes for guest mode ("Skip") and Edit Profile.
// Each test states the SAFE behaviour: a failing test = a confirmed hole.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/session_store.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/core/utils/names.dart';
import 'package:design_hub/features/user/account/data/api_user_account_repository.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';
import 'package:design_hub/features/user/account/domain/user_account.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_edit_profile_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/profile_setup_screen.dart';
import 'package:design_hub/features/user/following/presentation/screens/following_screen.dart';
import 'package:design_hub/features/user/notifications/presentation/screens/user_notifications_screen.dart';
import 'package:design_hub/core/media/media_picker.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

class _Recorder extends MockUserAccountRepository {
  UserDetails? saved;
  @override
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  }) async {
    saved = details;
    return super.saveDetails(details, newAvatar: newAvatar);
  }
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockBackend.resetContent();
    MockUserAccountRepository.reset();
    Services.instance = Services.mock();
    Session.store = MemorySessionStore();
    Session.signOutHooks.clear();
    Session.signOut();
  });
  tearDown(Session.signOut);

  // ---------------------------------------------------------------- GUEST

  testWidgets('P1 Skip while signed in wipes the previous account', (
    tester,
  ) async {
    var cleanupRan = false;
    Session.signOutHooks.add(() async => cleanupRan = true);
    final store = MemorySessionStore();
    Session.store = store;
    Session.signIn(
      MockAccounts.user.user,
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    await _open(tester, AppRoutes.login); // a signed-in user can open Login
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await _settle(tester);
    expect(Session.isGuest, isTrue);
    expect(cleanupRan, isTrue, reason: 'sign-out cleanup never ran');
    expect(
      await store.read(),
      isNull,
      reason: 'previous login still saved: next app start restores it',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  for (final path in [
    '${AppRoutes.following}/',
    '${AppRoutes.userNotifications}/',
  ]) {
    testWidgets('P2 guest cannot open $path (trailing slash)', (tester) async {
      Session.startGuest();
      await _open(tester, path);
      expect(find.byType(FollowingScreen), findsNothing);
      expect(find.byType(UserNotificationsScreen), findsNothing);
    });
  }

  testWidgets('P3 guest cannot open profile setup', (tester) async {
    Session.startGuest();
    await _open(tester, AppRoutes.profileSetup);
    expect(find.byType(ProfileSetupScreen), findsNothing);
  });

  testWidgets('P4 guest cannot report a reel', (tester) async {
    Session.startGuest();
    await _open(tester, AppRoutes.reels);
    await tester.tap(find.byTooltip('More options').first);
    await _settle(tester);
    await tester.tap(find.text('Report reel'));
    await _settle(tester);
    expect(find.text('Thanks. Our team will review this reel.'), findsNothing);
  });

  test('P5 a real account whose id is "guest" is not treated as a guest', () {
    Session.signIn(
      const SignedInUser(
        id: 'guest',
        role: UserRole.user,
        fullName: 'Real Person',
        email: 'real@x.com',
        city: 'Pune',
      ),
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    expect(Session.isGuest, isFalse);
  });

  // --------------------------------------------------------- EDIT PROFILE

  Future<_Recorder> openEdit(WidgetTester tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Session.signIn(MockAccounts.user.user);
    final repo = _Recorder();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: UserEditProfileScreen(repository: repo)),
      ),
    );
    await _settle(tester);
    return repo;
  }

  Future<void> trySave(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField).first, name);
    await tester.pump();
    final save = find.text('Save Changes');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await _settle(tester);
  }

  final badNames = {
    'P6 invisible name (zero-width space)': '​​',
    'P7 email as the name': 'support@designhub.com',
    'P9 right-to-left override spoof': 'Rohan‮gnp.exe',
    'P10 markup in the name': '<script>alert(1)</script>',
    'P11 digits/symbols only': '1234567 !!!',
    'Hindi script (English letters only)': 'रोहन कुमार',
  };
  badNames.forEach((label, name) {
    testWidgets('$label is refused', (tester) async {
      final repo = await openEdit(tester);
      await trySave(tester, name);
      expect(repo.saved, isNull, reason: 'saved as "${repo.saved?.fullName}"');
    });
  });

  testWidgets('P8 a 500-character name is cut to the limit', (tester) async {
    final repo = await openEdit(tester);
    await trySave(tester, 'Ab' * 250);
    expect(repo.saved!.fullName.length, lessThanOrEqualTo(maxNameLength));
  });

  for (final good in ['Rohan Kumar', "D'Souza", 'Anne-Marie']) {
    testWidgets('a real name saves: $good', (tester) async {
      final repo = await openEdit(tester);
      await trySave(tester, good);
      expect(repo.saved?.fullName, good);
    });
  }

  // ------------------------------------------------- API repository rules

  group('API repository', () {
    late List<Map<String, dynamic>> puts;
    late String errorMessage;
    late ApiUserAccountRepository repo;

    setUp(() {
      puts = [];
      errorMessage = '';
      final server = MockClient((r) async {
        if (r.method == 'PUT') {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          if (errorMessage.isNotEmpty) {
            return http.Response(jsonEncode({'message': errorMessage}), 400);
          }
          puts.add(body);
        }
        return http.Response(
          jsonEncode({
            'fullName': 'Jane Doe',
            'email': 'janedoe@gmail.com',
            'profile': {
              'gender': 'FEMALE',
              'location': 'Mumbai',
              'interests': ['ETHNIC_WEAR'],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      repo = ApiUserAccountRepository(
        ApiClient(baseUrl: 'https://api.test', client: server),
      );
    });

    UserDetails details({String email = 'janedoe@gmail.com'}) => UserDetails(
      fullName: 'Jane Doe',
      email: email,
      city: 'Mumbai',
      interests: const {FashionInterest.ethnicWear},
    );

    test('P12 a save never sends an email (it cannot be changed)', () async {
      // Even with no session in memory (the email check is skipped).
      await repo.saveDetails(details(email: 'attacker@evil.com'));
      expect(puts, isNotEmpty);
      expect(puts.every((b) => !b.containsKey('email')), isTrue);
    });

    test('a bad name is refused before it reaches the server', () async {
      Session.signIn(
        const SignedInUser(
          id: 'api-1',
          role: UserRole.user,
          fullName: 'Jane Doe',
          email: 'janedoe@gmail.com',
          city: '',
        ),
        tokens: const AuthTokens(accessToken: 't', refreshToken: 'r'),
      );
      await expectLater(
        repo.saveDetails(
          UserDetails(
            fullName: '<b>x</b>',
            email: 'janedoe@gmail.com',
            city: 'Mumbai',
            interests: const {FashionInterest.ethnicWear},
          ),
        ),
        throwsA(isA<AccountException>()),
      );
      expect(puts, isEmpty);
    });

    test(
      'P13 an unrelated "interest" error is not shown as "pick one"',
      () async {
        Session.signIn(
          const SignedInUser(
            id: 'api-1',
            role: UserRole.user,
            fullName: 'Jane Doe',
            email: 'janedoe@gmail.com',
            city: '',
          ),
          tokens: const AuthTokens(accessToken: 't', refreshToken: 'r'),
        );
        errorMessage = 'Invalid interest code: BRIDAL';
        Object? error;
        try {
          await repo.saveDetails(details());
        } catch (e) {
          error = e;
        }
        expect(
          (error as AccountException).message,
          isNot(interestsNeededMessage),
          reason: 'user already picked interests: the sheet re-opens forever',
        );
      },
    );
  });
}
