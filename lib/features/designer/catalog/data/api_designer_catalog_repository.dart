import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import 'mock_designer_catalog_repository.dart';

/// Design categories from the admin's list (`GET /api/categories`: public,
/// only switched-on categories, in the admin's order), so sign-up, store
/// setup and collections offer what the admin panel manages.
///
/// The other lists (experience ranges, delivery times, professions) have
/// no endpoint yet and stay local. When the categories call fails, the
/// local list is used so sign-up is never blocked.
class ApiDesignerCatalogRepository extends MockDesignerCatalogRepository {
  const ApiDesignerCatalogRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<String>> loadCategories() async {
    try {
      final json = await _api.get('/api/categories', auth: false);
      final items = json is List
          ? json
          : (json as Map<String, dynamic>)['categories'] as List? ??
                json['data'] as List? ??
                const [];
      final names = [
        for (final c in items)
          if (c is String)
            c
          else if (c is Map<String, dynamic>)
            ApiMap(c).str(['name', 'title', 'label']),
      ].where((n) => n.trim().isNotEmpty).toList();
      if (names.isNotEmpty) return names;
    } catch (_) {
      // Fall back to the local list below.
    }
    return super.loadCategories();
  }
}
