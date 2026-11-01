import 'dart:io';

import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/core/config/designer_config.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/features/designer/store_setup/data/mock_store_setup_repository.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_models.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_live_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_portfolio_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_preview_screen.dart';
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
    studioAddress: 'Noida, UP',
  ),
  services: [
    ServiceDraft(
      title: 'Bridal Lehenga',
      description: 'd',
      priceInr: 15000,
      priceMaxInr: 25000,
      deliveryTime: '4–7 days',
      images: [_asset('photo_1.jpg')],
    ),
    const ServiceDraft(
      title: 'Custom Saree',
      description: 'd',
      priceInr: 8000,
      deliveryTime: '1–3 days',
    ),
  ],
  portfolio: [
    _asset('photo_2.jpg'),
    _asset('photo_3.jpg'),
    _asset('photo_4.jpg'),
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
    testWidgets('requires one image, counts uploads, caps at max', (
      tester,
    ) async {
      _phone(tester, height: 1400);
      final many = List.generate(
        DesignerConfig.maxPortfolioImages + 3,
        (i) => _asset('photo_1.jpg'),
      );
      await tester.pumpWidget(
        MaterialApp(home: StorePortfolioScreen(picker: _Picker(many))),
      );
      await tester.tap(find.text('Next: Store Preview'));
      await tester.pump();
      expect(find.text('Add at least one image to continue'), findsOneWidget);

      await tester.tap(find.text('Choose Files'));
      await tester.pumpAndSettle();
      final max = DesignerConfig.maxPortfolioImages;
      expect(
        find.textContaining('($max/$max)', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Add More'), findsNothing);
      expect(find.text('Add at least one image to continue'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Remove image').first);
      await tester.pump();
      expect(
        find.textContaining('(${max - 1}/$max)', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Add More'), findsOneWidget);

      await tester.tap(find.text('Reorder'));
      await tester.pump();
      expect(find.text('Done'), findsOneWidget);
    });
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
      expect(find.text('3–5 years experience'), findsOneWidget);
      // Price ranges, short form on the preview cards.
      expect(find.text('₹15K – ₹25K'), findsOneWidget);
      expect(find.text('₹8K'), findsOneWidget);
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
