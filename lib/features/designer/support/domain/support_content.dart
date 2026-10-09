/// Help & Support content. Everything here is managed by the admin panel
/// (numbers, hours, topics, articles), so it is loaded from the backend and
/// never written into the screens.
class SupportContent {
  const SupportContent({
    required this.phone,
    required this.phoneLabel,
    required this.hours,
    required this.hoursNote,
    required this.email,
    required this.checklistIntro,
    required this.checklist,
    required this.topics,
    required this.featuredArticles,
  });

  /// Number shown and dialled, e.g. "+91 1800 123 4567".
  final String phone;

  /// Line under the number, e.g. "Toll Free (India)".
  final String phoneLabel;

  /// e.g. "Monday – Saturday, 9:00 AM – 7:00 PM (IST)".
  final String hours;

  /// e.g. "Closed on Sundays and public holidays." Empty = hidden.
  final String hoursNote;

  /// Address used by the "Contact Support" button. Empty = button hidden.
  final String email;

  /// "Helpful Information" card. Hidden when [checklist] is empty.
  final String checklistIntro;
  final List<String> checklist;

  final List<SupportTopic> topics;

  /// Short list under "Related Articles".
  final List<ArticleSummary> featuredArticles;
}

/// One row of "Common Support Topics".
class SupportTopic {
  const SupportTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Icon key chosen in the admin panel ("calendar", "store", …). Unknown
  /// keys fall back to a help icon in the app.
  final String icon;
}

/// Title-only article, for lists.
class ArticleSummary {
  const ArticleSummary({required this.id, required this.title, this.topicId});

  final String id;
  final String title;
  final String? topicId;
}

/// A full help article (Figma 125:1324).
class SupportArticle {
  const SupportArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.updatedAt,
    required this.steps,
    this.tip,
  });

  final String id;
  final String title;
  final String summary;
  final DateTime updatedAt;
  final List<ArticleStep> steps;

  /// "Good to Know" box; `null` = hidden.
  final String? tip;
}

class ArticleStep {
  const ArticleStep({required this.title, required this.body});

  final String title;
  final String body;
}

/// Source of help content. The mock is swapped for the real API (filled by
/// the admin panel) without touching the screens.
abstract interface class SupportRepository {
  Future<SupportContent> loadSupportContent();

  /// All articles, or only those of [topicId].
  Future<List<ArticleSummary>> loadArticles({String? topicId});

  /// `null` when the article was removed.
  Future<SupportArticle?> loadArticle(String id);

  /// "Was this article helpful?" answer.
  Future<void> sendArticleFeedback(String articleId, {required bool helpful});
}
