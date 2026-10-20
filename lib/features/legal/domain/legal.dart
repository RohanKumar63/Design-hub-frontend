/// Legal pages the admin panel manages.
enum LegalDoc {
  terms('terms'),
  privacy('privacy');

  const LegalDoc(this.slug);

  /// Used in the route, `/legal/<slug>`.
  final String slug;

  static LegalDoc? fromSlug(String slug) =>
      values.where((d) => d.slug == slug).firstOrNull;
}

class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.updatedAt,
    required this.sections,
  });

  final String title;
  final DateTime updatedAt;
  final List<({String heading, String body})> sections;
}

/// `GET /legal/{slug}`.
abstract interface class LegalRepository {
  Future<LegalDocument> load(LegalDoc doc);
}
