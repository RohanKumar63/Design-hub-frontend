import '../../content/domain/content_models.dart';

/// Most pictures a designer can keep in their portfolio.
const maxPortfolioImages = 10;
const maxPortfolioTitle = 100;
const maxPortfolioDescription = 500;

/// One portfolio category (= one collection customers browse).
class PortfolioCategory {
  const PortfolioCategory({required this.id, required this.label});

  final String id;
  final String label;
}

/// One picture in the designer's portfolio (Figma 125:994 tile).
class PortfolioImage {
  const PortfolioImage({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.position,
    this.description = '',
    this.tags = const [],
    this.visible = true,
  });

  final String id;
  final String title;
  final PortfolioCategory category;
  final String? imageUrl;

  /// 1-based place in the portfolio ("Display Order").
  final int position;
  final String description;
  final List<String> tags;

  /// Shown to clients ("Show in Portfolio").
  final bool visible;
}

/// What the Add / Edit Portfolio Image form sends (Figma 108:4).
class PortfolioImageDraft {
  const PortfolioImageDraft({
    required this.image,
    required this.title,
    required this.categoryId,
    required this.description,
    required this.position,
    this.tags = const [],
    this.visible = true,
  });

  final DraftMedia image;
  final String title;
  final String categoryId;
  final String description;

  /// 1-based; the server moves the picture there.
  final int position;
  final List<String> tags;
  final bool visible;
}

/// The picture was deleted elsewhere or is not this designer's.
class PortfolioImageNotFoundException implements Exception {
  const PortfolioImageNotFoundException(this.id);

  final String id;
}

/// The portfolio already holds [maxPortfolioImages] pictures.
class PortfolioFullException implements Exception {
  const PortfolioFullException();
}

/// The signed-in designer's portfolio (`/me/portfolio`). Mock now, API later.
abstract interface class DesignerPortfolioRepository {
  /// In display order.
  Future<List<PortfolioImage>> loadPortfolio();
  Future<PortfolioImage> loadImage(String id);
  Future<List<PortfolioCategory>> loadCategories();

  /// Throws [PortfolioFullException] at [maxPortfolioImages].
  Future<PortfolioImage> createImage(PortfolioImageDraft draft);
  Future<PortfolioImage> updateImage(String id, PortfolioImageDraft draft);
  Future<void> deleteImage(String id);
  Future<void> setVisible(String id, {required bool visible});

  /// Moves a picture to [position] (1-based), e.g. after a drag.
  Future<void> moveImage(String id, int position);
}
