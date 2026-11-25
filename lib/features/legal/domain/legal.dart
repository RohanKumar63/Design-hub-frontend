/// Legal pages: customers and designers each have their own Terms &
/// Conditions and Privacy Policy.
enum LegalDoc {
  terms('terms', 'Terms & Conditions'),
  privacy('privacy', 'Privacy Policy'),
  designerTerms('designer-terms', 'Terms & Conditions'),
  designerPrivacy('designer-privacy', 'Privacy Policy');

  const LegalDoc(this.slug, this.title);

  /// Used in the route, `/legal/<slug>`.
  final String slug;
  final String title;

  bool get forDesigners => this == designerTerms || this == designerPrivacy;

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
