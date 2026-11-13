import 'dart:io';

import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/features/designer/store_setup/data/mock_store_setup_repository.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_models.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_live_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_portfolio_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_preview_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_services_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

PickedImage _asset(String name) => PickedImage(
  name: name,
  bytes: File('test/fixtures/$name').readAsBytesSync(),
);

final _draft = StoreSetupDraft(
  basicInfo: const StoreBasicInfo(
    brandName: 'Samriddhi Designs',
    tagline: 'Fashion for a better you',
    category: 'Bridal Wear',
    experience: '3–5 years',
    mobile: '9876543210',
    studioAddress: 'Noida, UP',
  ),
  services: [
    ServiceDraft(
      title: 'Bridal Lehenga',
      description: 'd',
      priceInr: 15000,
      priceMaxInr: 25000,
      deliveryDays: 7,
      images: [_asset('photo_1.jpg')],
    ),
    const ServiceDraft(
      title: 'Custom Saree',
      description: 'd',
      priceInr: 8000,
      deliveryDays: 3,
    ),
  ],
  portfolio: [
    PortfolioDraft(
      title: 'Bridal Couture',
      images: [_asset('photo_2.jpg'), _asset('photo_3.jpg')],
    ),
    PortfolioDraft(title: 'Sarees', images: [_asset('photo_4.jpg')]),
  ],
);

class _Picker implements MediaPicker {
  @override
  Future<PickedVideo?> pickVideo() async => null;

  _Picker(this.images);

  final List<PickedImage> images;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async =>
      images.take(limit).toList();
}

Future<void> _loadFonts() async {
  for (final (family, path) in [
    ('Montserrat', 'assets/google_fonts/Montserrat.ttf'),
    ('PlayfairDisplay', 'assets/google_fonts/PlayfairDisplay.ttf'),
  ]) {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

void _phone(WidgetTester tester, {double height = 874}) {
  tester.view.physicalSize = Size(402, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(_loadFonts);

  group('Portfolio', () {
    testWidgets('categories like Add New Portfolio', (
      tester,
    ) async {
      _phone(tester, height: 2000);
      await tester.pumpWidget(
        MaterialApp(
          home: StorePortfolioScreen(
            draft: StoreSetupDraft(basicInfo: _draft.basicInfo),
            picker: _Picker([_asset('photo_1.jpg'), _asset('photo_2.jpg')]),
          ),
        ),
      );
      // The first category is named like the store.
      expect(find.text('Bridal Wear'), findsOneWidget);
      await tester.tap(find.text('Next: Store Preview'));
      await tester.pump();
      expect(find.text('Add at least one image'), findsOneWidget);

      await tester.tap(find.text('Tap to upload images'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Add at least one image'), findsNothing);

      // The "x" sits in the tile's top-right corner.
      final tile = tester.getRect(find.bySemanticsLabel('Remove image 1'));
      await tester.tapAt(tile.topRight + const Offset(-15, 15));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);

      // A second category with the same name is refused.
      await tester.tap(find.text('Add Category'));
      await tester.pump();
      expect(find.text('Remove Category'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).at(1), 'bridal wear');
      await tester.tap(find.text('Next: Store Preview'));
      await tester.pump();
      expect(find.text('You already have this category'), findsOneWidget);
    });
  });

  testWidgets('Collections: same fields and rules as Add Collection', (
    tester,
  ) async {
    _phone(tester, height: 1600);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreServicesScreen(
          draft: StoreSetupDraft(basicInfo: _draft.basicInfo),
        ),
      ),
    );
    // The category starts as the store's category.
    expect(find.text('Bridal Wear'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(3), '1500');
    await tester.tap(find.text('Next: Add Collection'));
    await tester.pump();
    expect(find.text('Price must be at least ₹2,000'), findsOneWidget);
    expect(find.text('Enter the delivery time in days'), findsOneWidget);
    expect(find.text('Days'), findsOneWidget);
  });

  testWidgets('a step keeps what was typed after Previous / Next', (
    tester,
  ) async {
    _phone(tester, height: 1600);
    Widget step() => MaterialApp(
      home: StoreServicesScreen(
        draft: StoreSetupDraft(basicInfo: _draft.basicInfo),
      ),
    );
    await tester.pumpWidget(step());
    await tester.enterText(find.byType(TextField).first, 'Bridal Lehenga');
    await tester.tap(find.text('Add New Arrival'));
    await tester.pump();
    // Leave the step (Previous) and open it again (Next).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(step());
    expect(find.text('Bridal Lehenga'), findsOneWidget);
    expect(find.text('Remove New Arrival'), findsNWidgets(2));
  });

  group('Preview', () {
    testWidgets('shows the draft data', (tester) async {
      _phone(tester, height: 1500);
      await tester.pumpWidget(
        MaterialApp(home: StorePreviewScreen(draft: _draft)),
      );
      expect(find.text('Samriddhi Designs'), findsOneWidget);
      expect(find.text('SD'), findsOneWidget);
      expect(find.text('Fashion for a better you'), findsOneWidget);
      expect(find.text('Noida, UP'), findsOneWidget);
      // The mobile number is private: never on the store.
      expect(find.textContaining('9876543210'), findsNothing);
      expect(find.text('3–5 years experience'), findsOneWidget);
      // Price ranges, short form on the preview cards.
      expect(find.text('₹15K – ₹25K'), findsOneWidget);
      expect(find.text('₹8K'), findsOneWidget);
      // Portfolio by category, as on My Portfolio.
      expect(find.text('Bridal Couture'), findsOneWidget);
      expect(find.text('2 Photos'), findsOneWidget);
      expect(find.text('1 Photo'), findsOneWidget);
    });

    testWidgets('publish goes to the store-live page', (tester) async {
      _phone(tester, height: 1500);
      final router = GoRouter(
        initialLocation: AppRoutes.storePreview,
        routes: [
          GoRoute(
            path: AppRoutes.storePreview,
            builder: (_, _) => StorePreviewScreen(draft: _draft),
          ),
          GoRoute(
            path: AppRoutes.storeLive,
            builder: (_, _) => const Text('LIVE_PAGE'),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('Publish Store'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('LIVE_PAGE'), findsOneWidget);
    });

    testWidgets('publish failure shows a message', (tester) async {
      _phone(tester, height: 1500);
      await tester.pumpWidget(
        MaterialApp(
          home: StorePreviewScreen(
            draft: _draft,
            repository: const MockStoreSetupRepository(simulateError: true),
          ),
        ),
      );
      await tester.tap(find.text('Publish Store'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(
        find.text('Could not publish your store. Please try again.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('store live renders without overflow', (tester) async {
    _phone(tester);
    await tester.pumpWidget(const MaterialApp(home: StoreLiveScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Go to Designer Dashboard'), findsOneWidget);
  });
}
