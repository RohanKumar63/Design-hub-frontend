import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/designer/bookings/presentation/screens/booking_details_screen.dart';
import 'package:design_hub/features/designer/content/domain/content_models.dart';
import 'package:design_hub/features/designer/notifications/data/mock_designer_notification_repository.dart';
import 'package:design_hub/features/designer/portfolio/data/mock_designer_portfolio_repository.dart';
import 'package:design_hub/features/designer/portfolio/domain/designer_portfolio.dart';
import 'package:design_hub/features/designer/services/data/mock_designer_service_repository.dart';
import 'package:design_hub/features/designer/services/domain/designer_service.dart';
import 'package:design_hub/features/designer/services/presentation/screens/service_form_screen.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _Picker implements MediaPicker {
  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'work.png', bytes: _png),
  ];

  @override
  Future<PickedVideo?> pickVideo() async => null;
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

/// Scrolls the page until [target] is built and on screen.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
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

final _me = MockBackend.signedInDesignerId;
MockDesigner get _store => MockBackend.designer(_me)!;

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockBackend.resetContent();
    MockDesignerNotificationRepository.reset();
    Services.instance = Services.mock();
    signInFor(AppRoutes.designerHome);
  });

  group('services: one list for designer and customers', () {
    const repo = MockDesignerServiceRepository();
    const customer = MockDesignerRepository();
    const draft = ServiceDraft(
      title: 'Lehenga Fitting',
      category: 'Alteration',
      description: 'Fit and finish for your outfit.',
      price: 2500,
      deliveryDays: 3,
    );

    test('Manage Services shows the store services', () async {
      final mine = await repo.loadServices();
      expect(mine.map((s) => s.id), _store.services.map((s) => s.id));
    });

    test('published = customers see it; draft = only the designer', () async {
      final live = await repo.createService(draft);
      expect(live.status, ServiceStatus.active);
      expect(
        (await customer.loadServices(_me)).map((s) => s.id),
        contains(live.id),
      );

      final hidden = await repo.createService(
        const ServiceDraft(
          title: 'Secret Gown',
          category: 'Bridal Wear',
          description: 'Coming soon.',
          price: 9000,
          deliveryDays: 10,
          publish: false,
        ),
      );
      expect(hidden.status, ServiceStatus.draft);
      expect(
        (await customer.loadServices(_me)).map((s) => s.id),
        isNot(contains(hidden.id)),
      );
      expect((await repo.loadServices()).map((s) => s.id), contains(hidden.id));
    });

    test('edit and switch off reach the customer store', () async {
      final first = (await repo.loadServices()).first;
      await repo.updateService(
        first.id,
        ServiceDraft(
          title: 'Bridal Couture',
          category: first.category,
          description: first.description,
          price: 21000,
          deliveryDays: first.deliveryDays,
          images: [for (final u in first.photoUrls) RemoteMedia(u)],
        ),
      );
      final shown = (await customer.loadServices(_me)).first;
      expect(shown.title, 'Bridal Couture');
      expect(shown.price, 21000);

      await repo.setActive(first.id, active: false);
      expect(
        (await customer.loadServices(_me)).map((s) => s.id),
        isNot(contains(first.id)),
      );
    });
  });

  group('service form', () {
    testWidgets('empty Save shows what is missing', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceFormScreen(picker: _Picker()),
        ),
      );
      await _settle(tester);
      expect(find.text('Add New Service'), findsOneWidget);
      final save = find.text('Save Service');
      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Please fill in the required fields.'), findsOneWidget);
      // Back to the top: the first fields say what is missing.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('Enter a service title'), findsOneWidget);
      expect(find.text('Choose a category'), findsOneWidget);
    });

    testWidgets('Manage Services → Add → fill → saved and listed', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerServices);
      await tester.tap(find.text('Add New\nService'));
      await _settle(tester);
      expect(find.text('Add New Service'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Bridal Lehenga Design'),
        'Kurta Tailoring',
      );
      await tester.tap(find.text('Select Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menswear').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.startsWith('Describe') ?? false),
        ),
        'Tailored kurta in your fabric.',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 5000'),
        '3500',
      );
      await tester.tap(find.text('e.g. 7 Days'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4 Days').last);
      await tester.pumpAndSettle();

      final save = find.text('Save Service');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);
      expect(find.text('Service added'), findsOneWidget);
      final added = _store.services.last;
      expect(added.title, 'Kurta Tailoring');
      expect(added.price, 3500);
      expect(added.days, 4);
      expect(added.category, 'Menswear');
    });
  });

  group('portfolio: designer edits show in the store portfolio', () {
    const repo = MockDesignerPortfolioRepository();

    test('hidden pictures are not shown to customers', () async {
      final first = (await repo.loadPortfolio()).first;
      int photos() =>
          _store.collections.fold(0, (n, c) => n + c.photoUrls.length);
      final before = photos();
      await repo.setVisible(first.id, visible: false);
      expect(photos(), before - 1);
    });

    test('add, move and the 10-picture limit', () async {
      final start = (await repo.loadPortfolio()).length;
      final added = await repo.createImage(
        const PortfolioImageDraft(
          image: RemoteMedia('assets/mock/portfolio_1.png'),
          title: 'Mehendi Look',
          categoryId: 'occasion',
          description: 'Green and gold for the mehendi.',
          position: 1,
        ),
      );
      expect(added.position, 1);
      expect(
        _store.collections.map((c) => c.id),
        contains('occasion'),
        reason: 'a new category becomes a customer collection',
      );
      await repo.moveImage(added.id, 3);
      expect((await repo.loadImage(added.id)).position, 3);

      for (var i = start + 1; i < maxPortfolioImages; i++) {
        await repo.createImage(
          PortfolioImageDraft(
            image: const RemoteMedia('assets/mock/portfolio_2.png'),
            title: 'Look $i',
            categoryId: 'festive',
            description: 'Festive look.',
            position: i + 1,
          ),
        );
      }
      expect(
        repo.createImage(
          const PortfolioImageDraft(
            image: RemoteMedia('assets/mock/portfolio_3.png'),
            title: 'One too many',
            categoryId: 'saree',
            description: 'x',
            position: 1,
          ),
        ),
        throwsA(isA<PortfolioFullException>()),
      );
    });

    testWidgets('My Portfolio shows the count and opens the editor', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerPortfolio);
      final count = _store.portfolio.length;
      expect(find.text('$count/$maxPortfolioImages'), findsOneWidget);
      final first = _store.portfolio.first;
      await tester.tap(find.bySemanticsLabel('Edit ${first.title}'));
      await _settle(tester);
      expect(find.text('Edit Portfolio Image'), findsOneWidget);
      expect(find.text(first.title), findsOneWidget);

      await tester.enterText(find.text(first.title), 'Signature Lehenga');
      final save = find.text('Save Changes');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);
      expect(find.text('Image updated'), findsOneWidget);
      expect(_store.portfolio.first.title, 'Signature Lehenga');
    });

    testWidgets('"…" → Hide marks the picture hidden', (tester) async {
      await _openRoute(tester, AppRoutes.designerPortfolio);
      final first = _store.portfolio.first;
      await tester.tap(find.bySemanticsLabel('Options for ${first.title}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide from clients'));
      await _settle(tester);
      expect(_store.portfolio.first.visible, isFalse);
      expect(find.text('Hidden'), findsOneWidget);
    });
  });

  group('notifications', () {
    testWidgets('badge, groups, and a booking tap opens that booking', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerNotifications);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(Services.instance.designerNotifications.unreadCount, 3);
      expect(find.text('3'), findsOneWidget); // bell badge

      await tester.tap(find.text('New Booking Request'));
      await _settle(tester);
      final details = tester.widget<BookingDetailsScreen>(
        find.byType(BookingDetailsScreen),
      );
      expect(details.bookingId, 'db1');
      expect(Services.instance.designerNotifications.unreadCount, 2);
    });

    testWidgets('Mark all as read clears the badge; filters work', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerNotifications);
      await tester.tap(find.text('Messages'));
      await tester.pumpAndSettle();
      expect(find.text('New Message'), findsNWidgets(2));
      expect(find.text('New Booking Request'), findsNothing);

      await tester.tap(find.text('Mark all as read'));
      await _settle(tester);
      expect(Services.instance.designerNotifications.unreadCount, 0);
      expect(find.text('3'), findsNothing); // badge gone
    });

    testWidgets('the bell on another page opens Notifications', (tester) async {
      await _openRoute(tester, AppRoutes.designerHome);
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Notifications, ')));
      await _settle(tester);
      expect(find.text('Mark all as read'), findsOneWidget);
      expect(
        GoRouter.of(tester.element(find.text('Mark all as read')))
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        AppRoutes.designerNotifications,
      );
    });
  });
}
