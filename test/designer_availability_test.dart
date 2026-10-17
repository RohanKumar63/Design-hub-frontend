import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/features/designer/bookings/data/mock_designer_booking_repository.dart';
import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/designer/availability/data/mock_designer_availability_repository.dart';
import 'package:design_hub/features/designer/availability/domain/availability.dart';
import 'package:design_hub/features/designer/availability/presentation/screens/add_unavailable_screen.dart';
import 'package:design_hub/features/designer/availability/presentation/screens/booking_calendar_screen.dart';
import 'package:design_hub/features/designer/availability/presentation/screens/my_availability_screen.dart';
import 'package:design_hub/features/designer/availability/presentation/widgets/schedule_widgets.dart';
import 'package:design_hub/features/designer/bookings/presentation/screens/booking_details_screen.dart';
import 'package:design_hub/features/user/booking_flow/data/mock_availability_repository.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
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

/// Back to the top of the page (the header numbers are there).
Future<void> _top(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

final _me = MockBackend.signedInDesignerId;
MockSchedule get _schedule => MockBackend.schedules[_me]!;

// A Tuesday, like the design.
final _tuesday = DateTime(2026, 9, 22);
final _sunday = DateTime(2026, 9, 27);

void main() {
  // The calendar tests below read bookings dated around 21 Sep 2025.
  MockDesignerBookingRepository.clock = () => DateTime(2025, 9, 21);
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockBackend.resetContent();
    Services.instance = Services.mock();
    signInFor(AppRoutes.designerHome);
  });

  group('schedule data', () {
    const repo = MockDesignerAvailabilityRepository();

    test('header numbers are counted from the schedule', () async {
      final a = await repo.loadAvailability();
      expect(a.daysOpen, 6);
      expect(a.slotsPerWeek, 11);
      expect(a.clientSpots, 29);
    });

    test('a day switched off keeps its slots but does not count', () async {
      final a = await repo.loadAvailability();
      final monday = a.day(1);
      final saved = await repo.saveAvailability(
        a.withDay(1, monday.copyWith(isOpen: false)),
      );
      expect(saved.daysOpen, 5);
      expect(saved.day(1).slots.length, monday.slots.length);
      expect(saved.day(1).bookable, isEmpty);
    });

    test('overlapping slots are refused', () async {
      final a = await repo.loadAvailability();
      final day = a.day(1);
      expect(
        repo.saveAvailability(
          a.withDay(
            1,
            day.copyWith(
              slots: [
                ...day.slots,
                const TimeWindow(id: '', start: 600, end: 720, capacity: 1),
              ],
            ),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('six slots in one day are accepted', () async {
      final a = await repo.loadAvailability();
      final saved = await repo.saveAvailability(
        a.withDay(
          7,
          DaySchedule(
            isOpen: true,
            slots: [
              for (var h = 8; h < 20; h += 2)
                TimeWindow(
                  id: '',
                  start: h * 60,
                  end: h * 60 + 90,
                  capacity: 1,
                ),
            ],
          ),
        ),
      );
      expect(saved.day(7).slots.length, 6);
      expect(saved.daysOpen, 7);
    });

    test('calendar helpers', () {
      expect(monthCells(DateTime(2025, 9)).length, 35);
      expect(monthCells(DateTime(2025, 9)).first, DateTime(2025, 8, 31));
      expect(sundayWeek(DateTime(2025, 9, 22)).first, DateTime(2025, 9, 21));
      expect(mondayWeek(_tuesday).first, DateTime(2026, 9, 21));
    });
  });

  group('what the designer sets is what customers can book', () {
    const designer = MockDesignerAvailabilityRepository();
    // Long before the test dates, so advance notice does not interfere.
    final customer = MockAvailabilityRepository(now: () => DateTime(2026, 9));

    test('open day: one-hour slots inside the windows', () async {
      final slots = await customer.loadSlots(_me, _tuesday);
      // 9–1 and 2–6.
      expect(slots.length, 8);
      expect(slots.first.start, const Duration(hours: 9));
      expect(slots.any((s) => s.start == const Duration(hours: 13)), isFalse);
    });

    test('day off, paused bookings and a blocked day give no slots', () async {
      expect(await customer.loadSlots(_me, _sunday), isEmpty);

      await designer.addBlocks(
        UnavailableDraft(dates: [_tuesday], reason: UnavailableReason.travel),
      );
      expect(await customer.loadSlots(_me, _tuesday), isEmpty);

      final a = await designer.loadAvailability();
      await designer.saveAvailability(a.copyWith(acceptingBookings: false));
      expect(await customer.loadSlots(_me, DateTime(2026, 9, 23)), isEmpty);
    });

    test('a blocked time range removes only those hours', () async {
      final added = await designer.addBlocks(
        UnavailableDraft(
          dates: [_tuesday],
          start: 10 * 60,
          end: 12 * 60,
          reason: UnavailableReason.personal,
        ),
      );
      final slots = await customer.loadSlots(_me, _tuesday);
      expect(slots.length, 6);
      expect(slots.any((s) => s.start == const Duration(hours: 10)), isFalse);

      await designer.removeBlock(added.single.id);
      expect((await customer.loadSlots(_me, _tuesday)).length, 8);
    });

    test('advance notice and urgent bookings', () async {
      // 8 AM on the Tuesday, 12 hours notice.
      final morning = MockAvailabilityRepository(
        now: () => DateTime(2026, 9, 22, 8),
      );
      // Urgent on: every slot still ahead today can be requested.
      expect((await morning.loadSlots(_me, _tuesday)).length, 8);

      _schedule.urgentBookings = false;
      expect(await morning.loadSlots(_me, _tuesday), isEmpty);
      // Tomorrow is past the 12 hours.
      expect((await morning.loadSlots(_me, DateTime(2026, 9, 23))).length, 8);
    });
  });

  group('My Availability', () {
    testWidgets('shows the week and the day; a change is saved', (
      tester,
    ) async {
      await _pump(tester, MyAvailabilityScreen(today: _tuesday));
      expect(tester.takeException(), isNull);
      expect(find.text('6/7'), findsOneWidget);
      expect(find.text('29'), findsOneWidget);
      expect(find.text('Tuesday, 22 Sep'), findsOneWidget);
      expect(find.text('2 slots · 5 client spots'), findsOneWidget);
      expect(find.text('All changes saved'), findsOneWidget);

      // One more client in the morning slot.
      final more = find.bySemanticsLabel(RegExp('^More clients')).first;
      await _reveal(tester, more);
      await tester.tap(more);
      await tester.pump();
      await _top(tester);
      expect(find.text('30'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(_schedule.slots[2]!.first.capacity, 3, reason: 'not saved yet');

      await tester.tap(find.text('Save changes'));
      await _settle(tester);
      expect(find.text('All changes saved'), findsOneWidget);
      expect(_schedule.slots[2]!.first.capacity, 4);
    });

    testWidgets('switching the day off updates the tiles and stats', (
      tester,
    ) async {
      await _pump(tester, MyAvailabilityScreen(today: _tuesday));
      await _reveal(tester, find.text('Applies to every Tuesday.'));
      // The day's switch sits next to the "Open" label.
      final open = find.descendant(
        of: find
            .ancestor(of: find.text('Open'), matching: find.byType(Row))
            .first,
        matching: find.byType(PillSwitch),
      );
      // Clear of the Back row above the list.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 150));
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pump();
      expect(find.text('Day off'), findsOneWidget);
      await _top(tester);
      expect(find.text('5/7'), findsOneWidget);
    });

    testWidgets('quick add fills a day off and opens it', (tester) async {
      await _pump(tester, MyAvailabilityScreen(today: _sunday));
      expect(find.text('Day off'), findsOneWidget);
      final add = find.bySemanticsLabel(RegExp('^Add Morning'));
      await _reveal(tester, add);
      await tester.tap(add);
      await tester.pump();
      expect(find.text('09:00 AM – 01:00 PM'), findsOneWidget);
      // The same preset cannot be added twice.
      await tester.tap(add, warnIfMissed: false);
      await tester.pump();
      expect(find.text('09:00 AM – 01:00 PM'), findsOneWidget);
      await _top(tester);
      expect(find.text('7/7'), findsOneWidget);
    });

    testWidgets('a day takes any number of slots, not only two', (
      tester,
    ) async {
      // Tuesday already has a morning and an afternoon slot.
      await _pump(tester, MyAvailabilityScreen(today: _tuesday));
      final evening = find.bySemanticsLabel(RegExp('^Add Evening'));
      await _reveal(tester, evening);
      await tester.tap(evening);
      await tester.pump();
      expect(find.text('3 slots · 6 client spots'), findsOneWidget);

      // A fourth one through "Add custom time slot": the sheet opens on a
      // free hour, so it can be added straight away.
      final custom = find.bySemanticsLabel('Add custom time slot');
      await _reveal(tester, custom);
      await tester.tap(custom);
      await tester.pumpAndSettle();
      expect(find.textContaining('Overlaps'), findsNothing);
      await tester.tap(find.text('Add slot'));
      await tester.pumpAndSettle();
      expect(find.text('4 slots · 7 client spots'), findsOneWidget);
      expect(find.text('06:00 AM – 07:00 AM'), findsOneWidget);

      final save = find.text('Save changes');
      await tester.tap(save);
      await _settle(tester);
      expect(_schedule.slots[2]!.length, 4);
    });

    testWidgets('no time zone setting (India time)', (tester) async {
      await _pump(tester, MyAvailabilityScreen(today: _tuesday));
      await _reveal(tester, find.text('Urgent bookings'));
      expect(find.text('Time zone'), findsNothing);
    });

    testWidgets('profile → Availability opens the page', (tester) async {
      await _openRoute(tester, AppRoutes.designerAccount);
      final row = find.text('Availability');
      await _reveal(tester, row);
      await tester.tap(row);
      await _settle(tester);
      expect(find.byType(MyAvailabilityScreen), findsOneWidget);
      expect(find.text('My Availability'), findsOneWidget);
    });
  });

  group('Booking Calendar', () {
    testWidgets('opens on the next booked day and lists its bookings', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerBookings);
      await tester.tap(find.text('View Calendar'));
      await _settle(tester);
      expect(find.byType(BookingCalendarScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.text('September 2025'), findsOneWidget);
      expect(find.text('Bookings for Mon, 22 Sep 2025'), findsOneWidget);
      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('Upcoming This Week'), findsOneWidget);

      // Another day of the week (scrolled into view on short screens).
      final day = find.bySemanticsLabel(RegExp('^24 Sep, '));
      await tester.ensureVisible(day);
      await tester.pumpAndSettle();
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.text('Bookings for Wed, 24 Sep 2025'), findsOneWidget);
      expect(find.text('Neha Verma'), findsOneWidget);

      await tester.tap(find.text('Neha Verma'));
      await _settle(tester);
      expect(
        tester
            .widget<BookingDetailsScreen>(find.byType(BookingDetailsScreen))
            .bookingId,
        'db2',
      );
    });

    testWidgets('profile → Booking Calendar: same calendar, back to profile', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerAccount);
      final row = find.text('Booking Calendar');
      await _reveal(tester, row);
      await tester.tap(row);
      await _settle(tester);
      expect(find.byType(BookingCalendarScreen), findsOneWidget);
      expect(find.text('Bookings for Mon, 22 Sep 2025'), findsOneWidget);

      // A booking opens inside the Profile tab.
      await tester.tap(find.text('Priya Sharma'));
      await _settle(tester);
      expect(
        tester
            .widget<BookingDetailsScreen>(find.byType(BookingDetailsScreen))
            .bookingId,
        'db1',
      );
      await tester.tap(find.text('Back').last);
      await _settle(tester);
      expect(find.byType(BookingCalendarScreen), findsOneWidget);

      // Add Unavailable Time opens from here too.
      await tester.tap(find.text('Add Unavailable Time'));
      await _settle(tester);
      expect(find.byType(AddUnavailableScreen), findsOneWidget);
      await tester.tap(find.text('Back').last);
      await _settle(tester);

      await tester.tap(find.text('Back').last);
      await _settle(tester);
      expect(find.byType(BookingCalendarScreen), findsNothing);
      expect(find.text('Booking Calendar'), findsOneWidget);
    });

    testWidgets('Week and Day views', (tester) async {
      await _pump(tester, const BookingCalendarScreen());
      await tester.tap(find.bySemanticsLabel('Week view'));
      await tester.pumpAndSettle();
      expect(find.text('21 Sep – 27 Sep 2025'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Day view'));
      await tester.pumpAndSettle();
      expect(find.text('22 Sep 2025'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Bookings for Tue, 23 Sep 2025'), findsOneWidget);
      expect(find.text('No bookings on this day.'), findsOneWidget);
    });

    testWidgets('a blocked day shows on the calendar and can be removed', (
      tester,
    ) async {
      // Real async: the mock waits with a timer the fake clock never runs.
      await tester.runAsync(
        () => const MockDesignerAvailabilityRepository().addBlocks(
          UnavailableDraft(
            dates: [DateTime(2025, 9, 22)],
            reason: UnavailableReason.holiday,
            note: 'Family function',
          ),
        ),
      );
      await _pump(tester, const BookingCalendarScreen());
      expect(find.text('Unavailable · Full day'), findsOneWidget);
      expect(find.text('Holiday · Family function'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove unavailable time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await _settle(tester);
      expect(_schedule.blocks, isEmpty);
      expect(find.text('Unavailable · Full day'), findsNothing);
    });
  });

  group('Add Unavailable Time', () {
    testWidgets('needs a date; past days cannot be picked', (tester) async {
      await _pump(tester, AddUnavailableScreen(today: _tuesday));
      final save = find.text('Save Unavailable Time');
      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pump();
      expect(find.text('Select at least one date'), findsOneWidget);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('21 Sep 2026')); // yesterday
      await tester.tap(find.bySemanticsLabel('24 Sep 2026'));
      await tester.tap(find.bySemanticsLabel('25 Sep 2026'));
      await tester.pump();
      expect(find.text('2 dates selected'), findsOneWidget);
    });

    testWidgets('calendar → pick dates → saved, and customers are blocked', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerBookingCalendar);
      await tester.tap(find.text('Add Unavailable Time'));
      await _settle(tester);
      expect(find.byType(AddUnavailableScreen), findsOneWidget);

      // A day next month (always in the future).
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      final now = DateTime.now();
      final target = DateTime(now.year, now.month + 1, 15);
      await tester.tap(
        find.bySemanticsLabel(RegExp('^15 .* ${target.year}\$')),
      );
      await tester.tap(find.text('Travel'));
      await tester.pump();
      final save = find.text('Save Unavailable Time');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);

      expect(find.byType(BookingCalendarScreen), findsOneWidget);
      expect(find.text('Unavailable time saved'), findsOneWidget);
      final block = _schedule.blocks.single;
      expect(block.date, target);
      expect(block.reason, 'travel');
      expect(block.fullDay, isTrue);
      expect(
        await tester.runAsync(
          () => const MockAvailabilityRepository().loadSlots(_me, target),
        ),
        isEmpty,
      );
    });
  });
}
