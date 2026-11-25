import '../network/api_client.dart';
import 'app_banners.dart';

/// Banner pictures the admin replaced (Admin → Banners):
/// `GET /api/banners` → `{ "bookings_promo": "https://…", … }`, only the
/// replaced slots ([BannerSlot.key]). A missing key keeps the app's
/// built-in picture. Until the server has the route (404) nothing is
/// replaced; [AppBanners.refresh] never lets an error block the app.
class ApiBannerRepository implements BannerRepository {
  const ApiBannerRepository(this._api);

  final ApiClient _api;

  @override
  Future<Map<String, String>> loadBanners() async {
    final dynamic json;
    try {
      json = await _api.get('/api/banners', auth: false);
    } on ApiException catch (e) {
      if (e.status == 404) return const {};
      rethrow;
    }
    if (json is! Map<String, dynamic>) return const {};
    // `{ "banners": { … } }` is accepted too.
    final map = json['banners'] is Map<String, dynamic>
        ? json['banners'] as Map<String, dynamic>
        : json;
    final slots = {for (final s in BannerSlot.values) s.key};
    return {
      for (final e in map.entries)
        if (slots.contains(e.key) &&
            e.value is String &&
            (e.value as String).trim().isNotEmpty)
          e.key: (e.value as String).trim(),
    };
  }
}
