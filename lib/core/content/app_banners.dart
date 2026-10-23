import '../constants/app_images.dart';
import 'app_photos.dart';

/// Places in the app that show a fixed banner/hero image which the backend
/// (CMS) may replace — e.g. a seasonal "Book your next appointment" picture.
/// Each slot has a default: a real photo on the CDN ([AppPhotos]) or a
/// bundled asset (profile header texture, account-created banner, services
/// hero).
enum BannerSlot {
  bookingsPromo(AppPhotos.bookingsPromo),
  profileHeader(AppImages.profileHeader),
  accountCreated(AppImages.accountCreatedBanner),
  storeLiveHero(AppPhotos.storeLiveHero),
  navReels(AppPhotos.navReels),
  servicesHero(AppImages.servicesHero);

  const BannerSlot(this.defaultSource);

  /// Shown when the backend sends nothing: a CDN URL or an `assets/` path.
  final String defaultSource;

  /// Bundled image to show if the picture cannot load, or `null` (a soft
  /// placeholder then shows).
  String? get fallbackAsset =>
      defaultSource.startsWith('assets/') ? defaultSource : null;

  /// Key used in the backend response, e.g. `"bookings_promo"`.
  String get key =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}

/// Loads banner overrides from the backend.
abstract interface class BannerRepository {
  /// Map of [BannerSlot.key] → image URL. Missing keys keep the default.
  Future<Map<String, String>> loadBanners();
}

/// No overrides: every slot uses its bundled image.
class MockBannerRepository implements BannerRepository {
  const MockBannerRepository();

  @override
  Future<Map<String, String>> loadBanners() async => const {};
}

/// In-memory banner URLs for the running app. Call [refresh] once at start-up
/// (or after login); screens read through `BannerImage`.
abstract final class AppBanners {
  static Map<String, String> _urls = const {};

  /// Backend URL for [slot], or `null` to use the bundled default.
  static String? urlFor(BannerSlot slot) {
    final url = _urls[slot.key]?.trim();
    return (url == null || url.isEmpty) ? null : url;
  }

  /// Never throws: on any error the app keeps the defaults.
  static Future<void> refresh(BannerRepository repository) async {
    try {
      _urls = Map.unmodifiable(await repository.loadBanners());
    } catch (_) {
      // Keep current values; banners are decorative and must not block UI.
    }
  }

  /// For tests.
  static void debugSet(Map<String, String> urls) => _urls = urls;
}
