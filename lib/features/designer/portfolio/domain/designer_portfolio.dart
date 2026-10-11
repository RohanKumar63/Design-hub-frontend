import '../../content/domain/content_models.dart';

const maxPortfolioTitle = 60;

/// One portfolio category of the designer (Bridal, Saree, …) with its
/// pictures. Customers see the same thing as a collection on the store's
/// Portfolio page. There is no limit on categories or pictures.
class PortfolioCategory {
  const PortfolioCategory({
    required this.id,
    required this.title,
    required this.photoUrls,
  });

  final String id;
  final String title;

  /// Pictures in display order; the first is the cover.
  final List<String> photoUrls;

  String? get coverUrl => photoUrls.firstOrNull;
  int get photoCount => photoUrls.length;
}

/// The category was deleted elsewhere or is not this designer's.
class PortfolioCategoryNotFoundException implements Exception {
  const PortfolioCategoryNotFoundException(this.id);

  final String id;
}

/// The designer already has a category with this name.
class DuplicateCategoryException implements Exception {
  const DuplicateCategoryException(this.title);

  final String title;
}

/// The signed-in designer's portfolio (`/me/portfolio`). Mock now, API later.
abstract interface class DesignerPortfolioRepository {
  /// In display order.
  Future<List<PortfolioCategory>> loadCategories();
  Future<PortfolioCategory> loadCategory(String id);

  /// New category named [title] holding [images] (at least one). Throws
  /// [DuplicateCategoryException] when the name is taken.
  Future<PortfolioCategory> createCategory({
    required String title,
    required List<DraftMedia> images,
  });

  Future<PortfolioCategory> renameCategory(String id, String title);

  /// Adds [images] to the end of the category.
  Future<PortfolioCategory> addImages(String id, List<DraftMedia> images);

  Future<PortfolioCategory> removeImage(String id, String imageUrl);

  /// Removes the category and all its pictures.
  Future<void> deleteCategory(String id);
}
