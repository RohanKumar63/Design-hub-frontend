import '../../../../core/mock/fake_delay.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

/// Same portfolio for every designer. Toggle [simulateError] /
/// [simulateEmpty] to see the error and empty states.
class MockPortfolioRepository implements PortfolioRepository {
  const MockPortfolioRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _dir = 'assets/mock/portfolio';

  // Only the Bridal collection has a full set of pictures bundled; the other
  // collections show their cover.
  static final _collections = [
    PortfolioCollection(
      id: 'bridal',
      title: 'Bridal',
      photoCount: 24,
      coverUrl: '$_dir/collection_bridal.jpg',
      photoUrls: [
        for (var i = 1; i <= 12; i++)
          '$_dir/bridal_${i.toString().padLeft(2, '0')}.jpg',
      ],
    ),
    const PortfolioCollection(
      id: 'saree',
      title: 'Saree',
      photoCount: 16,
      coverUrl: '$_dir/collection_saree.jpg',
      photoUrls: ['$_dir/collection_saree.jpg'],
    ),
    const PortfolioCollection(
      id: 'festive',
      title: 'Festive Wear',
      photoCount: 18,
      coverUrl: '$_dir/collection_festive.jpg',
      photoUrls: ['$_dir/collection_festive.jpg'],
    ),
    const PortfolioCollection(
      id: 'custom',
      title: 'Custom Design',
      photoCount: 12,
      coverUrl: '$_dir/collection_custom.jpg',
      photoUrls: ['$_dir/collection_custom.jpg'],
    ),
    const PortfolioCollection(
      id: 'occasion',
      title: 'Occasion Wear',
      photoCount: 14,
      coverUrl: '$_dir/collection_occasion.jpg',
      photoUrls: ['$_dir/collection_occasion.jpg'],
    ),
    const PortfolioCollection(
      id: 'blouse',
      title: 'Blouse Designs',
      photoCount: 10,
      coverUrl: '$_dir/collection_blouse.jpg',
      photoUrls: ['$_dir/collection_blouse.jpg'],
    ),
  ];

  @override
  Future<List<PortfolioCollection>> loadCollections(String designerId) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    return simulateEmpty ? const [] : _collections;
  }

  @override
  Future<PortfolioCollection> loadCollection(
    String designerId,
    String collectionId,
  ) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    return _collections.firstWhere((c) => c.id == collectionId);
  }
}
