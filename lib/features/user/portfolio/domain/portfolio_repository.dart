import 'portfolio_models.dart';

/// Source of a designer's portfolio. The mock is swapped for the real API
/// later without touching the screens.
abstract interface class PortfolioRepository {
  Future<List<PortfolioCollection>> loadCollections(String designerId);

  /// Throws when [collectionId] does not exist.
  Future<PortfolioCollection> loadCollection(
    String designerId,
    String collectionId,
  );
}
