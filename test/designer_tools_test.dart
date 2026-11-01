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
import 'package:design_hub/features/designer/portfolio/presentation/screens/add_portfolio_screen.dart';
import 'package:design_hub/features/designer/portfolio/presentation/screens/portfolio_category_screen.dart';
import 'package:design_hub/features/user/portfolio/data/mock_portfolio_repository.dart';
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

/// The designer picked two photos at once.
class _TwoPicker implements MediaPicker {
  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'a.png', bytes: _png),
    PickedImage(name: 'b.png', bytes: _png),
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

  group('collections: one list for designer and customers', () {
    const repo = MockDesignerServiceRepository();
    const customer = MockDesignerRepository();
    const draft = ServiceDraft(
      title: 'Lehenga Fitting',
      category: 'Alteration',
      description: 'Fit and finish for your outfit.',
      price: 2500,
      deliveryDays: 3,
    );

    test('Manage Collections shows the store collections', () async {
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

    test('a price under the minimum is refused', () async {
      final first = (await repo.loadServices()).first;
      expect(
        () => repo.updateService(
          first.id,
          ServiceDraft(
            title: first.title,
            category: first.category,
            description: first.description,
            price: minServicePrice - 1,
            deliveryDays: first.deliveryDays,
          ),
        ),
        throwsArgumentError,
      );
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

  group('collection form', () {
    testWidgets('empty Save shows what is missing', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceFormScreen(picker: _Picker()),
        ),
      );
      await _settle(tester);
      expect(find.text('Add New Collection'), findsOneWidget);
      final save = find.text('Save Collection');
      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Please fill in the required fields.'), findsOneWidget);
      // Back to the top: the first fields say what is missing.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('Enter a collection title'), findsOneWidget);
      expect(find.text('Choose a category'), findsOneWidget);
    });

    testWidgets('price must be at least ₹2,000; delivery is typed in days', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ServiceFormScreen(picker: _Picker()),
        ),
      );
      await _settle(tester);

      // Below the minimum: told straight away, once the price is full length.
      final price = find.widgetWithText(TextField, 'e.g. 5000');
      await _reveal(tester, price);
      await tester.enterText(price, '1500');
      await tester.pump();
      expect(find.text('Price must be at least ₹2,000'), findsOneWidget);
      await tester.enterText(price, '2000');
      await tester.pump();
      expect(find.textContaining('Price must be at least'), findsNothing);

      // The top of the range cannot be below the start.
      final priceMax = find.widgetWithText(TextField, 'e.g. 12000');
      await _reveal(tester, priceMax);
      await tester.enterText(priceMax, '1500');
      await tester.pump();
      expect(find.text('Must be at least the starting price'), findsOneWidget);
      await tester.enterText(priceMax, '4000');
      await tester.pump();
      expect(find.text('Must be at least the starting price'), findsNothing);

      // Delivery is a text box (digits only) with a "Days" unit, not a list.
      final days = find.widgetWithText(TextField, 'e.g. 7');
      expect(days, findsOneWidget);
      expect(find.text('Days'), findsOneWidget);
      await tester.enterText(days, '4a0');
      await tester.pump();
      expect(tester.widget<TextField>(days).controller!.text, '40');
      await tester.enterText(days, '400');
      await tester.pump();
      final save = find.text('Save Collection');
      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Delivery can be at most 365 days'), findsOneWidget);
    });

    testWidgets('Manage Collections → Add → fill → saved and listed', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerServices);
      await tester.tap(find.text('Add New\nCollection'));
      await _settle(tester);
      expect(find.text('Add New Collection'), findsOneWidget);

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
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 12000'),
        '6000',
      );
      await tester.enterText(find.widgetWithText(TextField, 'e.g. 7'), '4');
      await tester.pump();

      final save = find.text('Save Collection');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);
      expect(find.text('Collection added'), findsOneWidget);
      final added = _store.services.last;
      expect(added.title, 'Kurta Tailoring');
      expect(added.price, 3500);
      expect(added.priceMax, 6000);
      expect(added.days, 4);
      expect(added.category, 'Menswear');
    });
  });

  group('portfolio: categories the designer edits = the store portfolio', () {
    const repo = MockDesignerPortfolioRepository();
    const customer = MockPortfolioRepository();
    const photo = RemoteMedia('assets/images/logo_flaunze.png');

    test('My Portfolio lists the store collections', () async {
      final mine = await repo.loadCategories();
      final shown = await customer.loadCollections(_me);
      expect(mine.map((c) => c.id), shown.map((c) => c.id));
      expect(mine.map((c) => c.photoCount), shown.map((c) => c.photoCount));
    });

    test('new category with many images shows for customers', () async {
      final created = await repo.createCategory(
        title: 'Mehendi Looks',
        // Far more than the old 10-image limit.
        images: [for (var i = 0; i < 25; i++) photo],
      );
      expect(created.photoCount, 25);
      final shown = await customer.loadCollection(_me, created.id);
      expect(shown.title, 'Mehendi Looks');
      expect(shown.photoCount, 25);
    });

    test('add, remove, rename and delete reach the store', () async {
      final first = (await repo.loadCategories()).first;
      final more = await repo.addImages(first.id, [photo, photo]);
      expect(more.photoCount, first.photoCount + 2);

      final fewer = await repo.removeImage(first.id, first.photoUrls.first);
      expect(fewer.photoCount, more.photoCount - 1);
      expect(fewer.photoUrls, isNot(contains(first.photoUrls.first)));

      await repo.renameCategory(first.id, 'Signature Bridal');
      expect(
        (await customer.loadCollection(_me, first.id)).title,
        'Signature Bridal',
      );

      await repo.deleteCategory(first.id);
      expect(
        (await customer.loadCollections(_me)).map((c) => c.id),
        isNot(contains(first.id)),
      );
    });

    test('other designers keep their own collections', () async {
      final other = MockBackend.designer('house-of-sana')!;
      final before = [for (final c in other.collections) c.photoUrls.length];
      for (final c in await repo.loadCategories()) {
        await repo.addImages(c.id, [photo]);
      }
      expect([for (final c in other.collections) c.photoUrls.length], before);
    });

    test('a category name can be used once', () async {
      final first = (await repo.loadCategories()).first;
      expect(
        repo.createCategory(title: first.title.toUpperCase(), images: [photo]),
        throwsA(isA<DuplicateCategoryException>()),
      );
    });

    testWidgets('My Portfolio shows categories with photo counts', (
      tester,
    ) async {
      await _openRoute(tester, AppRoutes.designerPortfolio);
      expect(tester.takeException(), isNull);
      final first = _store.collections.first;
      expect(find.text(first.title), findsOneWidget);
      expect(find.text('${first.photoUrls.length} Photos'), findsOneWidget);
      expect(find.textContaining('/10'), findsNothing);
    });

    testWidgets('Add: only a category name and images', (tester) async {
      final start = _store.collections.length;
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: AddPortfolioScreen(picker: _TwoPicker()),
        ),
      );
      await _settle(tester);
      expect(find.byType(TextField), findsOneWidget);
      for (final gone in ['Description', 'Tags', 'Display Order', 'Show in']) {
        expect(find.textContaining(gone), findsNothing);
      }

      await tester.tap(find.text('Save Category'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a category name'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Reception Looks');
      await tester.tap(find.bySemanticsLabel('Tap to upload images'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Tap to upload images'));
      await tester.pumpAndSettle();
      expect(find.text('4 selected'), findsOneWidget);

      final save = find.text('Save Category');
      await _reveal(tester, save);
      await tester.tap(save);
      await _settle(tester);
      expect(_store.collections.length, start + 1);
      expect(_store.collections.last.title, 'Reception Looks');
      expect(_store.collections.last.photoUrls.length, 4);
    });

    testWidgets('category page: add more images', (tester) async {
      final first = _store.collections.first;
      final count = first.photoUrls.length;
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: PortfolioCategoryScreen(
            categoryId: first.id,
            picker: _TwoPicker(),
          ),
        ),
      );
      await _settle(tester);
      expect(find.text(first.title), findsOneWidget);
      expect(find.text('$count Photos'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Tap to upload images'));
      await _settle(tester);
      expect(find.text('${count + 2} Photos'), findsOneWidget);
      expect(_store.collections.first.photoUrls.length, count + 2);
    });

    testWidgets('rename from the "…" menu works without errors', (
      tester,
    ) async {
      final first = _store.collections.first;
      await _openRoute(tester, AppRoutes.designerPortfolio);
      await tester.tap(find.bySemanticsLabel('Options for ${first.title}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename category'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Couture Bridal');
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(_store.collections.first.title, 'Couture Bridal');
      expect(find.text('Couture Bridal'), findsOneWidget);
    });

    testWidgets('My Portfolio → category → delete returns to the list', (
      tester,
    ) async {
      final first = _store.collections.first;
      await _openRoute(tester, AppRoutes.designerPortfolio);
      await tester.tap(find.text(first.title));
      await _settle(tester);
      expect(find.byType(PortfolioCategoryScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Delete category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await _settle(tester);
      expect(_store.collections.map((c) => c.id), isNot(contains(first.id)));
      expect(find.text('My Portfolio'), findsOneWidget);
      expect(find.text(first.title), findsNothing);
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
      await tester.tap(find.text('Reviews'));
      await tester.pumpAndSettle();
      expect(find.text('New Review'), findsNWidgets(3));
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
