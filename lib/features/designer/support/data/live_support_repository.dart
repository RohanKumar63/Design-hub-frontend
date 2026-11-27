import '../../../../core/config/app_features.dart';
import '../domain/support_content.dart';
import 'mock_support_repository.dart';

/// Designer Help & Support for real-API builds: uses Flaunze's real support
/// contact details (matching LegalTexts) and hides booking topics while
/// booking is disabled.
class LiveSupportRepository extends MockSupportRepository {
  const LiveSupportRepository();

  static const _bookingArticleIds = {
    'cancel-booking',
    'manage-booking',
    'client-notified',
    'booking-history',
    'after-complete',
  };

  @override
  Future<SupportContent> loadSupportContent() async {
    final base = await super.loadSupportContent();
    final booking = AppFeatures.instance.booking;
    return SupportContent(
      phone: '+91-9818645382',
      phoneLabel: 'Support Phone (India)',
      hours: 'Monday – Saturday, 10:00 AM – 7:00 PM (IST)',
      hoursNote: base.hoursNote,
      email: 'help@flaunze.com',
      checklistIntro: base.checklistIntro,
      checklist: const [
        'Your registered email or phone number',
        'Details about the issue',
        'Screenshots (if applicable)',
      ],
      topics: booking
          ? base.topics
          : [
              for (final t in base.topics)
                if (t.id != 'bookings') t,
            ],
      featuredArticles: booking
          ? base.featuredArticles
          : await loadArticles(),
    );
  }

  @override
  Future<List<ArticleSummary>> loadArticles({String? topicId}) async {
    final all = await super.loadArticles(topicId: topicId);
    if (AppFeatures.instance.booking) return all;
    return [
      for (final a in all)
        if (!_bookingArticleIds.contains(a.id) && a.topicId != 'bookings') a,
    ];
  }
}
