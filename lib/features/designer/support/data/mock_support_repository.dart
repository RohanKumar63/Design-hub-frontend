import '../../../../core/mock/fake_delay.dart';
import '../domain/support_content.dart';

/// Stand-in for the admin-managed help content, with a fake delay.
/// [simulateError] makes every call fail.
class MockSupportRepository implements SupportRepository {
  const MockSupportRepository({this.simulateError = false});

  final bool simulateError;

  /// Feedback answers received (article id → helpful), for tests.
  static final Map<String, bool> feedback = {};

  static const _topics = [
    SupportTopic(
      id: 'bookings',
      title: 'Booking Issues',
      subtitle: 'Manage, cancel, or reschedule bookings',
      icon: 'calendar',
    ),
    SupportTopic(
      id: 'store',
      title: 'Store & Profile',
      subtitle: 'Update your store information',
      icon: 'store',
    ),
    SupportTopic(
      id: 'services',
      title: 'Collections',
      subtitle: 'Add, edit, or manage your collections',
      icon: 'grid',
    ),
    SupportTopic(
      id: 'portfolio',
      title: 'Portfolio',
      subtitle: 'Upload or update your portfolio',
      icon: 'image',
    ),
    SupportTopic(
      id: 'account',
      title: 'Account & Security',
      subtitle: 'Login, password, and account settings',
      icon: 'user',
    ),
  ];

  static final List<SupportArticle> _articles = [
    SupportArticle(
      id: 'cancel-booking',
      title: 'How do I cancel a booking?',
      summary: 'Cancel an upcoming booking and let the client know.',
      updatedAt: DateTime(2025, 9, 8),
      steps: const [
        ArticleStep(
          title: 'Go to Bookings',
          body: 'Tap on the Bookings tab from the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Open the booking',
          body: 'Select the upcoming booking you want to cancel.',
        ),
        ArticleStep(
          title: 'Cancel',
          body: 'Tap Cancel Booking and choose a reason.',
        ),
      ],
      tip: 'Cancelled bookings stay in your booking history.',
    ),
    SupportArticle(
      id: 'manage-booking',
      title: 'How do I manage a booking?',
      summary: 'Learn how to view, update, complete or cancel a booking.',
      updatedAt: DateTime(2025, 9, 10),
      steps: const [
        ArticleStep(
          title: 'Go to Bookings',
          body: 'Tap on the Bookings tab from the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'View Booking Details',
          body: 'Select the booking you want to manage.',
        ),
        ArticleStep(
          title: 'Take Action',
          body:
              'You can view details, add notes, mark as completed, reschedule '
              '(if allowed), or cancel the booking.',
        ),
        ArticleStep(
          title: 'Confirmation',
          body: 'The client will be notified automatically about any changes.',
        ),
      ],
      tip:
          'All your bookings (upcoming, completed, and cancelled) are '
          'available in your booking history.',
    ),
    SupportArticle(
      id: 'client-notified',
      title: 'How will the client be notified?',
      summary: 'What the client receives when a booking changes.',
      updatedAt: DateTime(2025, 9, 5),
      steps: const [
        ArticleStep(
          title: 'Automatic messages',
          body:
              'Clients get an in-app notification and an email for every '
              'confirmation, change or cancellation.',
        ),
        ArticleStep(
          title: 'Your notes',
          body: 'Notes you add to a booking are shared with the client.',
        ),
      ],
    ),
    SupportArticle(
      id: 'booking-history',
      title: 'Where can I see my booking history?',
      summary: 'Find past, upcoming and cancelled bookings.',
      updatedAt: DateTime(2025, 8, 28),
      steps: const [
        ArticleStep(
          title: 'Open Bookings',
          body: 'Tap on the Bookings tab from the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Filter',
          body: 'Use All, Upcoming, Completed or Cancelled at the top.',
        ),
      ],
    ),
    SupportArticle(
      id: 'after-complete',
      title: 'What happens after I complete a booking?',
      summary: 'Reviews, history and payouts after a finished booking.',
      updatedAt: DateTime(2025, 8, 20),
      steps: const [
        ArticleStep(
          title: 'Marked as completed',
          body: 'The booking moves to Completed in your history.',
        ),
        ArticleStep(
          title: 'Client review',
          body: 'The client is invited to rate and review your work.',
        ),
      ],
    ),
    SupportArticle(
      id: 'update-store',
      title: 'How do I update my store details?',
      summary: 'Change your brand name, banner and contact details.',
      updatedAt: DateTime(2025, 8, 15),
      steps: const [
        ArticleStep(
          title: 'Open Profile',
          body: 'Tap Profile in the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Edit Profile',
          body: 'Tap Edit Profile, change the details and Save Changes.',
        ),
      ],
    ),
    SupportArticle(
      id: 'add-service',
      title: 'How do I add a new collection?',
      summary: 'List a new collection with price and delivery time.',
      updatedAt: DateTime(2025, 8, 12),
      steps: const [
        ArticleStep(
          title: 'Open Collections',
          body: 'Tap Collections in the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Add New Collection',
          body: 'Fill in the details, add photos and save.',
        ),
      ],
    ),
    SupportArticle(
      id: 'portfolio-upload',
      title: 'How do I upload portfolio images?',
      summary: 'Add up to 10 images that show your work.',
      updatedAt: DateTime(2025, 8, 10),
      steps: const [
        ArticleStep(
          title: 'Open Portfolio',
          body: 'Tap Portfolio in the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Upload',
          body: 'Choose JPG or PNG images up to 5 MB each.',
        ),
      ],
    ),
    SupportArticle(
      id: 'reset-password',
      title: 'How do I change my password?',
      summary: 'Keep your account secure with a new password.',
      updatedAt: DateTime(2025, 8, 1),
      steps: const [
        ArticleStep(
          title: 'Open Profile',
          body: 'Tap Profile in the bottom navigation bar.',
        ),
        ArticleStep(
          title: 'Change Password',
          body: 'Enter your current password, then the new one twice.',
        ),
      ],
    ),
  ];

  static const _topicOf = {
    'cancel-booking': 'bookings',
    'manage-booking': 'bookings',
    'client-notified': 'bookings',
    'booking-history': 'bookings',
    'after-complete': 'bookings',
    'update-store': 'store',
    'add-service': 'services',
    'portfolio-upload': 'portfolio',
    'reset-password': 'account',
  };

  static const _featured = [
    'cancel-booking',
    'manage-booking',
    'client-notified',
    'booking-history',
    'after-complete',
  ];

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  static ArticleSummary _summary(SupportArticle a) =>
      ArticleSummary(id: a.id, title: a.title, topicId: _topicOf[a.id]);

  @override
  Future<SupportContent> loadSupportContent() async {
    await _guard();
    return SupportContent(
      phone: '+91 1800 123 4567',
      phoneLabel: 'Toll Free (India)',
      hours: 'Monday – Saturday, 9:00 AM – 7:00 PM (IST)',
      hoursNote: 'Closed on Sundays and public holidays.',
      email: 'support@flaunze.in',
      checklistIntro:
          'Before calling, please keep the following details ready for '
          'faster assistance:',
      checklist: const [
        'Your registered email or phone number',
        'Details about the issue',
        'Booking ID (if related to a booking)',
        'Screenshots (if applicable)',
      ],
      topics: _topics,
      featuredArticles: [
        for (final id in _featured)
          _summary(_articles.firstWhere((a) => a.id == id)),
      ],
    );
  }

  @override
  Future<List<ArticleSummary>> loadArticles({String? topicId}) async {
    await _guard();
    return [
      for (final a in _articles)
        if (topicId == null || _topicOf[a.id] == topicId) _summary(a),
    ];
  }

  @override
  Future<SupportArticle?> loadArticle(String id) async {
    await _guard(300);
    for (final a in _articles) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<void> sendArticleFeedback(
    String articleId, {
    required bool helpful,
  }) async {
    await _guard(200);
    feedback[articleId] = helpful;
  }
}
