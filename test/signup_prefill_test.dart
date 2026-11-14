import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/auth/data/signup_details_store.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_signup_screen.dart';
import 'package:design_hub/features/designer/store_location/data/mock_store_location_repository.dart';
import 'package:design_hub/features/designer/store_setup/data/api_store_setup_repository.dart';
import 'package:design_hub/features/designer/store_setup/data/store_setup_draft_store.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_basic_info_screen.dart';

/// Designer sign-up → (approval) → store setup: "Use my current location"
/// at sign-up, and Basic Info starting from the sign-up details.
void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(402, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  tearDown(Session.signOut);

  testWidgets('sign-up location fills the address and reaches store setup', (
    tester,
  ) async {
    phone(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.designerSignup,
      routes: [
        GoRoute(
          path: AppRoutes.designerSignup,
          builder: (_, _) => const DesignerSignupScreen(),
        ),
        GoRoute(
          path: AppRoutes.designerVerification,
          builder: (_, _) => const Text('VERIFICATION_PAGE'),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final f = find.byType(TextField);
    await tester.enterText(f.at(0), 'Asha Rao');
    await tester.enterText(f.at(1), 'Asha.Studio@Gmail.com');
    await tester.enterText(f.at(2), '9876543210');
    await tester.enterText(f.at(3), 'longenough1');
    await tester.enterText(f.at(4), 'longenough1');
    await tester.enterText(f.at(5), 'Asha Studio');
    await tester.tap(find.text('Select your design category'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bridal Wear'));
    await tester.pumpAndSettle();
    await tester.enterText(f.at(7), '29ABCDE1234F1Z5');
    await tester.enterText(f.at(8), '12 MG Road');

    // The test phone is in Indiranagar, Bengaluru 560038: the Location
    // field gets the phone's full place name.
    await tester.ensureVisible(find.text('Use my current location'));
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(
      find.text('Indiranagar, Bengaluru, Karnataka 560038, India'),
      findsOneWidget,
    );
    // Latitude / Longitude fill in under it.
    expect(find.text('12.971900'), findsOneWidget);
    expect(find.text('77.641200'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign Up as Designer'));
    await tester.tap(find.text('Sign Up as Designer'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('VERIFICATION_PAGE'), findsOneWidget);

    // Approved later; the designer signs in and opens store setup.
    Session.signIn(
      const SignedInUser(
        id: '40',
        role: UserRole.designer,
        fullName: 'Asha Rao',
        email: 'asha.studio@gmail.com',
        city: '',
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: StoreBasicInfoScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Asha Studio'), findsOneWidget);
    expect(find.text('Bridal Wear'), findsOneWidget);
    expect(find.text('9876543210'), findsOneWidget);
    // Studio Address = the typed shop address, with the sign-up pin.
    expect(find.text('12 MG Road'), findsOneWidget);
    expect(find.text('12.971900'), findsOneWidget);
    // The pin is published as the store location.
    final pin = StoreSetupDraftStore.location!;
    expect(pin.city, 'Bangalore');
    expect(pin.latitude, closeTo(12.97, 0.01));
  });

  testWidgets('typing the Location looks up its coordinates', (tester) async {
    phone(tester);
    await tester.pumpWidget(const MaterialApp(home: DesignerSignupScreen()));
    // Empty until found.
    expect(find.text('—'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).at(9), 'Bandra West, Mumbai');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('—'), findsNWidgets(2)); // Still typing: no lookup yet.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    // The test geocoder finds every place at its fixed pin.
    expect(find.text('12.971900'), findsOneWidget);
    expect(find.text('77.641200'), findsOneWidget);
  });

  test(
    'a typed Location still gets coordinates (never NULL on the server)',
    () async {
      final repo = MockStoreLocationRepository();
      final pin = await repo.coordinatesOf('Bandra West, Mumbai');
      expect(pin, isNotNull);
      expect(await repo.coordinatesOf('  '), isNull);
    },
  );

  testWidgets('typed store details are never replaced', (tester) async {
    phone(tester);
    await SignupDetailsStore.save(
      'asha.studio@gmail.com',
      const SignupDetails(brandName: 'Asha Studio', mobile: '9876543210'),
    );
    Session.signIn(
      const SignedInUser(
        id: '40',
        role: UserRole.designer,
        fullName: 'Asha Rao',
        email: 'asha.studio@gmail.com',
        city: '',
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: StoreBasicInfoScreen()));
    await tester.enterText(find.byType(TextField).first, 'My New Name');
    await tester.pumpAndSettle();
    expect(find.text('My New Name'), findsOneWidget);
    expect(find.text('Asha Studio'), findsNothing);
  });

  test('server sign-up details: GET /api/designer/setup/basic-info', () async {
    ApiStoreSetupRepository repo(Object body) => ApiStoreSetupRepository(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient(
          (r) async => http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );
    // The real answer (2026-11-14): brand and category only.
    final today = await repo({
      'setupRequired': true,
      'basicInfo': {'businessName': 'test', 'category': 'Bridal Wear'},
    }).loadSignupDetails();
    expect(today!.brandName, 'test');
    expect(today.category, 'Bridal Wear');
    expect(today.mobile, '');

    // Once the server keeps the phone and address too.
    final later = await repo({
      'basicInfo': {
        'businessName': 'Asha Studio',
        'phoneNumber': '+919876543210',
        'address': '12 MG Road',
      },
    }).loadSignupDetails();
    expect(later!.mobile, '9876543210');
    expect(later.studioAddress, '12 MG Road');

    expect(await repo({'basicInfo': {}}).loadSignupDetails(), isNull);
  });
}
