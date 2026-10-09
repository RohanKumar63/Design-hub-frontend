import '../../../../core/mock/fake_delay.dart';
import '../../discovery/data/mock_discovery_repository.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_repository.dart';

/// One full fixture (Aarna Couture). Ids from the mock search results reuse
/// it with their own name, rating and distance so the page matches the card
/// that was tapped. Toggle [simulateError] to see the error state.
class MockDesignerRepository implements DesignerRepository {
  const MockDesignerRepository({this.simulateError = false});

  final bool simulateError;

  static const _reels = [
    DesignerReel(
      id: 'dr1',
      title: 'A bridal look for forever',
      tag: 'Bridal',
      views: 12400,
      thumbnailUrl: 'assets/mock/designer_reel_1.png',
    ),
    DesignerReel(
      id: 'dr2',
      title: 'Crafted with care',
      tag: 'Behind the Scenes',
      views: 8700,
      thumbnailUrl: 'assets/mock/designer_reel_2.png',
    ),
    DesignerReel(
      id: 'dr3',
      title: 'Real Brides Real Stories',
      tag: 'Client Stories',
      views: 24100,
      thumbnailUrl: 'assets/mock/designer_reel_3.png',
    ),
    DesignerReel(
      id: 'dr4',
      title: 'Behind the Scenes',
      tag: 'Behind the Scenes',
      views: 6300,
      thumbnailUrl: 'assets/mock/designer_reel_4.png',
    ),
    DesignerReel(
      id: 'dr5',
      title: 'New Collection Alert',
      tag: 'Bridal',
      views: 18900,
      thumbnailUrl: 'assets/mock/designer_reel_5.png',
    ),
    DesignerReel(
      id: 'dr6',
      title: 'Saree Elegance Never Fades',
      tag: 'Saree',
      views: 11200,
      thumbnailUrl: 'assets/mock/designer_reel_6.png',
    ),
    DesignerReel(
      id: 'dr7',
      title: 'Traditional look',
      tag: 'Bridal',
      views: 9100,
      thumbnailUrl: 'assets/mock/designer_reel_7.png',
    ),
    DesignerReel(
      id: 'dr8',
      title: 'From Sketch to Reality',
      tag: 'Behind the Scenes',
      views: 7400,
      thumbnailUrl: 'assets/mock/designer_reel_8.png',
    ),
    DesignerReel(
      id: 'dr9',
      title: 'Traditional Meets Modern',
      tag: 'Saree',
      views: 5600,
      thumbnailUrl: 'assets/mock/designer_reel_9.png',
    ),
  ];

  static DesignerProfile _base({
    required String id,
    String name = 'Aarna Couture',
    double rating = 4.8,
    int reviewCount = 120,
    double distanceKm = 1.2,
    String area = 'Indiranagar, Bangalore',
  }) {
    final today = DateTime.now();
    return DesignerProfile(
      id: id,
      name: name,
      isVerified: true,
      rating: rating,
      reviewCount: reviewCount,
      distanceKm: distanceKm,
      area: area,
      bio:
          'Bridal, festive and contemporary wear designed for your special '
          'moments.',
      bannerUrl: 'assets/mock/aarna_storefront.png',
      categories: const [
        'Bridal Wear',
        'Custom Design',
        'Festive Wear',
        'Occasion Wear',
      ],
      opensAt: DateTime(today.year, today.month, today.day, 10),
      closesAt: DateTime(today.year, today.month, today.day, 20),
      address: '12th Main Road, Indiranagar, Bangalore - 560038',
      driveMinutes: 5,
      promoUrl: 'assets/mock/aarna_promo.png',
      services: const [
        DesignerService(
          id: 'sv1',
          title: 'Bridal Lehenga',
          price: 15000,
          turnaroundDays: 7,
          imageUrl: 'assets/mock/service_1.png',
        ),
        DesignerService(
          id: 'sv2',
          title: 'Custom Saree',
          price: 8000,
          turnaroundDays: 5,
          imageUrl: 'assets/mock/service_2.png',
        ),
        DesignerService(
          id: 'sv3',
          title: 'Blouse Design',
          price: 3000,
          turnaroundDays: 3,
          imageUrl: 'assets/mock/service_3.png',
        ),
      ],
      portfolio: const [
        PortfolioItem(
          id: 'p1',
          collectionId: 'bridal',
          title: 'Bridal Collection',
          imageUrl: 'assets/mock/portfolio_1.png',
        ),
        PortfolioItem(
          id: 'p2',
          collectionId: 'bridal',
          title: 'Lehenga Sets',
          imageUrl: 'assets/mock/portfolio_2.png',
        ),
        PortfolioItem(
          id: 'p3',
          collectionId: 'saree',
          title: 'Sarees',
          imageUrl: 'assets/mock/portfolio_3.png',
        ),
        PortfolioItem(
          id: 'p4',
          collectionId: 'custom',
          title: 'Menswear',
          imageUrl: 'assets/mock/portfolio_4.png',
        ),
      ],
      reels: _reels,
    );
  }

  @override
  Future<DesignerProfile> loadProfile(String id) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    for (final d in MockDiscoveryRepository.searchResults) {
      if (d.id == id) {
        return _base(
          id: id,
          name: d.name,
          rating: d.rating,
          reviewCount: d.reviewCount,
          distanceKm: d.distanceKm,
          area: d.city,
        );
      }
    }
    return _base(id: id);
  }
}
