import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';
import 'package:design_hub/core/utils/formatters.dart';
import 'package:design_hub/core/widgets/app_image.dart';
import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/features/user/bookings/data/mock_booking_repository.dart';
import 'package:design_hub/features/user/bookings/presentation/screens/bookings_screen.dart';
import 'package:design_hub/features/user/profile/data/mock_profile_repository.dart';
import 'package:design_hub/features/user/profile/presentation/screens/profile_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('Formatters', () {
    test('compact counts', () {
      expect(Formatters.compactCount(950), '950');
      expect(Formatters.compactCount(12400), '12.4K');
    });
    test('pluralised review text', () {
      expect(Formatters.reviews(1), '1 review');
      expect(Formatters.reviews(128), '128 reviews');
    });
    test('section title carries the live count', () {
      expect(
        Formatters.titleWithCount('Upcoming Bookings', 0),
        'Upcoming Bookings (0)',
      );
      expect(
        Formatters.titleWithCount('Upcoming Bookings', 7),
        'Upcoming Bookings (7)',
      );
    });
    test('rupees and empty-count text', () {
      expect(Formatters.rupees(0), '₹0');
      expect(Formatters.priceRange(15000, 25000), '₹15,000 – ₹25,000');
      expect(Formatters.priceRange(15000, null), '₹15,000');
      expect(Formatters.priceRange(15000, 15000), '₹15,000');
      expect(Formatters.priceRange(15000, 25000, compact: true), '₹15K – ₹25K');
      expect(Formatters.rupees(1250), '₹1,250');
      expect(
        Formatters.countOrEmpty(
          1,
          empty: 'No items',
          singular: 'item',
          plural: 'items',
        ),
        '1 item',
      );
    });
    test('booking slot formatting', () {
      final start = DateTime(2025, 9, 28, 11);
      expect(Formatters.date(start), 'Sun, 28 Sep 2025');
      expect(
        Formatters.timeRange(start, DateTime(2025, 9, 28, 12)),
        '11:00 AM - 12:00 PM',
      );
    });
  });

  group('AppImage', () {
    testWidgets('http(s) source is loaded from the network', (tester) async {
      await tester.pumpWidget(
        _host(const AppImage('https://example.com/a.jpg')),
      );
      expect(find.byType(CachedNetworkImage), findsOneWidget);
    });
    testWidgets('asset path source uses the bundle', (tester) async {
      await tester.pumpWidget(
        _host(const AppImage('assets/images/logo_flaunze.png')),
      );
      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(find.byType(Image), findsOneWidget);
    });
    testWidgets('null source shows the fallback', (tester) async {
      await tester.pumpWidget(_host(const AppImage(null)));
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    });
  });

  group('Bookings', () {
    testWidgets('section counts follow the data; no cancel or reschedule', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(402, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_host(const BookingsScreen()));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Upcoming Bookings (2)'), findsOneWidget);
      expect(find.text('Past Bookings (1)'), findsOneWidget);

      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Cancelled'), findsNothing);
      expect(find.text('Reschedule'), findsNothing);
      expect(find.text('View Details'), findsNWidgets(2));
    });

    testWidgets('empty data shows zero counts, not a hard-coded number', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const BookingsScreen(
            repository: MockBookingRepository(simulateEmpty: true),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Upcoming Bookings (0)'), findsOneWidget);
      expect(find.text('No upcoming bookings'), findsOneWidget);
    });

    testWidgets('error shows retry', (tester) async {
      await tester.pumpWidget(
        _host(
          const BookingsScreen(
            repository: MockBookingRepository(simulateError: true),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Profile', () {
    testWidgets('new account: zeros and the complete-profile banner', (
      tester,
    ) async {
      // Just signed up: only name, email and city are known.
      MockUserAccountRepository.reset();
      Session.signIn(
        const SignedInUser(
          id: 'user-new',
          role: UserRole.user,
          fullName: 'Meera Rao',
          email: 'meera@example.com',
          city: 'Bangalore',
        ),
      );
      addTearDown(Session.signOut);
      await tester.pumpWidget(_host(const ProfileScreen()));
      await tester.pump(const Duration(seconds: 1));
      // The Following section loads after the profile.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Meera Rao'), findsOneWidget);
      // No Wallet tile on the profile any more.
      expect(find.text('Wallet'), findsNothing);
      expect(find.text('No saved items'), findsOneWidget);
      expect(find.text('Complete your profile'), findsOneWidget);
    });

    testWidgets('populated account: real values, no banner', (tester) async {
      Services.instance = Services.mock();
      // One heart saved anywhere shows on the Wishlist tile.
      await tester.runAsync(
        () => Services.instance.wishlist.toggle('aarna-couture'),
      );
      await tester.pumpWidget(
        _host(
          const ProfileScreen(
            repository: MockProfileRepository(fullyPopulated: true),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      // The Following section loads after the profile.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('₹1,250'), findsNothing);
      expect(find.text('1 saved item'), findsOneWidget);
      // Bookings tile was replaced by Coins.
      expect(find.text('Coins'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d+ coins$')), findsOneWidget);
      expect(find.text('Bookings'), findsNothing);
      expect(find.text('Complete your profile'), findsNothing);
    });
  });
}
