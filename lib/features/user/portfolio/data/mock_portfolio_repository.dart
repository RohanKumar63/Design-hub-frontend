import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

/// Each designer's own collections from [MockBackend]. Unknown designers or
/// collections throw, like a 404 from the API. Toggle [simulateError] /
/// [simulateEmpty] to see the error and empty states.
class MockPortfolioRepository implements PortfolioRepository {
  const MockPortfolioRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static PortfolioCollection _map(MockCollection c) => PortfolioCollection(
    id: c.id,
    title: c.title,
    photoCount: c.photoUrls.length,
    coverUrl: c.photoUrls.isEmpty ? null : c.photoUrls.first,
    photoUrls: c.photoUrls,
  );

  MockDesigner _designer(String id) {
    final d = MockBackend.designer(id);
    if (d == null) throw StateError('Unknown designer $id');
    return d;
  }

  @override
  Future<List<PortfolioCollection>> loadCollections(String designerId) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const [];
    // A category the designer has not filled yet is not shown.
    return _designer(designerId).collections
        .where((c) => c.photoUrls.isNotEmpty)
        .map(_map)
        .toList();
  }

  @override
  Future<PortfolioCollection> loadCollection(
    String designerId,
    String collectionId,
  ) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    return _map(
      _designer(designerId).collections.firstWhere((c) => c.id == collectionId),
    );
  }
}
