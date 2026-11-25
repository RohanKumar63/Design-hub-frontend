import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/designer/bookings/data/mock_designer_booking_repository.dart';
import 'package:design_hub/features/designer/bookings/presentation/screens/booking_history_screen.dart';
import 'package:design_hub/features/designer/dashboard/data/mock_designer_dashboard_repository.dart';
import 'package:design_hub/features/designer/dashboard/presentation/screens/designer_dashboard_screen.dart';
import 'package:design_hub/features/designer/services/data/mock_designer_service_repository.dart';
import 'package:design_hub/features/designer/services/presentation/screens/manage_services_screen.dart';
import 'package:design_hub/features/user/bookings/data/mock_booking_repository.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';
import 'package:design_hub/features/user/bookings/presentation/screens/bookings_screen.dart';
import 'package:design_hub/features/user/profile/data/mock_profile_repository.dart';
import 'package:design_hub/features/user/profile/presentation/screens/profile_screen.dart';

/// Screens take their data from [Services], so replacing the repositories
/// there (what `Services.api()` does) changes what every screen shows
/// without touching UI code.
Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  tearDown(() => Services.instance = Services.mock());

  /// The app-wide services with a different data source behind them.
  void swap() {
    final mock = Services.mock();
    Services.instance = Services(
      discovery: mock.discovery,
      designers: mock.designers,
      feed: mock.feed,
      portfolio: mock.portfolio,
      availability: mock.availability,
      reels: mock.reels,
      follows: MockFollowRepository(),
      bookings: const MockBookingRepository(simulateEmpty: true),
      profile: const MockProfileRepository(simulateError: true),
      designerDashboard: const MockDesignerDashboardRepository(
        simulateError: true,
      ),
      designerBookings: const MockDesignerBookingRepository(
        simulateError: true,
      ),
      designerServices: const MockDesignerServiceRepository(
        simulateError: true,
      ),
    );
  }

  testWidgets('user Bookings and Profile read from Services', (tester) async {
    Session.signIn(MockAccounts.user.user);
    swap();
    await _pump(tester, const BookingsScreen());
    expect(find.text('No upcoming bookings'), findsOneWidget);

    await _pump(tester, const ProfileScreen());
    expect(find.text('Could not load your profile.'), findsOneWidget);
  });

  testWidgets('designer dashboard, bookings and collections read from Services', (
    tester,
  ) async {
    Session.signIn(MockAccounts.designer.user);
    swap();
    await _pump(tester, const DesignerDashboardScreen());
    expect(
      find.textContaining('Could not load your dashboard.'),
      findsOneWidget,
    );

    await _pump(tester, const BookingHistoryScreen());
    expect(
      find.textContaining('Could not load your bookings.'),
      findsOneWidget,
    );

    await _pump(tester, const ManageServicesScreen());
    expect(
      find.textContaining('Could not load your new arrivals.'),
      findsOneWidget,
    );
  });
}
