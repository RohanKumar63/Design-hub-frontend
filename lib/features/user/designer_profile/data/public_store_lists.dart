import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';

/// A store's New Arrivals (`services`) and Collection (`portfolio`) as a
/// customer reads them (backend "Flutter Integration Guide", 2026-11-15):
/// 1. inside `GET /api/stores/{id}` (`services`, `portfolio` /
///    `portfolioCategories`), else
/// 2. `GET /api/stores/{id}/services` and `GET /api/stores/{id}/portfolio`.
///
/// A missing route (404) or any error = an empty list: the rest of the
/// store page still shows. A picture's link is `publicUrl`, else `url`,
/// else the public file route for its `imageId`:
/// `/api/stores/{id}/services/images/{imageId}` or
/// `/api/stores/{id}/portfolio/images/{imageId}` (no login needed).
class PublicStoreLists {
  const PublicStoreLists._();

  /// New Arrivals, each with its `images` urls filled in.
  static Future<List<ApiMap>> services(
    ApiClient api,
    String designerId, [
    ApiMap? store,
  ]) => _load(
    api,
    designerId,
    store,
    keys: const ['services', 'newArrivals', 'collections'],
    route: 'services',
    image: (id) => '/api/stores/$designerId/services/images/$id',
  );

  /// Collection categories, each with its `images` urls filled in.
  static Future<List<ApiMap>> portfolio(
    ApiClient api,
    String designerId, [
    ApiMap? store,
  ]) => _load(
    api,
    designerId,
    store,
    keys: const ['portfolio', 'portfolioCategories', 'categories'],
    route: 'portfolio',
    image: (id) => '/api/stores/$designerId/portfolio/images/$id',
  );

  /// The picture urls of one New Arrival / Collection category.
  static List<String> imageUrls(ApiMap item) => [
    for (final img in item.list(['images']))
      if (img.str(['publicUrl', 'url']) case final u when u.isNotEmpty) u,
  ];

  static Future<List<ApiMap>> _load(
    ApiClient api,
    String designerId,
    ApiMap? store, {
    required List<String> keys,
    required String route,
    required String Function(String imageId) image,
  }) async {
    List<ApiMap> items;
    if (store != null && store.any(keys) is List) {
      items = store.list(keys);
    } else {
      try {
        final json = await api.get('/api/stores/$designerId/$route');
        items = switch (json) {
          final List l => [
            for (final e in l)
              if (e is Map<String, dynamic>) ApiMap(e),
          ],
          final Map<String, dynamic> m => ApiMap(
            m,
          ).unwrap('data').list([...keys, 'items', 'data']),
          _ => const [],
        };
      } catch (_) {
        return const [];
      }
    }
    return [for (final i in items) _withUrls(i, image)];
  }

  /// The item with every picture's `url` set (from its id when missing).
  static ApiMap _withUrls(ApiMap item, String Function(String) image) {
    final images = [
      for (final img in item.list(['images', 'photos']))
        if (img.str(['publicUrl', 'url']).isNotEmpty)
          img.json
        else if (img.str(['imageId', 'id', 'fileName']) case final id
            when id.isNotEmpty)
          {...img.json, 'url': image(id)},
    ];
    return ApiMap({...item.json, 'images': images});
  }
}
