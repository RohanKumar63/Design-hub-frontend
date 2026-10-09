/// One portfolio collection of a designer (Bridal, Saree, …).
class PortfolioCollection {
  const PortfolioCollection({
    required this.id,
    required this.title,
    required this.photoCount,
    required this.coverUrl,
    required this.photoUrls,
  });

  final String id;
  final String title;

  /// Total photos the designer has in this collection; [photoUrls] holds
  /// the pictures loaded so far.
  final int photoCount;

  /// Pictures from the backend (mock data may use bundled asset paths).
  final String? coverUrl;
  final List<String> photoUrls;
}
