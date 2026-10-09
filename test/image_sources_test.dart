import 'package:cached_network_image/cached_network_image.dart';
import 'package:design_hub/core/constants/app_images.dart';
import 'package:design_hub/core/content/app_banners.dart';
import 'package:design_hub/core/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Iterable<String> _assetNames(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .map((i) => i.image)
    .whereType<AssetImage>()
    .map((a) => a.assetName);

class _ThrowingBanners implements BannerRepository {
  @override
  Future<Map<String, String>> loadBanners() => throw Exception('offline');
}

class _Banners implements BannerRepository {
  _Banners(this.urls);

  final Map<String, String> urls;

  @override
  Future<Map<String, String>> loadBanners() async => urls;
}

void main() {
  tearDown(() => AppBanners.debugSet(const {}));

  group('AppImage.resolve (what the backend may send)', () {
    test('full URLs and bundled paths pass through', () {
      expect(
        AppImage.resolve('https://cdn.x.com/a.jpg'),
        'https://cdn.x.com/a.jpg',
      );
      expect(
        AppImage.resolve('  https://cdn.x.com/a.jpg '),
        'https://cdn.x.com/a.jpg',
      );
      expect(
        AppImage.resolve('assets/mock/reel_1.png'),
        'assets/mock/reel_1.png',
      );
    });

    test('missing or unusable values become null (→ fallback)', () {
      for (final bad in [null, '', '   ', 'null', 'not a url', 'https://']) {
        expect(AppImage.resolve(bad), isNull, reason: '"$bad"');
      }
    });

    test('relative path without MEDIA_BASE_URL is not guessed', () {
      expect(AppImage.resolve('/uploads/a.jpg'), isNull);
    });
  });

  group('AppImage widget', () {
    testWidgets('network URL is cached-network', (tester) async {
      await tester.pumpWidget(_host(const AppImage('https://cdn.x.com/a.jpg')));
      expect(find.byType(CachedNetworkImage), findsOneWidget);
    });

    testWidgets('null with fallbackAsset shows the fallback', (tester) async {
      await tester.pumpWidget(
        _host(const AppImage(null, fallbackAsset: AppImages.bookingsPromo)),
      );
      expect(_assetNames(tester), contains(AppImages.bookingsPromo));
    });

    testWidgets('null without fallback shows the neutral tile', (tester) async {
      await tester.pumpWidget(_host(const AppImage('')));
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    });
  });

  group('Banners', () {
    testWidgets('default is the bundled image', (tester) async {
      await tester.pumpWidget(
        _host(const BannerImage(BannerSlot.bookingsPromo)),
      );
      expect(_assetNames(tester), contains(AppImages.bookingsPromo));
      expect(find.byType(CachedNetworkImage), findsNothing);
    });

    testWidgets('backend override is used', (tester) async {
      await AppBanners.refresh(
        _Banners({'bookings_promo': 'https://cdn.x.com/diwali.jpg'}),
      );
      await tester.pumpWidget(
        _host(const BannerImage(BannerSlot.bookingsPromo)),
      );
      final img = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(img.imageUrl, 'https://cdn.x.com/diwali.jpg');
    });

    test('backend failure keeps defaults and does not throw', () async {
      await AppBanners.refresh(_ThrowingBanners());
      expect(AppBanners.urlFor(BannerSlot.bookingsPromo), isNull);
    });

    test('empty / blank override is ignored', () async {
      await AppBanners.refresh(_Banners({'bookings_promo': '  '}));
      expect(AppBanners.urlFor(BannerSlot.bookingsPromo), isNull);
    });

    test('slot keys match the backend contract', () {
      expect(BannerSlot.bookingsPromo.key, 'bookings_promo');
      expect(BannerSlot.storeLiveHero.key, 'store_live_hero');
    });
  });
}
