import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/store_location.dart';
import 'mock_store_location_repository.dart';

/// The designer's store location against
/// `GET` / `PUT /api/designer/store/location`:
/// `{ storeName, addressLine, landmark, area, city, pincode, latitude,
/// longitude }` (also read inside `location` or `data`). The pin is what
/// customer distances and Get Directions use, so it must reach the server.
///
/// While the route answers 404:
/// - [load] fills the form from the store's own address
///   (`GET /api/designer/store` → `basicInfo.studioAddress` / `city`),
///   or from what was saved on this phone;
/// - [save] keeps the location on this phone only (the mock), so the form
///   still works and the next save sends it once the route exists.
///
/// [detect] (GPS) needs no server and comes from the mock.
class ApiStoreLocationRepository extends MockStoreLocationRepository {
  ApiStoreLocationRepository(this._store);

  final ApiDesignerStore _store;

  ApiClient get _api => _store.api;

  static const _path = '${ApiDesignerStore.base}/location';

  @override
  Future<StoreLocation> load() async {
    try {
      final json = await _api.get(_path);
      if (json is Map<String, dynamic>) {
        return _fromJson(
          ApiMap(json).unwrap('data').unwrap('location'),
          await _storeName(),
        );
      }
    } on ApiException catch (e) {
      if (e.status != 404) throw StoreLocationException(e.message);
    }
    return _fallback();
  }

  @override
  Future<StoreLocation> save(StoreLocation location) async {
    MockStoreLocationRepository.validate(location);
    try {
      final json = await _api.put(
        _path,
        body: {
          'addressLine': location.addressLine.trim(),
          'landmark': location.landmark.trim(),
          'area': location.area.trim(),
          'city': location.city.trim(),
          'pincode': location.pincode.trim(),
          'latitude': location.latitude,
          'longitude': location.longitude,
        },
      );
      // Keep a copy on the phone too (the mock's store row and form).
      await super.save(location);
      if (json is Map<String, dynamic>) {
        final m = ApiMap(json).unwrap('data').unwrap('location');
        if (m.str(['city']).isNotEmpty) {
          return _fromJson(m, location.storeName);
        }
      }
      return location;
    } on ApiException catch (e) {
      if (e.status != 404) throw StoreLocationException(e.message);
      // No route yet: kept on this phone.
      return super.save(location);
    }
  }

  /// No location route: what this phone saved, else the store's address.
  Future<StoreLocation> _fallback() async {
    if (savedOnPhone case final saved?) return saved;
    try {
      final s = await _store.load();
      final info = s.unwrap('basicInfo');
      String text(List<String> keys) =>
          info.str(keys).isNotEmpty ? info.str(keys) : s.str(keys);
      return StoreLocation(
        storeName: text(['businessName', 'storeName', 'name']),
        addressLine: text(['studioAddress', 'address']),
        area: text(['area']),
        city: text(['city']),
        pincode: text(['pincode', 'postalCode']),
      );
    } catch (_) {
      return super.load();
    }
  }

  Future<String> _storeName() async {
    try {
      final s = await _store.load();
      final info = s.unwrap('basicInfo');
      return info.str(['businessName', 'storeName', 'name']);
    } catch (_) {
      return '';
    }
  }

  static StoreLocation _fromJson(ApiMap m, String storeName) {
    double? coord(String key) =>
        m.any([key]) == null ? null : m.number([key]).toDouble();
    return StoreLocation(
      storeName: m.str(['storeName', 'businessName'], storeName),
      addressLine: m.str(['addressLine', 'address', 'studioAddress']),
      landmark: m.str(['landmark']),
      area: m.str(['area']),
      city: m.str(['city']),
      pincode: m.str(['pincode', 'postalCode']),
      latitude: coord('latitude'),
      longitude: coord('longitude'),
    );
  }
}
