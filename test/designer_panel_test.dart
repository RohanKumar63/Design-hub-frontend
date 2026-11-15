import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/utils/formatters.dart';
import 'package:design_hub/features/designer/bookings/presentation/screens/booking_history_screen.dart';
import 'package:design_hub/features/designer/dashboard/data/mock_designer_dashboard_repository.dart';
import 'package:design_hub/features/designer/dashboard/presentation/screens/designer_dashboard_screen.dart';
import 'package:design_hub/features/designer/services/domain/designer_service.dart';
import 'package:design_hub/features/designer/services/presentation/screens/manage_services_screen.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _precacheMock(WidgetTester tester) => tester.runAsync(() async {
  final element = tester.element(find.byType(Scaffold).first);
  for (final f in [
    ...Directory('assets/images').listSync(),
  ].whereType<File>().where((f) => !f.path.endsWith('.gif'))) {
    // The animated splash GIF never finishes precaching in tests.
    await precacheImage(
      AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
      element,
    );
  }
});

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _precacheMock(tester);
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

/// In-memory services so toggles do not leak into other tests.
class _FakeServices implements DesignerServiceRepository {
  _FakeServices({this.failToggle = false});

  final bool failToggle;
  final List<DesignerService> items = [
    for (final (id, status) in [
      ('a', ServiceStatus.active),
      ('b', ServiceStatus.inactive),
      ('c', ServiceStatus.draft),
    ])
      DesignerService(
        id: id,
        title: 'Collection $id',
        description: 'About $id',
        price: 1000,
        deliveryDays: 2,
        category: 'Custom Design',
        status: status,
      ),
  ];

  @override
  Future<List<DesignerService>> loadServices() async => List.of(items);

  @override
  Future<DesignerService> setActive(String id, {required bool active}) async {
    if (failToggle) throw Exception('nope');
    final i = items.indexWhere((s) => s.id == id);
    return items[i] = items[i].copyWith(
      status: active ? ServiceStatus.active : ServiceStatus.inactive,
    );
  }

  @override
  Future<void> deleteService(String id) async =>
      items.removeWhere((s) => s.id == id);

  @override
  Future<List<String>> loadCategories() async => const ['Custom Design'];

  @override
  Future<DesignerService> loadService(String id) async =>
      items.firstWhere((s) => s.id == id);

  @override
  Future<DesignerService> createService(ServiceDraft draft) async {
    final s = DesignerService(
      id: 'n${items.length}',
      title: draft.title,
      description: draft.description,
      price: draft.price,
      deliveryDays: draft.deliveryDays,
      category: draft.category,
      status: draft.publish ? ServiceStatus.active : ServiceStatus.draft,
    );
    items.add(s);
    return s;
  }

  @override
  Future<DesignerService> updateService(String id, ServiceDraft draft) =>
      loadService(id);
}

/// Text of the count badge on a services filter chip.
String _chipCount(WidgetTester tester, String label) {
  final chip = find.ancestor(
    of: find.text(label),
    matching: find.byType(GestureDetector),
  );
  final texts = tester
      .widgetList<Text>(
        find.descendant(of: chip.first, matching: find.byType(Text)),
      )
      .map((t) => t.data)
      .toList();
  return texts.last!;
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });

  group('formatters', () {
    final start = DateTime(2025, 9, 22, 11);
    test('dates and times', () {
      expect(Formatters.dateMedium(start), '22 Sep 2025');
      expect(Formatters.dateWithWeekday(start), '22 Sep 2025 (Mon)');
      expect(
        Formatters.dateWithWeekday(start, longWeekday: true),
        '22 Sep 2025 (Monday)',
      );
      expect(Formatters.time(DateTime(2025, 1, 1, 13, 30)), '01:30 PM');
      expect(
        Formatters.timeRangeShort(
          DateTime(2025, 1, 1, 14),
          DateTime(2025, 1, 1, 15),
        ),
        '2:00 PM - 3:00 PM',
      );
      expect(
        Formatters.timeRangeWithDuration(
          start,
          start.add(const Duration(hours: 1)),
        ),
        '11:00 AM - 12:00 PM (1 hour)',
      );
      expect(Formatters.duration(const Duration(minutes: 90)), '1 hr 30 min');
      expect(Formatters.duration(const Duration(minutes: 45)), '45 min');
      expect(Formatters.duration(const Duration(hours: 2)), '2 hours');
    });
  });

  group('designer shell routes render without layout errors', () {
    for (final (route, expected) in [
      ('/designer/home', 'Hi Aarna'),
      ('/designer/bookings', 'Booking History'),
      ('/designer/bookings/db1', 'Bridal Lehenga Consultation'),
      ('/designer/home/booking/db1', 'Returning Client'),
      ('/designer/services', 'Manage New Arrivals'),
    ]) {
      testWidgets(route, (tester) async {
        await _openRoute(tester, route);
        expect(tester.takeException(), isNull);
        expect(find.textContaining(expected), findsWidgets);
        // The one designer nav bar is on every page.
        expect(find.text('Collection'), findsOneWidget);
      });
    }
  });

  testWidgets('dashboard shows backend values and opens a booking', (
    tester,
  ) async {
    await _openRoute(tester, '/designer/home');
    // Counted from the signed-in designer's store data.
    final me = MockBackend.designer(MockBackend.signedInDesignerId)!;
    final views = me.reels.fold(0, (sum, r) => sum + r.views);
    expect(find.text(Formatters.compactCount(views)), findsOneWidget);
    expect(
      find.text(Formatters.compactCount(me.followerCount)),
      findsOneWidget,
    );
    expect(find.text('Priya Sharma'), findsOneWidget);
    await tester.tap(find.text('Priya Sharma'));
    await tester.pumpAndSettle();
    expect(find.text('CLIENT INFORMATION'), findsOneWidget);
    expect(find.text('priya.sharma@example.com'), findsOneWidget);
    expect(find.text('11:00 AM - 12:00 PM (1 hour)'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Quick Actions'), findsOneWidget);
  });

  testWidgets('dashboard slider moves to the next slide by itself', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: DesignerDashboardScreen(
            repository: MockDesignerDashboardRepository(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    double page() =>
        tester.widget<PageView>(find.byType(PageView)).controller!.page!;
    expect(page(), 0);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(page(), 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(page(), 2);
  });

  testWidgets('dashboard error shows Retry', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: DesignerDashboardScreen(
            repository: MockDesignerDashboardRepository(simulateError: true),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('booking history filters, searches and totals', (tester) async {
    await _openRoute(tester, '/designer/bookings');
    final summary = find.text('You have completed 3 bookings so far.');
    final list = find.descendant(
      of: find.byType(BookingHistoryScreen),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.scrollUntilVisible(summary, 300, scrollable: list);
    expect(summary, findsOneWidget);
    await tester.drag(list, const Offset(0, 3000));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelled').first);
    await tester.pumpAndSettle();
    expect(find.text('Lehenga Fitting'), findsOneWidget);
    expect(find.text('Saree Styling Session'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.enterText(find.byType(TextField), 'anjali');
    await tester.pumpAndSettle();
    expect(find.text('Custom Gown Design'), findsOneWidget);
    expect(find.text('Lehenga Fitting'), findsNothing);

    await tester.tap(find.text('Custom Gown Design'));
    await tester.pumpAndSettle();
    expect(find.text('Online Consultation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('manage collections', () {
    Future<_FakeServices> pump(
      WidgetTester tester, {
      bool failToggle = false,
    }) async {
      _phone(tester);
      final repo = _FakeServices(failToggle: failToggle);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(body: ManageServicesScreen(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('counts come from the list and filters work', (tester) async {
      await pump(tester);
      expect(_chipCount(tester, 'Active'), '1');
      expect(_chipCount(tester, 'Inactive'), '1');
      expect(_chipCount(tester, 'Drafts'), '1');
      // The chips scroll sideways; Drafts is the last one.
      await tester.ensureVisible(find.text('Drafts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drafts'));
      await tester.pumpAndSettle();
      expect(find.text('Collection c'), findsOneWidget);
      expect(find.text('Collection a'), findsNothing);
    });

    testWidgets('switching a collection on updates the counts', (tester) async {
      final repo = await pump(tester);
      await tester.tap(find.bySemanticsLabel('Show Collection b to clients'));
      await tester.pumpAndSettle();
      expect(repo.items[1].status, ServiceStatus.active);
      expect(_chipCount(tester, 'Active'), '2');
      expect(_chipCount(tester, 'Inactive'), '0');
    });

    testWidgets('a failed switch rolls back', (tester) async {
      await pump(tester, failToggle: true);
      await tester.tap(find.bySemanticsLabel('Show Collection b to clients'));
      await tester.pumpAndSettle();
      expect(_chipCount(tester, 'Inactive'), '1');
      expect(find.textContaining('Could not update'), findsOneWidget);
    });

    testWidgets('delete asks first, then removes the card', (tester) async {
      final repo = await pump(tester);
      await tester.tap(find.byTooltip('More options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete new arrival'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(repo.items.any((s) => s.id == 'a'), isFalse);
      expect(find.text('Collection a'), findsNothing);
    });
  });
}
