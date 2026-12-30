import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/network/api_names.dart';
import '../../../../core/session/session.dart';
import '../../../../core/state/data_refresh.dart';
import '../../catalog/data/api_designer_catalog_repository.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/designer_service.dart';
import 'mock_designer_service_repository.dart';

/// The designer's collections ("services" in code and on the server)
/// against `/api/designer/store/services`.
///
/// The server keeps one price, a free-text delivery time and optional status
/// (`isActive` / `status`), so:
/// - the price sent is the lowest of the range (plus `priceMax` when accepted);
/// - delivery days are sent as "N days" and read back from the number;
/// - every collection shows the store's category and reads `isActive`/`status`
///   from the server, falling back to device-scoped visibility storage when the
///   backend status route/field is not deployed yet;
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
    final (store, hiddenIds) = await (
      _store.load(),
      _loadLocalHiddenIds(),
    ).wait;
    final category = ApiDesignerStore.categoryOf(store);
    return [
      for (final s in store.list(ApiNames.listKeys))
        _service(s, category, hiddenIds: hiddenIds),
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
    final existing = await loadService(id);
    final payload = {'isActive': active, 'status': active ? 'active' : 'inactive'};
    try {
      Object? json;
      try {
        json = await _store.api.patch('$_path/$id', body: payload);
      } on ApiException catch (e) {
        if (e.status == 404 || e.status == 405) {
          json = await _store.api.patch('$_path/$id/status', body: payload);
        } else {
          rethrow;
        }
      }
      await _setLocalHidden(id, hidden: !active);
      DataRefresh.instance.trigger();
      if (json is Map<String, dynamic>) {
        final m = ApiNames.wrapperKeys.fold(
          ApiMap(json),
          (m, k) => m.unwrap(k),
        );
        if (m.strOrNull(ApiNames.idKeys) != null &&
            (m.any(['isActive', 'active', 'status']) != null)) {
          return _service(m, existing.category);
        }
      }
      return existing.copyWith(
        status: active ? ServiceStatus.active : ServiceStatus.inactive,
      );
    } on ApiException catch (e) {
      if (!_isMissingStatusSupport(e)) rethrow;
      await _setLocalHidden(id, hidden: !active);
      DataRefresh.instance.trigger();
      return existing.copyWith(
        status: active ? ServiceStatus.active : ServiceStatus.inactive,
      );
    }
  }

  @override
  Future<void> deleteService(String id) async {
    await _call(id, () => _store.api.delete('$_path/$id'));
    await _setLocalHidden(id, hidden: false);
    DataRefresh.instance.trigger();
  }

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

  static DesignerService _service(
    ApiMap m,
    String category, {
    Set<String> hiddenIds = const {},
  }) {
    final id = m.str(ApiNames.idKeys);
    final photos = [
      for (final i in m.list(['images'])) imageOf(i).url,
    ];
    final price = m.number(['price', 'priceInr']);
    final rawMax = m.number(['priceMax', 'priceTo', 'maxPrice', 'price_max']);
    return DesignerService(
      id: id,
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
      status: _statusOf(m, id: id, hiddenIds: hiddenIds),
      imageUrl: photos.firstOrNull,
      photoUrls: photos,
    );
  }

  static ServiceStatus _statusOf(
    ApiMap m, {
    required String id,
    required Set<String> hiddenIds,
  }) {
    final activeFlag = m.any(['isActive', 'active']);
    if (activeFlag is bool) {
      return activeFlag ? ServiceStatus.active : ServiceStatus.inactive;
    }
    final status = m.str(['status']).trim().toLowerCase();
    return switch (status) {
      'inactive' || 'hidden' => ServiceStatus.inactive,
      'draft' => ServiceStatus.draft,
      'active' || 'published' => ServiceStatus.active,
      _ => hiddenIds.contains(id)
          ? ServiceStatus.inactive
          : ServiceStatus.active,
    };
  }

  static bool _isMissingStatusSupport(ApiException e) {
    if (e.status == 404 || e.status == 405) return true;
    if (e.status != 400 && e.status != 422) return false;
    final msg = e.message.toLowerCase();
    return msg.contains('isactive') ||
        msg.contains('status') ||
        msg.contains('not allowed') ||
        msg.contains('unknown field') ||
        msg.contains('allowed');
  }

  static String? get _hiddenPrefsKey {
    final id = (Session.user?.designerId ?? Session.user?.id)?.trim() ?? '';
    return id.isEmpty ? null : 'designer_hidden_services_v1_$id';
  }

  static Future<Set<String>> _loadLocalHiddenIds() async {
    final key = _hiddenPrefsKey;
    if (key == null) return const {};
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return {for (final item in decoded) '$item'};
      }
    } catch (_) {}
    return const {};
  }

  static Future<void> _setLocalHidden(String id, {required bool hidden}) async {
    final key = _hiddenPrefsKey;
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = Set<String>.from(await _loadLocalHiddenIds());
      if (hidden) {
        current.add(id);
      } else {
        current.remove(id);
      }
      await prefs.setString(key, jsonEncode(current.toList()));
    } catch (_) {}
  }
}
