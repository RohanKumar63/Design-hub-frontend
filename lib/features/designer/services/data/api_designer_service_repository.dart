import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/network/api_names.dart';
import '../../catalog/data/api_designer_catalog_repository.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/designer_service.dart';
import 'mock_designer_service_repository.dart';

/// The designer's collections ("services" in code and on the server)
/// against `/api/designer/store/services`.
///
/// The server keeps one price, a free-text delivery time and no category
/// or status, so:
/// - the price sent is the lowest of the range; the list shows that price;
/// - delivery days are sent as "N days" and read back from the number;
/// - every collection shows the store's category and is active: hiding one
///   ([setActive] off) and drafts are not available yet;
/// - the category picker offers the admin's designer categories
///   ([ApiDesignerCatalogRepository.adminCategories]), never a sample list.
class ApiDesignerServiceRepository extends MockDesignerServiceRepository {
  ApiDesignerServiceRepository(this._store);

  final ApiDesignerStore _store;

  static const _path = '${ApiDesignerStore.base}/${ApiNames.collections}';

  /// A failed category load must not block the collection form: it then
  /// offers no categories ("No options available.").
  @override
  Future<List<String>> loadCategories() async {
    try {
      return await ApiDesignerCatalogRepository.adminCategories(_store.api);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<DesignerService>> loadServices() async {
    final store = await _store.load();
    final category = ApiDesignerStore.categoryOf(store);
    return [
      for (final s in store.list(ApiNames.listKeys)) _service(s, category),
    ];
  }

  @override
  Future<DesignerService> loadService(String id) async {
    final all = await loadServices();
    return all.firstWhere(
      (s) => s.id == id,
      orElse: () => throw ServiceNotFoundException(id),
    );
  }

  @override
  Future<DesignerService> setActive(String id, {required bool active}) async {
    if (!active) {
      throw const ApiException(
        400,
        'Hiding a collection is not available yet.',
      );
    }
    return loadService(id);
  }

  @override
  Future<void> deleteService(String id) =>
      _call(id, () => _store.api.delete('$_path/$id'));

  @override
  Future<DesignerService> createService(ServiceDraft draft) async {
    final body = await _body(draft);
    final json = await _sendWithPriceFallback(
      (b) => _store.api.post(_path, body: b),
      body,
    );
    return _saved(json, draft.title);
  }

  @override
  Future<DesignerService> updateService(String id, ServiceDraft draft) async {
    final body = await _body(draft);
    final json = await _call(
      id,
      () => _sendWithPriceFallback(
        (b) => _store.api.put('$_path/$id', body: b),
        body,
      ),
    );
    return _saved(json, draft.title, id: id);
  }

  Future<Object?> _sendWithPriceFallback(
    Future<Object?> Function(Map<String, dynamic> body) send,
    Map<String, dynamic> body,
  ) async {
    try {
      return await send(body);
    } on ApiException catch (e) {
      final m = e.message.toLowerCase();
      final rejectedField =
          m.contains('pricemax') ||
          m.contains('not allowed') ||
          m.contains('unknown field') ||
          (m.contains('allowed') && m.contains('field'));
      if ((e.status == 400 || e.status == 422) &&
          rejectedField &&
          body.containsKey('priceMax')) {
        final fallback = Map<String, dynamic>.from(body)..remove('priceMax');
        return await send(fallback);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _body(ServiceDraft d) async => {
    'title': d.title,
    'description': d.description,
    'price': d.price.toStringAsFixed(2),
    if (d.priceMax case final max?) 'priceMax': max.toStringAsFixed(2),
    'deliveryTime': '${d.deliveryDays} days',
    'images': [
      for (final id in await _store.imageIds(
        '${ApiDesignerStore.base}/${ApiNames.collectionImages}',
        d.images,
      ))
        {'imageId': id},
    ],
  };

  /// The saved collection from the answer, or from the list when the
  /// answer has no usable body.
  Future<DesignerService> _saved(
    Object? json,
    String title, {
    String? id,
  }) async {
    if (json is Map<String, dynamic>) {
      final m = ApiNames.wrapperKeys.fold(ApiMap(json), (m, k) => m.unwrap(k));
      if (m.strOrNull(ApiNames.idKeys) != null) {
        return _service(m, ApiDesignerStore.categoryOf(await _store.load()));
      }
    }
    final all = await loadServices();
    return all.lastWhere(
      (s) => id != null ? s.id == id : s.title == title,
      orElse: () => all.last,
    );
  }

  static Future<T> _call<T>(String id, Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.status == 404) throw ServiceNotFoundException(id);
      rethrow;
    }
  }

  static DesignerService _service(ApiMap m, String category) {
    final photos = [
      for (final i in m.list(['images'])) imageOf(i).url,
    ];
    final price = m.number(['price', 'priceInr']);
    final rawMax = m.number(['priceMax', 'priceTo', 'maxPrice', 'price_max']);
    return DesignerService(
      id: m.str(ApiNames.idKeys),
      title: m.str(['title', 'name']),
      description: m.str(['description']),
      price: price,
      priceMax: rawMax > price ? rawMax : price,
      deliveryDays:
          int.tryParse(
            RegExp(r'\d+').firstMatch(m.str(['deliveryTime']))?.group(0) ?? '',
          ) ??
          0,
      category: m.str(['category'], category),
      status: ServiceStatus.active,
      imageUrl: photos.firstOrNull,
      photoUrls: photos,
    );
  }
}
