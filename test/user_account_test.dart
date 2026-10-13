import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/constants/app_icons.dart';
import 'package:design_hub/core/location/device_location.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/domain/discovery_models.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/utils/contact_launcher.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';
import 'package:design_hub/features/user/account/domain/user_account.dart';
import 'package:design_hub/features/user/account/presentation/screens/location_preferences_screen.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_account_settings_screen.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_edit_profile_screen.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_help_screen.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_notification_settings_screen.dart';
import 'package:design_hub/features/user/account/presentation/widgets/account_widgets.dart';
import 'package:design_hub/features/user/profile/data/mock_profile_repository.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _Picker implements MediaPicker {
  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'me.png', bytes: _png),
  ];

  @override
  Future<PickedVideo?> pickVideo() async => null;
}

class _Launcher implements ContactLauncher {
  String? called;
  String? mailed;

  @override
  Future<bool> call(String phone) async {
    called = phone;
    return true;
  }

  @override
  Future<bool> email(String address, {String? subject}) async {
    mailed = address;
    return true;
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: screen),
    ),
  );
  await _settle(tester);
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// The switch of a settings row, by its name.
Finder _switch(String label) =>
    find.byWidgetPredicate((w) => w is AccountSwitch && w.label == label);

const _repo = MockUserAccountRepository();
final _me = MockAccounts.user;

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockUserAccountRepository.reset();
    Services.instance = Services.mock();
    signInFor(AppRoutes.profile);
    // Clipboard is a platform call; answer it in tests.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  group('account data', () {
    test('details come from the signed-in account', () async {
      final d = await _repo.loadDetails();
      expect(d.fullName, _me.user.fullName);
      expect(d.email, _me.email);
      expect(d.completion, 1);
    });

    test('saving details updates what the whole app shows', () async {
      final d = await _repo.loadDetails();
      await _repo.saveDetails(
        UserDetails(
          fullName: 'Rohan K',
          email: d.email,
          city: 'Mumbai',
          phone: d.phone,
        ),
      );
      expect(Session.firstName, 'Rohan');
      expect(Session.fullName, 'Rohan K');
      expect(Session.city, 'Mumbai');
      // Date of birth and gender were cleared → the profile is less full.
      final profile = await const MockProfileRepository().loadProfile();
      expect(profile.fullName, 'Rohan K');
      expect(profile.isComplete, isFalse);
    });

    test('an email used by another account is refused', () {
      expect(
        _repo.saveDetails(
          UserDetails(
            fullName: 'X',
            email: MockAccounts.designer.email,
            city: 'Bangalore',
          ),
        ),
        throwsA(isA<AccountException>()),
      );
    });

    test('addresses: one default, deleting it promotes the next', () async {
      var list = await _repo.saveAddress(
        kind: AddressKind.other,
        address: '5 Park Street, Kolkata 700016',
        makeDefault: true,
      );
      expect(list.length, 3);
      expect(list.where((a) => a.isDefault).single.kind, AddressKind.other);

      list = await _repo.deleteAddress(list.last.id);
      expect(list.where((a) => a.isDefault).single.kind, AddressKind.home);
    });

    test('current location sets the city used for nearby designers', () async {
      Session.update(city: 'Mumbai');
      final off = await _repo.setLocationEnabled(enabled: false);
      expect(off.enabled, isFalse);
      final on = await _repo.useCurrentLocation();
      expect(on.enabled, isTrue);
      expect(Session.city, on.city);
    });

    test(
      'nearby designers and distances follow where the customer is',
      () async {
        const discovery = MockDiscoveryRepository();
        Future<List<DesignerSummary>> nearby() async =>
            (await discovery.loadHomeFeed(city: Session.city)).nearbyDesigners;

        // Located by the (fake) phone: studios in range, closest first.
        await _repo.useCurrentLocation();
        final here = await nearby();
        expect(here, isNotEmpty);
        expect(
          here.every((d) => d.distanceKm <= MockBackend.nearbyRadiusKm),
          isTrue,
        );
        final distances = [for (final d in here) d.distanceKm];
        expect(distances, [...distances]..sort());

        // The phone moves to Mumbai: only Mumbai studios are near now.
        const inMumbai = MockUserAccountRepository(
          device: FakeDeviceLocation(
            place: DevicePlace(
              latitude: 19.076,
              longitude: 72.8777,
              address: 'Fort, Mumbai, Maharashtra 400001',
              city: 'Mumbai',
              country: 'India',
            ),
          ),
        );
        await inMumbai.useCurrentLocation();
        final there = await nearby();
        expect(there, isNotEmpty);
        expect(there.every((d) => d.city.contains('Mumbai')), isTrue);
        expect(there.map((d) => d.id), isNot(contains(here.first.id)));

        // Location off, city chosen by hand: measured from that city's centre.
        await _repo.setLocationEnabled(enabled: false);
        Session.update(city: 'Jaipur');
        expect(await nearby(), isEmpty);
      },
    );

    test('the device place is saved under the app city name', () async {
      const repo = MockUserAccountRepository(
        device: FakeDeviceLocation(
          place: DevicePlace(
            latitude: 28.6139,
            longitude: 77.209,
            address: 'Connaught Place, New Delhi, Delhi 110001',
            city: 'New Delhi',
          ),
        ),
      );
      final here = await repo.useCurrentLocation();
      expect(here.city, 'Delhi');
      expect(here.address, 'Connaught Place, New Delhi, Delhi 110001');
      expect(Session.city, 'Delhi');
    });

    test('a device location failure keeps the city and says why', () async {
      const repo = MockUserAccountRepository(
        device: FakeDeviceLocation(error: 'Location is turned off.'),
      );
      final before = Session.city;
      await expectLater(
        repo.useCurrentLocation(),
        throwsA(
          isA<AccountException>().having(
            (e) => e.message,
            'message',
            'Location is turned off.',
          ),
        ),
      );
      expect(Session.city, before);
    });

    test('password and delete need the right current password', () async {
      expect(
        _repo.changePassword(current: 'wrong', next: 'NewPass@123'),
        throwsA(isA<AccountException>()),
      );
      await _repo.changePassword(current: _me.password, next: 'NewPass@123');
      expect(
        _repo.deleteAccount(password: _me.password),
        throwsA(isA<AccountException>()),
      );
      await _repo.deleteAccount(password: 'NewPass@123');
    });

    test('unknown FAQ icon falls back', () {
      expect(helpFaqIcon('calendar'), AppIcons.calendarDays);
      expect(helpFaqIcon('new-thing'), AppIcons.circleHelp);
    });
  });

  testWidgets('every Profile row opens its page', (tester) async {
    for (final (row, page) in [
      ('My Addresses', LocationPreferencesScreen),
      ('Help & Support', UserHelpScreen),
      ('Notifications', UserNotificationSettingsScreen),
      ('Account Settings', UserAccountSettingsScreen),
    ]) {
      await _openRoute(tester, AppRoutes.profile);
      await _reveal(tester, find.text(row));
      await tester.tap(find.text(row));
      await _settle(tester);
      expect(find.byType(page), findsOneWidget, reason: row);
      expect(tester.takeException(), isNull, reason: row);
      await tester.tap(find.byTooltip('Back'));
      await _settle(tester);
      expect(find.byType(page), findsNothing, reason: row);
    }
  });

  testWidgets('Home shows the current city and opens Location Preferences', (
    tester,
  ) async {
    await _openRoute(tester, AppRoutes.home);
    expect(find.text(Session.city), findsWidgets);

    // The city changes elsewhere: Home follows without being reopened.
    Session.update(city: 'Pune');
    await _settle(tester);
    expect(find.text('Pune'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Pune').first);
    await _settle(tester);
    expect(find.byType(LocationPreferencesScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await _settle(tester);
    expect(find.byType(LocationPreferencesScreen), findsNothing);
  });

  group('Edit Profile', () {
    testWidgets('Profile → edit → save shows the new name on Profile', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.profile);
      await tester.tap(find.text('Edit profile'));
      await _settle(tester);
      expect(find.byType(UserEditProfileScreen), findsOneWidget);
      expect(find.text('12 March 2001'), findsOneWidget);
      expect(find.text('Bangalore, India'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, _me.user.fullName),
        'Rohan Verma',
      );
      final save = find.text('Save Changes');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);
      expect(find.byType(UserEditProfileScreen), findsNothing);
      expect(find.text('Rohan Verma'), findsOneWidget);
      expect(Session.fullName, 'Rohan Verma');
    });

    testWidgets('bad email and phone block saving; city picker works', (
      tester,
    ) async {
      await _pump(tester, UserEditProfileScreen(picker: _Picker()));
      await tester.enterText(find.widgetWithText(TextField, _me.email), 'nope');
      await tester.enterText(
        find.widgetWithText(TextField, _me.user.phone!),
        '12345',
      );
      await _reveal(tester, find.text('City'));
      await tester.tap(find.text('Bangalore, India'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mumbai').last);
      await tester.pumpAndSettle();
      expect(find.text('Mumbai, India'), findsOneWidget);

      final save = find.text('Save Changes');
      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pump();
      expect(Session.user!.email, _me.email, reason: 'nothing saved');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Enter a 10-digit phone number'), findsOneWidget);
    });
  });

  group('Location Preferences', () {
    testWidgets('shows the location and addresses; turn off and on', (
      tester,
    ) async {
      await _pump(tester, const LocationPreferencesScreen());
      expect(tester.takeException(), isNull);
      expect(find.text('Using your device location'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Default'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.text('Location On'));
      await _settle(tester);
      expect(find.text('Location Off'), findsOneWidget);
      expect(find.text('Location is off'), findsOneWidget);

      await tester.tap(find.text('Use Current Location'));
      await _settle(tester);
      expect(find.text('Location On'), findsOneWidget);
    });

    testWidgets('denied location shows why', (tester) async {
      await _pump(
        tester,
        const LocationPreferencesScreen(
          repository: MockUserAccountRepository(denyLocation: true),
        ),
      );
      await tester.tap(find.text('Use Current Location'));
      await _settle(tester);
      expect(
        find.text('Location access is off. Turn it on in your phone settings.'),
        findsOneWidget,
      );
    });

    testWidgets('add an address, make it default, delete it', (tester) async {
      await _pump(tester, const LocationPreferencesScreen());
      await tester.tap(find.text('Add Address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Address'));
      await tester.pump();
      expect(find.text('Enter your address'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Other'));
      await tester.enterText(find.byType(TextField), '5 Park Street, Kolkata');
      await tester.tap(find.text('Save Address'));
      await _settle(tester);
      expect(find.text('5 Park Street, Kolkata'), findsOneWidget);

      await tester.tap(find.byTooltip('Options for Other address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set as default'));
      await _settle(tester);
      final list = (await tester.runAsync(_repo.loadLocation))!.addresses;
      expect(list.where((a) => a.isDefault).single.kind, AddressKind.other);

      await tester.tap(find.byTooltip('Options for Other address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await _settle(tester);
      expect(find.text('5 Park Street, Kolkata'), findsNothing);
    });
  });

  group('Notification Settings', () {
    testWidgets('a switch is saved; the master switch dims the rest', (
      tester,
    ) async {
      await _pump(tester, const UserNotificationSettingsScreen());
      expect(tester.takeException(), isNull);
      await tester.tap(_switch('Appointment Reminders'));
      await _settle(tester);
      var saved = (await tester.runAsync(_repo.loadNotifications))!;
      expect(saved.isOn(NotificationSetting.appointmentReminders), isFalse);
      expect(saved.isOn(NotificationSetting.bookingUpdates), isTrue);

      await tester.tap(_switch('Allow Notifications'));
      await _settle(tester);
      saved = (await tester.runAsync(_repo.loadNotifications))!;
      expect(saved.allowAll, isFalse);
      // Tapping a dimmed switch does nothing, and choices are kept.
      await tester.tap(_switch('Booking Updates'));
      await _settle(tester);
      saved = (await tester.runAsync(_repo.loadNotifications))!;
      expect(saved.off, {NotificationSetting.appointmentReminders});
    });

    testWidgets('a failed save flips the switch back', (tester) async {
      await _pump(
        tester,
        const UserNotificationSettingsScreen(repository: _FailingSave()),
      );
      await tester.tap(_switch('App Updates'));
      await _settle(tester);
      expect(find.text('Could not update. Try again.'), findsOneWidget);
      expect(
        tester.widget<AccountSwitch>(_switch('App Updates')).value,
        isTrue,
      );
    });
  });

  group('Help & Support', () {
    testWidgets('search, open an answer, View All', (tester) async {
      await _pump(tester, const UserHelpScreen());
      expect(tester.takeException(), isNull);
      expect(find.text('How do I book an appointment?'), findsOneWidget);
      const last = 'How do I change my password or delete my account?';
      expect(find.text(last), findsNothing);

      await tester.tap(find.text('View All'));
      await tester.pumpAndSettle();
      await _reveal(tester, find.text(last));

      await tester.enterText(find.byType(TextField), 'password');
      await tester.pumpAndSettle();
      expect(find.text('How do I book an appointment?'), findsNothing);
      final faq = find.text(
        'How do I change my password or delete my account?',
      );
      expect(faq, findsOneWidget);
      await tester.tap(faq);
      await tester.pumpAndSettle();
      expect(find.textContaining('Account Settings'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.textContaining('No answers match'), findsOneWidget);
    });

    testWidgets('call, email and feedback', (tester) async {
      final launcher = _Launcher();
      await _pump(tester, UserHelpScreen(launcher: launcher));
      await _reveal(tester, find.text('Share Your Feedback'));
      await tester.tap(find.text('Call Us'));
      await tester.tap(find.text('Email Support'));
      await tester.pump();
      expect(launcher.called, '+91 98765 43210');
      expect(launcher.mailed, 'support@designhub.in');

      await tester.tap(find.text('Share Your Feedback'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Love the app');
      await tester.pump();
      await tester.tap(find.text('Send Feedback').last);
      await _settle(tester);
      expect(MockUserAccountRepository.feedback, ['Love the app']);
      expect(find.text('Thanks for your feedback!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Account Settings', () {
    testWidgets('change password: wrong current, then success', (tester) async {
      await _openRoute(tester, AppRoutes.userAccountSettings);
      await tester.tap(find.text('Change Password'));
      await _settle(tester);
      expect(find.byType(UserChangePasswordScreen), findsOneWidget);

      Future<void> fill(String current) async {
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), current);
        await tester.enterText(fields.at(1), 'Fresh@12345');
        await tester.enterText(fields.at(2), 'Fresh@12345');
        await tester.tap(find.text('Update Password'));
        await _settle(tester);
      }

      await fill('wrong');
      expect(find.text('Your current password is incorrect.'), findsOneWidget);
      await fill(_me.password);
      expect(find.byType(UserChangePasswordScreen), findsNothing);
      expect(find.text('Password updated'), findsOneWidget);
    });

    testWidgets('delete account signs out and leaves the app', (tester) async {
      await _openRoute(tester, AppRoutes.userAccountSettings);
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'wrong');
      await tester.tap(find.text('Delete Account').last);
      await _settle(tester);
      expect(find.text('That password is incorrect.'), findsOneWidget);
      expect(Session.isSignedIn, isTrue);

      await tester.enterText(find.byType(TextField), _me.password);
      await tester.tap(find.text('Delete Account').last);
      await _settle(tester);
      expect(Session.isSignedIn, isFalse);
      expect(
        appRouter.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.welcome,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

/// Loads fine, refuses to save notification settings.
class _FailingSave extends MockUserAccountRepository {
  const _FailingSave();

  @override
  Future<void> saveNotifications(NotificationPreferences value) =>
      Future.error(Exception('offline'));
}
