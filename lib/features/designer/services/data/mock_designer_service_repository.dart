import '../../../../core/mock/fake_delay.dart';
import '../domain/designer_service.dart';

/// In-memory fixtures with a fake delay. Changes (toggle, delete) last until
/// the app restarts. [simulateError] makes every call fail.
class MockDesignerServiceRepository implements DesignerServiceRepository {
  const MockDesignerServiceRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _blurb =
      'Custom high-quality design with premium materials and custom finishing.';

  static final List<DesignerService> _services = [
    const DesignerService(
      id: 's1',
      title: 'Bridal Lehenga Design',
      description: _blurb,
      price: 15000,
      deliveryDays: 7,
      category: 'Custom Design',
      status: ServiceStatus.active,
      imageUrl: 'assets/mock/designer_service_1.jpg',
    ),
    const DesignerService(
      id: 's2',
      title: 'Custom Saree Design',
      description: _blurb,
      price: 8000,
      deliveryDays: 5,
      category: 'Custom Design',
      status: ServiceStatus.active,
      imageUrl: 'assets/mock/designer_service_2.jpg',
    ),
    const DesignerService(
      id: 's3',
      title: 'Blouse Design',
      description: _blurb,
      price: 3500,
      deliveryDays: 3,
      category: 'Custom Design',
      status: ServiceStatus.active,
      imageUrl: 'assets/mock/designer_service_3.jpg',
    ),
    const DesignerService(
      id: 's4',
      title: 'Evening Gown Design',
      description: _blurb,
      price: 12000,
      deliveryDays: 7,
      category: 'Custom Design',
      status: ServiceStatus.inactive,
      imageUrl: 'assets/mock/designer_service_4.jpg',
    ),
    const DesignerService(
      id: 's5',
      title: 'Indo-Western Fusion Outfit',
      description: 'Contemporary silhouettes with traditional embroidery.',
      price: 9500,
      deliveryDays: 6,
      category: 'Custom Design',
      status: ServiceStatus.active,
      imageUrl: 'assets/mock/service_1.png',
    ),
    const DesignerService(
      id: 's6',
      title: 'Lehenga Alteration',
      description: 'Fit adjustments, hemming and re-embellishment.',
      price: 1500,
      deliveryDays: 2,
      category: 'Alteration',
      status: ServiceStatus.active,
      imageUrl: 'assets/mock/service_2.png',
    ),
    const DesignerService(
      id: 's7',
      title: 'Sherwani Design',
      description: 'Made-to-measure sherwani with hand-finished details.',
      price: 18000,
      deliveryDays: 10,
      category: 'Custom Design',
      status: ServiceStatus.inactive,
      imageUrl: 'assets/mock/service_3.png',
    ),
    const DesignerService(
      id: 's8',
      title: 'Reception Gown',
      description: 'Draft: add photos and a description before publishing.',
      price: 20000,
      deliveryDays: 10,
      category: 'Custom Design',
      status: ServiceStatus.draft,
    ),
  ];

  Future<void> _guard([int ms = 500]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<List<DesignerService>> loadServices() async {
    await _guard();
    return simulateEmpty ? const [] : List.unmodifiable(_services);
  }

  @override
  Future<DesignerService> setActive(String id, {required bool active}) async {
    await _guard(300);
    final i = _services.indexWhere((s) => s.id == id);
    if (i < 0) throw StateError('Unknown service $id');
    final updated = _services[i].copyWith(
      status: active ? ServiceStatus.active : ServiceStatus.inactive,
    );
    _services[i] = updated;
    return updated;
  }

  @override
  Future<void> deleteService(String id) async {
    await _guard(300);
    _services.removeWhere((s) => s.id == id);
  }
}
