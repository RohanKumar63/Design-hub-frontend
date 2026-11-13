import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/constants/app_icons.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_repository.dart';
import 'package:design_hub/features/user/booking_flow/presentation/screens/book_appointment_screen.dart';
import 'package:design_hub/features/user/designer_profile/presentation/screens/services_screen.dart';
import 'package:design_hub/features/user/designer_profile/presentation/widgets/service_widgets.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() => Services.instance = Services.mock());

  group('data', () {
    const repo = MockDesignerRepository();

    test('every designer gets their own collections, with details', () async {
      for (final d in MockBackend.designers) {
        final services = await repo.loadServices(d.id);
        expect(services.map((s) => s.id), d.services.map((s) => s.id));
        for (final s in services) {
          expect(s.description, isNotEmpty);
          expect(s.about, isNotEmpty);
          expect(s.gallery, isNotEmpty);
          expect(s.gallery, contains(s.imageUrl));
        }
      }
    });

    test('unknown designer is reported', () {
      expect(
        repo.loadServices('nope'),
        throwsA(isA<DesignerNotFoundException>()),
      );
    });

    test('unknown icon key falls back instead of breaking', () {
      expect(serviceIcon('bridal'), AppIcons.categoryDress);
      expect(serviceIcon('something-new'), AppIcons.sparkles);
      expect(serviceIcon(null), AppIcons.sparkles);
    });
  });

  testWidgets('store View All opens the full list; search filters it', (
    tester,
  ) async {
    final d = MockBackend.designer('aarna-couture')!;
    await _openRoute(tester, AppRoutes.designerProfile(d.id));
    final viewAll = find.text('View All').first;
    await tester.ensureVisible(viewAll);
    await tester.pumpAndSettle();
    await tester.tap(viewAll);
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Crafted for\nEvery Occasion'), findsOneWidget);
    expect(find.text('${d.services.length} New Arrivals'), findsOneWidget);
    expect(
      tester.widget<ServicesScreen>(find.byType(ServicesScreen)).designerId,
      d.id,
    );

    await tester.enterText(find.byType(TextField), 'saree');
    await tester.pumpAndSettle();
    expect(find.text('Custom Saree'), findsOneWidget);
    expect(find.text('Blouse Design'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No new arrivals match "zzz".'), findsOneWidget);
  });

  testWidgets('a collection opens its popup; Book Now books that collection', (
    tester,
  ) async {
    final d = MockBackend.designer('aarna-couture')!;
    final service = MockBackend.serviceDetails(d.services[1]);
    await _openRoute(tester, '/home/designer/${d.id}/services');

    await tester.tap(find.bySemanticsLabel(RegExp('^${service.title},')));
    await tester.pumpAndSettle();
    expect(find.text('About this New Arrival'), findsOneWidget);
    expect(find.text(service.about), findsOneWidget);
    expect(find.text('1/${service.photoUrls.length}'), findsOneWidget);

    await tester.tap(find.byTooltip('Next photo'));
    await tester.pumpAndSettle();
    expect(find.text('2/${service.photoUrls.length}'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Book Now'));
    await _settle(tester);
    final book = tester.widget<BookAppointmentScreen>(
      find.byType(BookAppointmentScreen),
    );
    expect(book.designerId, d.id);
    expect(book.initialServiceId, service.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('popup closes with the close button', (tester) async {
    final d = MockBackend.designer('house-of-sana')!;
    await _openRoute(tester, '/home/designer/${d.id}/services');
    await tester.tap(
      find.bySemanticsLabel(RegExp('^${d.services.first.title},')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('About this New Arrival'), findsNothing);
  });

  testWidgets('booking page opens with the chosen collection selected', (
    tester,
  ) async {
    final d = MockBackend.designer('aarna-couture')!;
    final chosen = d.services[2];
    await _openRoute(
      tester,
      AppRoutes.bookAppointment(d.id, serviceId: chosen.id),
    );
    Finder selectedCard(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.selected == true,
      ),
    );
    expect(selectedCard(chosen.title), findsOneWidget);
    expect(selectedCard(d.services.first.title), findsNothing);
  });
}
