import 'dart:convert';
import 'dart:typed_data';

import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/core/config/designer_config.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/features/designer/auth/data/mock_designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/domain/designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_signup_screen.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/verification_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_basic_info_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_services_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A valid 1x1 PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _FakePicker implements MediaPicker {
  @override
  Future<PickedVideo?> pickVideo() async => null;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'ok.png', bytes: _png),
    PickedImage(
      name: 'huge.png',
      bytes: Uint8List(DesignerConfig.maxImageBytes + 1),
    ),
  ];
}

Future<void> _fillValidSignup(WidgetTester tester, String category) async {
  final f = find.byType(TextField);
  await tester.enterText(f.at(0), 'Asha Rao');
  await tester.enterText(f.at(1), 'asha.studio@gmail.com');
  await tester.enterText(f.at(2), '9876543210');
  await tester.enterText(f.at(3), 'longenough1');
  await tester.enterText(f.at(4), 'longenough1');
  await tester.enterText(f.at(5), 'Asha Studio');
  await tester.tap(find.text('Select your design category'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text(category));
  await tester.pumpAndSettle();
  await tester.enterText(f.at(7), '29ABCDE1234F1Z5');
  await tester.enterText(f.at(8), '12 MG Road');
  await tester.enterText(f.at(9), 'Indiranagar, Bangalore, Karnataka 560038');
  await tester.ensureVisible(find.text('Sign Up as Designer'));
  await tester.tap(find.text('Sign Up as Designer'));
}

void main() {
  group('Designer sign up', () {
    testWidgets('empty form shows every field error', (tester) async {
      _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: DesignerSignupScreen()));
      await tester.ensureVisible(find.text('Sign Up as Designer'));
      await tester.tap(find.text('Sign Up as Designer'));
      await tester.pump();
      expect(
        find.text('Enter your full name'),
        findsNWidgets(2),
      ); // hint + error
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Select a category'), findsOneWidget);
      expect(
        find.text('Enter a valid 15-character GST number'),
        findsOneWidget,
      );
      expect(find.text('Enter your address'), findsOneWidget);
    });

    testWidgets('valid form registers and opens verification', (tester) async {
      _phone(tester);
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
      await _fillValidSignup(tester, 'Bridal Wear');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('VERIFICATION_PAGE'), findsOneWidget);
    });

    testWidgets('backend error is shown', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: DesignerSignupScreen(
            authRepository: MockDesignerAuthRepository(simulateError: true),
          ),
        ),
      );
      await _fillValidSignup(tester, 'Ethnic Wear');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });
  });

  group('Verification', () {
    setUp(MockDesignerAuthRepository.resetStatusCalls);

    testWidgets('under review: Check Status', (tester) async {
      _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: VerificationScreen()));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Check Status'), findsOneWidget);
      expect(find.text('Set Up Your Store'), findsNothing);
    });

    testWidgets('Check Status switches to approved', (tester) async {
      _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: VerificationScreen()));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Check Status'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Set Up Your Store'), findsOneWidget);
    });

    testWidgets('still under review shows a message', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerificationScreen(
              repository: MockDesignerAuthRepository(approveOnRecheck: false),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Check Status'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Your profile is still under review'), findsOneWidget);
      expect(find.text('Check Status'), findsOneWidget);
    });

    testWidgets('approved: Set Up Your Store', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: VerificationScreen(
            repository: MockDesignerAuthRepository(
              status: VerificationStatus.approved,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Set Up Your Store'), findsOneWidget);
      expect(find.text('Check Status'), findsNothing);
    });

    testWidgets('error shows retry', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: VerificationScreen(
            repository: MockDesignerAuthRepository(simulateError: true),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Store setup', () {
    testWidgets('basic info requires brand, category, experience', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: StoreBasicInfoScreen()));
      await tester.ensureVisible(find.text('Next: Add New Arrivals'));
      await tester.tap(find.text('Next: Add New Arrivals'));
      await tester.pump();
      expect(find.text('Select your years of experience'), findsOneWidget);
      expect(find.text('Enter your mobile number'), findsOneWidget);
    });

    testWidgets('collections: validation, counter, add/remove, images', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(home: StoreServicesScreen(picker: _FakePicker())),
      );
      await tester.ensureVisible(find.text('Next: Add Collection'));
      await tester.tap(find.text('Next: Add Collection'));
      await tester.pump();
      expect(find.text('Enter a new arrival title'), findsOneWidget);
      expect(find.text('Describe your new arrival'), findsOneWidget);
      expect(find.text('Enter the starting price'), findsOneWidget);
      expect(find.text('Enter the highest price'), findsOneWidget);
      expect(find.text('Enter the delivery time in days'), findsOneWidget);
      // No store category from step 1 here, so none is filled in.
      expect(find.text('Choose a category'), findsOneWidget);

      expect(find.text('0/500'), findsOneWidget);
      // Fields: title, category, description, …
      await tester.enterText(find.byType(TextField).at(2), 'Hand-embroidered');
      await tester.pump();
      expect(find.text('16/500'), findsOneWidget);

      await tester.ensureVisible(find.text('Add New Arrival'));
      await tester.tap(find.text('Add New Arrival'));
      await tester.pump();
      expect(find.text('Remove New Arrival'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Remove New Arrival').last);
      await tester.tap(find.text('Remove New Arrival').last);
      await tester.pump();
      expect(find.text('Remove New Arrival'), findsOneWidget);

      await tester.ensureVisible(find.text('Choose Files'));
      await tester.tap(find.text('Choose Files'));
      await tester.pump();
      await tester.pump();
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
        findsOneWidget,
      );
      expect(find.textContaining('1 image skipped'), findsOneWidget);
    });
  });
}
