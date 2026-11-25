import '../../../../core/media/memory_images.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../content/domain/content_models.dart';
import '../domain/designer_service.dart';

/// The signed-in designer's services, read and edited straight in
/// [MockBackend], so Manage Services, the store page customers see and the
/// booking page always list the same services. Customers only see active
/// ones. [simulateError] makes every call fail.
class MockDesignerServiceRepository implements DesignerServiceRepository {
  const MockDesignerServiceRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  List<MockService> get _rows =>
      MockBackend.designer(MockBackend.currentDesignerId)!.services;

  Future<void> _guard([int ms = 500]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  int _indexOf(String id) {
    final i = _rows.indexWhere((s) => s.id == id);
    if (i < 0) throw ServiceNotFoundException(id);
    return i;
  }

  @override
  Future<List<DesignerService>> loadServices() async {
    await _guard();
    if (simulateEmpty) return const [];
    return [for (final s in _rows) toDomain(s)];
  }

  @override
  Future<DesignerService> loadService(String id) async {
    await _guard(300);
    return toDomain(_rows[_indexOf(id)]);
  }

  @override
  Future<List<String>> loadCategories() async {
    await _guard(150);
    return MockBackend.serviceCategories;
  }

  @override
  Future<DesignerService> setActive(String id, {required bool active}) async {
    await _guard(300);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    _rows[i] = _with(_rows[i], status: active ? 'active' : 'inactive');
    return toDomain(_rows[i]);
  }

  @override
  Future<void> deleteService(String id) async {
    await _guard(300);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    _rows.removeAt(i);
  }

  @override
  Future<DesignerService> createService(ServiceDraft draft) async {
    await _guard(700);
    _check(draft);
    if (_rows.length >= maxStoreServices) throw const ServiceLimitException();
    final designerId = MockBackend.currentDesignerId;
    final row = _row(MockBackend.newId(designerId, 'service'), draft);
    MockBackend.beforeChange();
    _rows.add(row);
    return toDomain(row);
  }

  @override
  Future<DesignerService> updateService(String id, ServiceDraft draft) async {
    await _guard(700);
    _check(draft);
    final i = _indexOf(id);
    final old = _rows[i];
    final row = _row(id, draft, keep: old);
    MockBackend.beforeChange();
    _rows[i] = row;
    return toDomain(row);
  }

  // ---- "Server" rules and mapping ----

  static void _check(ServiceDraft d) {
    if (d.title.trim().isEmpty || d.title.length > maxServiceTitle) {
      throw ArgumentError('Invalid title');
    }
    if (d.description.trim().isEmpty ||
        d.description.length > maxServiceDescription) {
      throw ArgumentError('Invalid description');
    }
    if (d.price < minServicePrice ||
        (d.priceMax != null && d.priceMax! < d.price) ||
        d.deliveryDays <= 0 ||
        d.deliveryDays > maxDeliveryDays) {
      throw ArgumentError('Invalid price or delivery time');
    }
    if (d.images.length > maxServiceImages) {
      throw ArgumentError('Too many images');
    }
  }

  /// Picked photos are "uploaded" to [MemoryImages]; the first is the cover.
  static MockService _row(String id, ServiceDraft d, {MockService? keep}) {
    final urls = [
      for (final m in d.images)
        switch (m) {
          RemoteMedia(:final url) => url,
          LocalMedia(:final image) => MemoryImages.put(image.bytes),
        },
    ];
    final status = d.publish
        ? 'active'
        : (keep?.status == 'inactive' ? 'inactive' : 'draft');
    return MockService(
      id,
      d.title.trim(),
      d.price,
      d.deliveryDays,
      urls.firstOrNull ?? '',
      priceMax: d.priceMax ?? d.price,
      description: d.description.trim(),
      // Customers' "About this Service" keeps any longer text it had.
      about: keep?.about ?? '',
      iconKey: keep?.iconKey ?? '',
      photoUrls: urls,
      category: d.category,
      status: status,
    );
  }

  static MockService _with(MockService s, {required String status}) =>
      MockService(
        s.id,
        s.title,
        s.price,
        s.days,
        s.imageUrl,
        priceMax: s.priceMax,
        description: s.description,
        about: s.about,
        iconKey: s.iconKey,
        photoUrls: s.photoUrls,
        category: s.category,
        status: status,
      );

  /// Backend row → designer-side model.
  static DesignerService toDomain(MockService row) {
    final s = MockBackend.serviceDetails(row);
    return DesignerService(
      id: s.id,
      title: s.title,
      description: row.description.isNotEmpty ? row.description : s.description,
      price: s.price,
      priceMax: s.priceMax,
      deliveryDays: s.days,
      category: row.category.isNotEmpty ? row.category : _category(s.iconKey),
      status: switch (row.status) {
        'inactive' => ServiceStatus.inactive,
        'draft' => ServiceStatus.draft,
        _ => ServiceStatus.active,
      },
      imageUrl: s.imageUrl.isEmpty ? null : s.imageUrl,
      photoUrls: row.photoUrls.isNotEmpty
          ? row.photoUrls
          : [if (s.imageUrl.isNotEmpty) s.imageUrl],
    );
  }

  /// Category for older rows that only have a kind.
  static String _category(String iconKey) => switch (iconKey) {
    'bridal' => 'Bridal Wear',
    'festive' => 'Festive Wear',
    'blouse' => 'Blouse Design',
    'menswear' => 'Menswear',
    'fabric' => 'Fabric & Styling',
    _ => 'Custom Design',
  };
}
