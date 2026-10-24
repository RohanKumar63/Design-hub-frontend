import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/welcome_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/login_screen.dart';
import 'package:design_hub/features/user/booking_flow/data/mock_availability_repository.dart';
import 'package:design_hub/features/user/booking_flow/presentation/screens/book_appointment_screen.dart';
import 'package:design_hub/features/user/designer_profile/presentation/screens/designer_profile_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_home_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_search_screen.dart';
import 'package:design_hub/features/user/feed/data/mock_feed_repository.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';
import 'package:design_hub/features/user/profile/presentation/screens/profile_screen.dart';
import 'package:design_hub/features/user/shell/presentation/widgets/user_bottom_nav.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/main.dart';

/// The store the flow books at (the test designer's own store).
const _storeId = 'aarna-couture';

/// Pumps until [target] is on screen (data arrives after a mock delay).
Future<void> _waitFor(
  WidgetTester tester,
  Finder target, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = tester.binding.clock.now().add(timeout);
  while (target.evaluate().isEmpty) {
    if (tester.binding.clock.now().isAfter(end)) {
      fail('Timed out waiting for $target');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Let the page finish its entrance before it is tapped.
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await _waitFor(tester, target);
  await tester.ensureVisible(target.first);
  await tester.pump(const Duration(milliseconds: 200));
  await tester.tap(target.first);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Mock data in a known state: signed out, the store open every day with
/// free slots from midnight, so a time can be picked whenever this runs.
void prepareMainUserFlow() {
  Session.signOut();
  MockBackend.resetContent();
  final schedule = MockBackend.schedules[_storeId]!;
  schedule
    ..accepting = true
    ..open = {1, 2, 3, 4, 5, 6, 7}
    ..slots = {for (var d = 1; d <= 7; d++) d: schedule.slots[1]!};
  final follows = MockFollowRepository();
  final mock = Services.mock();
  Services.instance = Services(
    discovery: mock.discovery,
    designers: mock.designers,
    feed: MockFeedRepository(follows: follows),
    portfolio: mock.portfolio,
    reels: mock.reels,
    follows: follows,
    availability: MockAvailabilityRepository(
      now: () {
        final n = DateTime.now();
        return DateTime(n.year, n.month, n.day);
      },
    ),
  );
  appRouter.go(AppRoutes.welcome);
}

/// Open app → log in → Home → search → store → book an appointment →
/// confirmation → Profile → log out.
///
/// Starts the app's own widget tree ([DesignHubApp]) on mock data. It does
/// not call `main()`, so the phone's real GPS is not asked for (no system
/// permission dialog in the middle of the run).
Future<void> runMainUserFlow(WidgetTester tester) async {
  prepareMainUserFlow();
  await tester.pumpWidget(const DesignHubApp(showSplash: false));

  // Welcome → choose the user side → login.
  await _waitFor(tester, find.byType(WelcomeScreen));
  await _tap(tester, find.text('Get Started'));
  await _waitFor(tester, find.byType(RoleSelectionScreen));
  await _tap(tester, find.text('User'));
  await _tap(tester, find.text('Continue'));
  await _waitFor(tester, find.byType(LoginScreen));

  // A wrong password is refused.
  final me = MockAccounts.user;
  await tester.enterText(find.byType(TextField).at(0), me.email);
  await tester.enterText(find.byType(TextField).at(1), 'wrong-password');
  await _tap(tester, find.text('Log In'));
  await _waitFor(tester, find.text('Incorrect email or password.'));
  expect(Session.isSignedIn, isFalse);

  // The test account signs in and lands on Home.
  await tester.enterText(find.byType(TextField).at(1), me.password);
  await _tap(tester, find.text('Log In'));
  await _waitFor(tester, find.byType(UserHomeScreen));
  await _waitFor(tester, find.text(me.user.city));
  expect(Session.user?.id, me.user.id);

  // Search for the store and open it.
  final store = MockBackend.designer(_storeId)!;
  await _tap(
    tester,
    find.bySemanticsLabel('Search designers, styles, or stores'),
  );
  await _waitFor(tester, find.byType(UserSearchScreen));
  await tester.enterText(find.byType(TextField).first, store.name);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await _waitFor(tester, find.textContaining('Designers ('));
  await _tap(tester, find.text(store.name).last);
  await _waitFor(tester, find.byType(DesignerProfileScreen));

  // Book an appointment: first free time, then confirm.
  await _tap(tester, find.text('Book Appointment'));
  await _waitFor(tester, find.byType(BookAppointmentScreen));
  final slot = find.textContaining(
    RegExp(r'^\d{1,2}:\d{2} - \d{1,2}:\d{2} [AP]M$'),
  );
  await _tap(tester, slot);
  await _tap(tester, find.text('Confirm Appointment'));
  await _waitFor(tester, find.text('Appointment Confirmed!'));
  // The success tick plays over the page first; let it finish.
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text('Add to Calendar'), findsOneWidget);

  // Back to Home, then Profile → log out.
  await _tap(tester, find.bySemanticsLabel('Home'));
  await _waitFor(tester, find.byType(UserHomeScreen));
  await _tap(
    tester,
    find.descendant(
      of: find.byType(UserBottomNav),
      matching: find.text('Profile'),
    ),
  );
  await _waitFor(tester, find.byType(ProfileScreen));
  final logout = find.text('Logout');
  await _waitFor(tester, logout);
  await tester.scrollUntilVisible(
    logout,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await _tap(tester, logout);
  await _tap(tester, find.text('Log out'));
  await _waitFor(tester, find.byType(LoginScreen));
  expect(Session.isSignedIn, isFalse);
}
