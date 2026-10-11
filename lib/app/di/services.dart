import 'package:flutter/foundation.dart';

import '../../core/config/api_config.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/user/booking_flow/data/mock_availability_repository.dart';
import '../../features/user/booking_flow/domain/availability_repository.dart';
import '../../features/user/designer_profile/data/mock_designer_repository.dart';
import '../../features/user/designer_profile/domain/designer_repository.dart';
import '../../features/user/discovery/data/mock_discovery_repository.dart';
import '../../features/user/discovery/domain/discovery_repository.dart';
import '../../features/user/feed/data/mock_feed_repository.dart';
import '../../features/user/feed/domain/feed_repository.dart';
import '../../features/user/following/data/mock_follow_repository.dart';
import '../../features/user/following/domain/follow_repository.dart';
import '../../features/user/following/presentation/follow_store.dart';
import '../../features/user/portfolio/data/mock_portfolio_repository.dart';
import '../../features/user/portfolio/domain/portfolio_repository.dart';
import '../../features/designer/availability/data/mock_designer_availability_repository.dart';
import '../../features/designer/availability/domain/availability.dart';
import '../../features/designer/content/data/mock_content_repository.dart';
import '../../features/designer/notifications/data/mock_designer_notification_repository.dart';
import '../../features/designer/notifications/domain/designer_notification.dart';
import '../../features/designer/notifications/presentation/notification_center.dart';
import '../../features/designer/portfolio/data/mock_designer_portfolio_repository.dart';
import '../../features/designer/portfolio/domain/designer_portfolio.dart';
import '../../features/designer/content/domain/content_models.dart';
import '../../features/reels/data/mock_reel_repository.dart';
import '../../features/user/account/data/mock_user_account_repository.dart';
import '../../features/user/account/domain/user_account.dart';
import '../../features/reels/domain/reel.dart';

/// Composition root: the ONE place that decides which data source the app
/// uses. Screens ask for an interface (`Services.instance.designers`) and
/// never know whether it is mock or real.
///
/// - Default build → [Services.mock] (bundled mock data).
/// - `--dart-define=USE_MOCK_DATA=false` → [Services.api].
///
/// Tests can replace everything with `Services.instance = Services.mock()`
/// or pass their own repository straight to a screen.
class Services {
  Services({
    required this.discovery,
    required this.designers,
    required this.feed,
    required this.portfolio,
    required this.availability,
    required this.reels,
    this.content = const MockContentRepository(),
    this.auth = const MockAuthRepository(),
    this.designerPortfolio = const MockDesignerPortfolioRepository(),
    this.userAccount = const MockUserAccountRepository(),
    this.designerAvailability = const MockDesignerAvailabilityRepository(),
    DesignerNotificationRepository notifications =
        const MockDesignerNotificationRepository(),
    required FollowRepository follows,
  }) : followStore = FollowStore(follows),
       designerNotifications = NotificationCenter(notifications);

  /// Mock repositories, all reading the same `MockBackend` data so one
  /// designer id means the same designer on every screen.
  factory Services.mock() {
    final follows = MockFollowRepository();
    return Services(
      discovery: const MockDiscoveryRepository(),
      designers: const MockDesignerRepository(),
      feed: MockFeedRepository(follows: follows),
      portfolio: const MockPortfolioRepository(),
      availability: const MockAvailabilityRepository(),
      reels: MockReelRepository(),
      follows: follows,
    );
  }

  /// Real backend. Each `Mock…` below is replaced by its `Api…` class as
  /// that endpoint is built (same interface, so no screen changes):
  ///
  /// ```dart
  /// designers: ApiDesignerRepository(http, ApiConfig.baseUrl),
  /// ```
  ///
  /// Until then the mock stays in place for that repository, and a warning
  /// is printed in debug builds so it is obvious which parts are still mock.
  factory Services.api() {
    // TODO(backend): replace each mock with its API implementation.
    debugPrint(
      'Services.api(): no API repositories are implemented yet; '
      'falling back to mock data (API_BASE_URL=${ApiConfig.baseUrl}).',
    );
    return Services.mock();
  }

  static Services instance = ApiConfig.useMockData
      ? Services.mock()
      : Services.api();

  final DiscoveryRepository discovery;
  final DesignerRepository designers;
  final FeedRepository feed;
  final PortfolioRepository portfolio;
  final AvailabilityRepository availability;

  /// Reels for both sides (user: all / one store; designer: own).
  final ReelRepository reels;

  /// Designer side: the signed-in designer's own posts and reels.
  final ContentRepository content;

  /// Login / sign-up / password recovery for both sides.
  final AuthRepository auth;

  /// User side: profile details, location, notifications, help, security.
  final UserAccountRepository userAccount;

  /// Designer side: their portfolio pictures (My Portfolio).
  final DesignerPortfolioRepository designerPortfolio;

  /// Designer side: weekly working hours, booking rules, blocked time.
  final DesignerAvailabilityRepository designerAvailability;

  /// Designer side: app-wide notifications (bell badge + page).
  final NotificationCenter designerNotifications;

  /// App-wide follow state (shared by store page, feed, …).
  final FollowStore followStore;
}
