import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/core/location/device_location.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';
import 'package:design_hub/features/user/discovery/presentation/widgets/location_picker_sheet.dart';

Future<void> _open(WidgetTester tester, MockUserAccountRepository repo) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showLocationPicker(context, repository: repo),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    MockUserAccountRepository.reset();
    Services.instance = Services.mock();
    Session.signIn(MockAccounts.user.user);
  });

  testWidgets('a popular city is browsed: live location goes off', (
    tester,
  ) async {
    const repo = MockUserAccountRepository();
    await _open(tester, repo);
    expect(find.text('Choose your location'), findsOneWidget);
    expect(find.text('POPULAR CITIES'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Pune'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPickerSheet), findsNothing);
    expect(Session.city, 'Pune');
    expect(Session.user?.latitude, isNull);
    expect(find.text('Showing designers in Pune'), findsOneWidget);
    final current = (await tester.runAsync(repo.loadLocation))!.current;
    expect(current.enabled, isFalse);
    expect(current.city, 'Pune');
  });

  testWidgets('search only finds cities from the list; others cannot be '
      'picked', (tester) async {
    await _open(tester, const MockUserAccountRepository());
    await tester.enterText(find.byType(TextField), 'pu');
    await tester.pump(const Duration(milliseconds: 350)); // search delay
    await tester.pumpAndSettle();
    expect(find.text('SEARCH RESULTS'), findsOneWidget);
    expect(find.bySemanticsLabel('Pune'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'gorakhpur');
    await tester.pump(const Duration(milliseconds: 350)); // search delay
    await tester.pumpAndSettle();
    expect(find.textContaining('No city found'), findsOneWidget);
    expect(find.textContaining('Explore designers in'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pune');
    await tester.pump(const Duration(milliseconds: 350)); // search delay
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Pune'));
    await tester.pumpAndSettle();
    expect(Session.city, 'Pune');
  });

  testWidgets('live location sets the city from the phone', (tester) async {
    const repo = MockUserAccountRepository(
      device: FakeDeviceLocation(
        place: DevicePlace(
          latitude: 19.07,
          longitude: 72.87,
          address: 'Bandra West, Mumbai, Maharashtra 400050',
          city: 'Mumbai',
        ),
      ),
    );
    await _open(tester, repo);
    await tester.tap(find.bySemanticsLabel('Use my current location'));
    await tester.pumpAndSettle();
    expect(Session.city, 'Mumbai');
    expect(Session.user?.latitude, 19.07);
    expect(find.text('Showing designers near you in Mumbai'), findsOneWidget);
  });

  testWidgets('denied access stays open and says why', (tester) async {
    await _open(tester, const MockUserAccountRepository(denyLocation: true));
    await tester.tap(find.bySemanticsLabel('Use my current location'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPickerSheet), findsOneWidget);
    expect(
      find.text('Location access is off. Turn it on in your phone settings.'),
      findsOneWidget,
    );
  });

  testWidgets('a new account is asked once; a set one is not', (tester) async {
    LocationPrompt.auto = true;
    addTearDown(() => LocationPrompt.auto = false);
    Session.signIn(
      const SignedInUser(
        id: 'new-customer',
        role: UserRole.user,
        fullName: 'New Customer',
        email: 'new@designhub.test',
        city: 'Bangalore',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => LocationPrompt.maybeShow(context),
            child: const Text('Home'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Where should we look?'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Same run: not asked again.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPickerSheet), findsNothing);
  });
}
