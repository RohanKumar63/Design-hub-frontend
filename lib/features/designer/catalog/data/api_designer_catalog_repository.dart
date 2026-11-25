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
/// no endpoint yet and stay local. Categories are never a sample list: no
/// admin categories → an empty list (the picker says "No options
/// available."); a server or network error is thrown (the screen says
/// "Could not load…").
class ApiDesignerCatalogRepository extends MockDesignerCatalogRepository {
  const ApiDesignerCatalogRepository(this._api);

  final ApiClient _api;

  static const _routes = ['/api/categories/designer', '/api/categories'];

  @override
  Future<List<String>> loadCategories() => adminCategories(_api);

  /// The admin's designer categories (shared with collections).
  static Future<List<String>> adminCategories(ApiClient api) async {
    Object? error;
    for (final route in _routes) {
      try {
        final names = namesOf(await api.get(route, auth: false));
        if (names.isNotEmpty) return names;
      } on ApiException catch (e) {
        if (e.status != 404) error = e;
      } catch (e) {
        error = e;
      }
    }
    if (error != null) throw error;
    return const [];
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
