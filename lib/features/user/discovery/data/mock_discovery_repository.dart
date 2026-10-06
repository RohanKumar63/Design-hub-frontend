import '../../../../core/mock/fake_delay.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';

/// Local fixtures with a fake delay. Toggle [simulateError] / [simulateEmpty]
/// to see the error and empty states.
class MockDiscoveryRepository implements DiscoveryRepository {
  const MockDiscoveryRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _reels = [
    ReelPreview(
      id: 'r1',
      title: 'Bridal lehenga',
      designerName: 'Dhan Mill',
      thumbnailUrl: 'assets/images/reel_1.png',
      views: 12400,
    ),
    ReelPreview(
      id: 'r2',
      title: 'Ivory gown',
      designerName: 'Tarun Tahiliani',
      thumbnailUrl: 'assets/images/reel_2.png',
      views: 8700,
    ),
    ReelPreview(
      id: 'r3',
      title: 'Emerald saree',
      designerName: 'Anita Dongre',
      thumbnailUrl: 'assets/images/reel_3.png',
      views: 15200,
    ),
    ReelPreview(
      id: 'r4',
      title: 'Festive edit',
      designerName: 'Dhan Mill',
      thumbnailUrl: 'assets/images/reel_4.png',
      views: 9300,
    ),
  ];

  static const _top = [
    DesignerSummary(
      id: 'd1',
      name: 'Dhan Mill',
      city: 'New Delhi, India',
      rating: 4.8,
      reviewCount: 128,
      distanceKm: 2.4,
      tags: ['Bridal', 'Lehenga', 'Custom Design'],
      imageUrl: 'assets/images/designer_1.png',
    ),
    DesignerSummary(
      id: 'd2',
      name: 'Tarun Tahiliani',
      city: 'Mumbai, India',
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      tags: ['Indo-Western', 'Fusion', 'Party Wear'],
      imageUrl: 'assets/images/designer_2.png',
    ),
    DesignerSummary(
      id: 'd3',
      name: 'Anita Dongre',
      city: 'Bangalore, India',
      rating: 4.7,
      reviewCount: 112,
      distanceKm: 2.8,
      tags: ['Pret Wear', 'Saree'],
      imageUrl: 'assets/images/designer_3.png',
    ),
  ];

  static const _nearby = [
    DesignerSummary(
      id: 'n1',
      name: 'Studio Aarna',
      city: 'Bangalore, India',
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      tags: ['Indo-Western', 'Fusion', 'Party Wear'],
      imageUrl: 'assets/images/shop_thumb.png',
    ),
    DesignerSummary(
      id: 'n2',
      name: 'Maison Veda',
      city: 'Bangalore, India',
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      tags: ['Indo-Western', 'Fusion', 'Party Wear'],
      imageUrl: 'assets/images/shop_thumb.png',
    ),
    DesignerSummary(
      id: 'n3',
      name: 'Atelier Rang',
      city: 'Bangalore, India',
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      tags: ['Indo-Western', 'Fusion', 'Party Wear'],
      imageUrl: 'assets/images/shop_thumb.png',
    ),
  ];

  @override
  Future<HomeFeed> loadHomeFeed({required String city}) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) {
      return const HomeFeed(reels: [], topDesigners: [], nearbyDesigners: []);
    }
    return const HomeFeed(
      reels: _reels,
      topDesigners: _top,
      nearbyDesigners: _nearby,
    );
  }
}
