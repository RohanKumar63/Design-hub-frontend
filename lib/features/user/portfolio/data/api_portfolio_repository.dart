import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../designer/portfolio/domain/designer_portfolio.dart';
import '../../designer_profile/data/api_designer_repository.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

/// A store's portfolio by category (Collection on screen: Saree, Bridal…)
/// from the server, for the store's Collection page and a category's
/// gallery:
/// - the signed-in designer's own store: their categories
///   ([DesignerPortfolioRepository], `GET /api/designer/store`);
/// - another store: `portfolio` of `GET /api/stores/{designerId}`
///   (STORE_FEED_GUIDE §5); no route yet (404) = no categories.
///
/// Categories without photos are not shown.
class ApiPortfolioRepository implements PortfolioRepository {
  ApiPortfolioRepository(this._api, this._own);

  final ApiClient _api;
  final DesignerPortfolioRepository _own;

  @override
  Future<List<PortfolioCollection>> loadCollections(String designerId) async {
    final all = ApiDesignerRepository.isOwn(designerId)
        ? [for (final c in await _own.loadCategories()) _fromCategory(c)]
        : await _public(designerId);
    return [
      for (final c in all)
        if (c.photoUrls.isNotEmpty) c,
    ];
  }

  @override
  Future<PortfolioCollection> loadCollection(
    String designerId,
    String collectionId,
  ) async {
    final all = await loadCollections(designerId);
    return all.firstWhere(
      (c) => c.id == collectionId,
      orElse: () => throw PortfolioCategoryNotFoundException(collectionId),
    );
  }

  static PortfolioCollection _fromCategory(PortfolioCategory c) =>
      PortfolioCollection(
        id: c.id,
        title: c.title,
        photoCount: c.photoCount,
        coverUrl: c.coverUrl,
        photoUrls: c.photoUrls,
      );

  Future<List<PortfolioCollection>> _public(String designerId) async {
    final Object? json;
    try {
      json = await _api.get('/api/stores/$designerId');
    } on ApiException catch (e) {
      if (e.status == 404) return const [];
      rethrow;
    }
    if (json is! Map<String, dynamic>) return const [];
    return [
      for (final cat in ApiMap(
        json,
      ).unwrap('data').unwrap('store').list(['portfolio']))
        if (cat.str(['id', 'category']) case final id when id.isNotEmpty)
          () {
            final urls = [
              for (final img in cat.list(['images']))
                if (img.str(['url']) case final u when u.isNotEmpty) u,
            ];
            return PortfolioCollection(
              id: id,
              title: cat.str(['category', 'title']),
              photoCount: urls.length,
              coverUrl: urls.firstOrNull,
              photoUrls: urls,
            );
          }(),
    ];
  }
}
