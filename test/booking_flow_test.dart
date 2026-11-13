import 'dart:io';

import 'package:flutter/services.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/features/user/booking_flow/presentation/screens/book_appointment_screen.dart';
import 'package:design_hub/features/user/booking_flow/presentation/screens/booking_confirmed_screen.dart';
import 'package:design_hub/features/user/booking_flow/domain/booking_request.dart';
import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/utils/calendar_launcher.dart';
import 'package:design_hub/features/user/booking_flow/data/mock_availability_repository.dart';
import 'package:design_hub/features/user/feed/data/mock_feed_repository.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Records what would be added to the phone's calendar.
class _Calendar implements CalendarLauncher {
  _Calendar({this.opens = true});

  final bool opens;
  CalendarEntry? added;

  @override
  Future<bool> add(CalendarEntry entry) async {
    added = entry;
    return opens;
  }
}

GoRouter _router([CalendarLauncher? calendar]) => GoRouter(
  initialLocation: AppRoutes.bookAppointment('aarna-couture'),
  routes: [
    GoRoute(
      path: AppRoutes.bookAppointmentPattern,
      builder: (_, state) =>
          BookAppointmentScreen(designerId: state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'confirmed',
          builder: (_, state) => BookingConfirmedScreen(
            request: state.extra! as BookingRequest,
            calendar: calendar ?? const DeviceCalendarLauncher(),
          ),
        ),
      ],
    ),
  ],
);

Future<void> _pump(WidgetTester tester, [CalendarLauncher? calendar]) async {
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp.router(routerConfig: _router(calendar)));
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
  await _loadFont('PlayfairDisplay', 'assets/google_fonts/PlayfairDisplay.ttf');
}

void main() {
  setUpAll(_loadFonts);
  // Slots follow the designer's My Availability schedule and the clock, so
  // pin both: open every day with the weekday hours, "now" = midnight.
  setUp(() {
    MockBackend.resetContent();
    final schedule = MockBackend.schedules['aarna-couture']!;
    schedule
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
  });
  testWidgets('shows the form and requires a time slot', (tester) async {
    await _pump(tester);

    expect(find.text('Book Appointment'), findsOneWidget);
    expect(find.text('Select New Arrival'), findsOneWidget);
    expect(find.text('Select Date'), findsOneWidget);
    expect(find.text('Select Time'), findsOneWidget);
    // One-hour slots inside Aarna's 9 AM – 1 PM window (MockBackend).
    expect(find.text('10:00 - 11:00 AM'), findsOneWidget);

    await tester.tap(find.text('Confirm Appointment'));
    await tester.pump();
    expect(find.text('Please select a time slot'), findsOneWidget);
    expect(find.text('Appointment Confirmed!'), findsNothing);
  });

  testWidgets('confirming opens the confirmation with the picked slot', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('12:00 - 1:00 PM'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Wedding outfits');
    await tester.tap(find.text('Confirm Appointment'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('Appointment Confirmed!'), findsOneWidget);
    expect(find.text('12:00 PM – 01:00 PM'), findsOneWidget);
    expect(find.text('Wedding outfits'), findsOneWidget);
    expect(find.text('Add to Calendar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Add to Calendar hands the appointment to the phone calendar', (
    tester,
  ) async {
    final calendar = _Calendar();
    await _pump(tester, calendar);
    // No "confirmed by email" note on the booking form any more.
    expect(find.textContaining('will be confirmed'), findsNothing);

    await tester.tap(find.text('12:00 - 1:00 PM'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Wedding outfits');
    await tester.tap(find.text('Confirm Appointment'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    await tester.tap(find.text('Add to Calendar'));
    await tester.pump();
    final entry = calendar.added!;
    final store = MockBackend.designer('aarna-couture')!;
    expect(entry.title, contains(store.name));
    expect(entry.location, store.address);
    expect(entry.notes, 'Wedding outfits');
    expect(entry.start.hour, 12);
    expect(entry.end.difference(entry.start), const Duration(hours: 1));
    expect(
      entry.start.isAfter(DateTime.now().subtract(const Duration(days: 1))),
      isTrue,
    );
    expect(find.text('Could not open your calendar.'), findsNothing);
  });

  testWidgets('says so when no calendar app opens', (tester) async {
    await _pump(tester, _Calendar(opens: false));
    await tester.tap(find.text('12:00 - 1:00 PM'));
    await tester.pump();
    await tester.tap(find.text('Confirm Appointment'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Add to Calendar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Could not open your calendar.'), findsOneWidget);
  });
}
