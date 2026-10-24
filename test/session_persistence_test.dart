import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/router/auth_guard.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/session_store.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/auth/data/mock_auth_repository.dart';

const _tokens = AuthTokens(accessToken: 'acc-1', refreshToken: 'ref-1');

/// Simulates closing and reopening the app: memory is gone, storage stays.
Future<SignedInUser?> _reopen() async {
  final store = Session.store;
  Session.store = MemorySessionStore(); // drop memory without clearing
  Session.signOut();
  Session.store = store;
  return Session.restore();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('stays signed in until logout', () {
    setUp(() {
      Session.store = MemorySessionStore();
      Session.signOutHooks.clear();
      Session.signOut();
    });

    test('a login survives a restart, tokens included', () async {
      Session.signIn(MockAccounts.user.user, tokens: _tokens);
      await Future<void>.delayed(Duration.zero);
      final back = await _reopen();
      expect(back?.email, MockAccounts.user.email);
      expect(Session.isSignedIn, isTrue);
      expect(Session.accessToken, 'acc-1');
      expect(Session.refreshToken, 'ref-1');
    });

    test('profile changes are saved too', () async {
      Session.signIn(MockAccounts.user.user);
      Session.update(city: 'Mumbai');
      await Future<void>.delayed(Duration.zero);
      expect((await _reopen())?.city, 'Mumbai');
    });

    test('logout wipes the saved login and runs the clean-up hooks', () async {
      var cleaned = 0;
      Session.signOutHooks.add(() async => cleaned++);
      Session.signIn(MockAccounts.user.user, tokens: _tokens);
      await Future<void>.delayed(Duration.zero);
      Session.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(cleaned, 1);
      expect(Session.accessToken, isNull);
      expect(await Session.store.read(), isNull);
      expect(await Session.restore(), isNull);
    });

    test('a saved login skips Welcome and opens that side\'s home', () {
      Session.signIn(MockAccounts.user.user);
      expect(authRedirect(AppRoutes.welcome), AppRoutes.home);
      Session.signIn(MockAccounts.designer.user);
      expect(authRedirect(AppRoutes.welcome), AppRoutes.designerHome);
      Session.signOut();
      expect(authRedirect(AppRoutes.welcome), isNull);
    });

    test('the server can refuse a saved login (mock keeps it)', () async {
      const auth = MockAuthRepository();
      final fresh = await auth.resumeSession(MockAccounts.designer.user);
      expect(fresh?.role, UserRole.designer);
    });
  });

  group('what is written to the phone', () {
    test('profile only: no position, no password', () {
      final json = signedInUserToJson(
        MockAccounts.user.user.copyWith(latitude: 12.9, longitude: 77.6),
      );
      expect(json.containsKey('latitude'), isFalse);
      expect(json.containsKey('longitude'), isFalse);
      expect(
        json.keys.any((k) => k.toLowerCase().contains('password')),
        isFalse,
      );
      final back = signedInUserFromJson(json);
      expect(back.email, MockAccounts.user.email);
      expect(back.latitude, isNull);
    });

    test('secure store round-trips and is wiped after a reinstall', () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({
        // Left in the iOS Keychain by an earlier install.
        'session.user':
            '{"id":"old","role":"user","fullName":"Old",'
            '"email":"old@x.test","city":"Pune"}',
      });
      final store = SecureSessionStore(keychainOutlivesUninstall: true);
      // Fresh install: the old login is not reused.
      expect(await store.read(), isNull);

      await store.write(
        StoredSession(user: MockAccounts.user.user, tokens: _tokens),
      );
      final again = await SecureSessionStore(keychainOutlivesUninstall: true)
          .read();
      expect(again?.user.email, MockAccounts.user.email);
      expect(again?.tokens?.refreshToken, 'ref-1');

      await store.clear();
      expect(
        await SecureSessionStore(keychainOutlivesUninstall: true).read(),
        isNull,
      );
    });
  });
}
