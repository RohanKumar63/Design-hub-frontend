import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import 'mock_designer_catalog_repository.dart';

/// Design categories from the admin's list, so sign-up, store setup and
/// collections offer what the admin panel manages (only switched-on
/// categories, in the admin's order):
/// - `GET /api/categories/designer` → `{ "categories": [ { id, name } ] }`
///   (the app-side read route for Admin → Categories);
/// - until that route exists (404), the older public `GET /api/categories`.
///
/// The other lists (experience ranges, delivery times, professions) have
/// no endpoint yet and stay local. When no list can be read, the local
/// list is used so sign-up is never blocked.
class ApiDesignerCatalogRepository extends MockDesignerCatalogRepository {
  const ApiDesignerCatalogRepository(this._api);

  final ApiClient _api;

  static const _routes = ['/api/categories/designer', '/api/categories'];

  @override
  Future<List<String>> loadCategories() async {
    for (final route in _routes) {
      try {
        final names = namesOf(await _api.get(route, auth: false));
        if (names.isNotEmpty) return names;
      } catch (_) {
        // Try the next route, then the local list below.
      }
    }
    return super.loadCategories();
  }

  /// Names from `{ categories: [...] }`, `{ data: [...] }` or a plain
  /// list; each item a name or `{ id, name }`.
  static List<String> namesOf(Object? json) {
    final items = switch (json) {
      final List l => l,
      final Map<String, dynamic> m =>
        (m['categories'] ?? m['data']) as List? ?? const [],
      _ => const [],
    };
    return [
      for (final c in items)
        if (c is String)
          c.trim()
        else if (c is Map<String, dynamic>)
          ApiMap(c).str(['name', 'title', 'label']).trim(),
    ].where((n) => n.isNotEmpty).toList();
  }
}
