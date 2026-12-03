import 'package:flutter/foundation.dart';

import '../../core/config/api_config.dart';
import '../../core/config/app_features.dart';
import '../../core/content/app_banners.dart';
import '../../core/mock/mock_scenario.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/data/api_auth_repository.dart';
import '../../features/designer/auth/data/api_designer_auth_repository.dart';
import '../../features/designer/content/data/api_store_posts.dart';
import '../../features/designer/content/data/api_content_repository.dart';
import '../../features/designer/portfolio/data/api_designer_portfolio_repository.dart';
import '../../features/designer/profile/data/api_designer_profile_repository.dart';
import '../../features/designer/services/data/api_designer_service_repository.dart';
import '../../features/designer/store_setup/data/api_designer_store.dart';
import '../../features/designer/store_setup/data/api_store_setup_repository.dart';
import '../../features/user/account/data/api_user_account_repository.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/designer/account/data/api_account_settings_repository.dart';
import '../../features/designer/account/data/api_account_settings_repository.dart';
import '../../features/designer/account/data/mock_account_settings_repository.dart';
import '../../features/designer/account/domain/account_settings.dart';
import '../../features/designer/auth/data/mock_designer_auth_repository.dart';
import '../../features/designer/auth/domain/designer_auth_repository.dart';
import '../../features/designer/bookings/data/mock_designer_booking_repository.dart';
import '../../features/designer/bookings/domain/designer_booking_repository.dart';
import '../../features/designer/catalog/data/mock_designer_catalog_repository.dart';
import '../../features/designer/coupons/data/api_designer_coupon_repository.dart';
import '../../features/designer/coupons/data/mock_designer_coupon_repository.dart';
import '../../features/designer/coupons/domain/designer_coupon.dart';
import '../../features/designer/catalog/domain/designer_catalog_repository.dart';
import '../../features/designer/catalog/data/api_designer_catalog_repository.dart';
import '../../features/designer/dashboard/data/api_designer_dashboard_repository.dart';
import '../../features/designer/dashboard/data/mock_designer_dashboard_repository.dart';
import '../../features/designer/dashboard/domain/designer_dashboard.dart';
import '../../features/designer/profile/data/mock_designer_profile_repository.dart';
import '../../features/designer/profile/domain/designer_profile_repository.dart';
import '../../features/designer/services/data/mock_designer_service_repository.dart';
import '../../features/designer/services/domain/designer_service.dart';
import '../../features/designer/shell/data/mock_designer_account_repository.dart';
import '../../features/designer/shell/domain/designer_account.dart';
import '../../features/designer/store_setup/data/mock_store_setup_repository.dart';
import '../../features/designer/store_setup/domain/store_setup_repository.dart';
import '../../features/designer/support/data/live_support_repository.dart';
import '../../features/designer/support/data/mock_support_repository.dart';
import '../../features/designer/support/domain/support_content.dart';
import '../../features/user/bookings/data/mock_booking_repository.dart';
import '../../features/user/bookings/domain/booking_repository.dart';
import '../../features/user/profile/data/api_profile_repository.dart';
import '../../features/user/profile/data/mock_profile_repository.dart';
import '../../features/user/profile/domain/profile_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/user/booking_flow/data/mock_availability_repository.dart';
import '../../features/user/booking_flow/domain/availability_repository.dart';
import '../../features/user/designer_profile/data/api_designer_repository.dart';
import '../../features/user/designer_profile/data/mock_designer_repository.dart';
import '../../features/user/designer_profile/domain/designer_repository.dart';
import '../../core/content/api_banner_repository.dart';
import '../../features/user/discovery/data/api_discovery_repository.dart';
import '../../features/user/discovery/data/mock_discovery_repository.dart';
import '../../features/user/discovery/domain/discovery_repository.dart';
import '../../features/user/feed/data/api_feed_repository.dart';
import '../../features/user/feed/data/mock_feed_repository.dart';
import '../../features/user/feed/domain/feed_repository.dart';
import '../../features/user/notifications/data/api_user_notification_repository.dart';
import '../../features/user/notifications/data/mock_user_notification_repository.dart';
import '../../features/user/notifications/domain/user_notification.dart';
import '../../features/user/notifications/presentation/user_notification_center.dart';
import '../../features/user/rewards/data/api_wallet_repository.dart';
import '../../features/user/rewards/data/mock_wallet_repository.dart';
import '../../features/user/rewards/domain/wallet.dart';
import '../../features/user/wishlist/data/api_wishlist_repository.dart';
import '../../features/user/wishlist/data/mock_wishlist_repository.dart';
import '../../features/user/wishlist/domain/wishlist_repository.dart';
import '../../features/user/wishlist/presentation/wishlist_store.dart';
import '../../features/user/following/data/api_follow_repository.dart';
import '../../features/user/following/data/mock_follow_repository.dart';
import '../../features/user/following/domain/follow_repository.dart';
import '../../features/user/following/presentation/follow_store.dart';
import '../../features/user/portfolio/data/api_portfolio_repository.dart';
import '../../features/user/portfolio/data/mock_portfolio_repository.dart';
import '../../features/user/portfolio/domain/portfolio_repository.dart';
import '../../features/designer/availability/data/mock_designer_availability_repository.dart';
import '../../features/designer/availability/domain/availability.dart';
import '../../features/designer/content/data/mock_content_repository.dart';
import '../../features/designer/notifications/data/api_designer_notification_repository.dart';
import '../../features/designer/notifications/data/mock_designer_notification_repository.dart';
import '../../features/designer/notifications/domain/designer_notification.dart';
import '../../features/designer/notifications/presentation/notification_center.dart';
import '../../features/designer/portfolio/data/mock_designer_portfolio_repository.dart';
import '../../features/designer/portfolio/domain/designer_portfolio.dart';
import '../../features/designer/content/domain/content_models.dart';
import '../../features/reels/data/api_reel_repository.dart';
import '../../features/reels/data/mock_reel_repository.dart';
import '../../features/user/account/data/mock_user_account_repository.dart';
import '../../features/user/account/domain/user_account.dart';
import '../../features/reels/domain/reel.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/utils/contact_launcher.dart';
import '../../core/utils/maps_launcher.dart';
import '../../features/designer/reviews/data/mock_designer_reviews_repository.dart';
import '../../features/designer/reviews/domain/reviews.dart';
import '../../features/designer/insights/data/mock_designer_insights_repository.dart';
import '../../features/designer/insights/domain/insights.dart';
import '../../features/legal/data/mock_legal_repository.dart';
import '../../features/legal/domain/legal.dart';
import '../../features/reporting/data/api_report_repository.dart';
import '../../features/reporting/data/mock_report_repository.dart';
import '../../features/reporting/domain/content_report.dart';
import '../../core/utils/share_launcher.dart';
import '../../features/designer/store_location/data/api_store_location_repository.dart';
import '../../features/designer/store_location/data/mock_store_location_repository.dart';
import '../../features/designer/store_location/domain/store_location.dart';

/// Composition root: the ONE place that decides which data source the app
/// uses. Screens ask for an interface (`Services.instance.designers`) and
/// never know whether it is mock or real.
///
/// - Default build → [Services.mock] (bundled mock data).
/// - `--dart-define=USE_MOCK=false` (or `USE_MOCK_DATA=false`) →
///   [Services.api].
/// - `--dart-define=MOCK_SCENARIO=slow|empty|error` → the mock data in
///   that state (see [MockScenario]).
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
    this.bookings = const MockBookingRepository(),
    this.profile = const MockProfileRepository(),
    this.designerAuth = const MockDesignerAuthRepository(),
    this.designerCatalog = const MockDesignerCatalogRepository(),
    this.designerAccount = const MockDesignerAccountRepository(),
    this.designerDashboard = const MockDesignerDashboardRepository(),
    this.designerBookings = const MockDesignerBookingRepository(),
    this.designerServices = const MockDesignerServiceRepository(),
    this.designerCoupons = const MockDesignerCouponRepository(),
    this.designerProfile = const MockDesignerProfileRepository(),
    this.accountSettings = const MockAccountSettingsRepository(),
    this.storeSetup = const MockStoreSetupRepository(),
    this.support = const MockSupportRepository(),
    this.banners = const MockBannerRepository(),
    this.storeLocation = const MockStoreLocationRepository(),
    this.insights = const MockDesignerInsightsRepository(),
    this.reviews = const MockDesignerReviewsRepository(),
    this.legal = const MockLegalRepository(),
    this.maps = const GoogleMapsLauncher(),
    this.appConfig = const MockAppConfigRepository(),
    this.contacts = const UrlContactLauncher(),
    this.share = const PlatformShareLauncher(),
    this.links = const ExternalLinkLauncher(),
    DesignerNotificationRepository notifications =
        const MockDesignerNotificationRepository(),
    required FollowRepository follows,
    WishlistRepository? wishlist,
    UserNotificationRepository? userNotifications,
    ReportRepository? reports,
    this.wallet = const MockWalletRepository(),
  }) : followStore = FollowStore(follows),
       wishlist = WishlistStore(wishlist ?? MockWishlistRepository()),
       userNotifications = UserNotificationCenter(
         userNotifications ?? MockUserNotificationRepository(),
       ),
       reports = reports ?? MockReportRepository(),
       designerNotifications = NotificationCenter(notifications);

  /// Mock repositories, all reading the same `MockBackend` data so one
  /// designer id means the same designer on every screen.
  ///
  /// [scenario] (default: [MockScenario.current], from
  /// `--dart-define=MOCK_SCENARIO=`) makes the data calls fail or come back
  /// empty; `slow` is applied to every mock call by `fakeDelay`. Login,
  /// sign-up, pick lists and the signed-in account are left alone so the
  /// screens can still be reached.
  factory Services.mock({
    MockScenario? scenario,
    LinkLauncher links = const ExternalLinkLauncher(),
    AuthRepository auth = const MockAuthRepository(),
    DesignerAuthRepository designerAuth = const MockDesignerAuthRepository(),
    UserAccountRepository userAccount = const MockUserAccountRepository(),
    AccountSettingsRepository? accountSettings,
    StoreSetupRepository storeSetup = const MockStoreSetupRepository(),
    DesignerServiceRepository? designerServices,
    DesignerCouponRepository? designerCoupons,
    DesignerPortfolioRepository? designerPortfolio,
    DesignerProfileRepository? designerProfile,
    ContentRepository? content,
    DesignerDashboardRepository? designerDashboard,
    DesignerNotificationRepository? designerNotifications,
    DesignerCatalogRepository? designerCatalog,
    DesignerRepository? designers,
    PortfolioRepository? portfolio,
    DiscoveryRepository? discovery,
    BannerRepository banners = const MockBannerRepository(),
    StoreLocationRepository? storeLocation,
    // A store's posts and reels from the server (store Post tab + reels).
    ApiStorePosts? storePosts,
    FollowRepository? follows,
    WishlistRepository? wishlist,
    UserNotificationRepository? userNotifications,
    SupportRepository? support,
    WalletRepository? wallet,
    ProfileRepository? profile,
    ReportRepository? reports,
  }) {
    final s = scenario ?? MockScenario.current;
    final error = s == MockScenario.error;
    final empty = s == MockScenario.empty;
    final followRepo = follows ?? MockFollowRepository(simulateError: error);
    return Services(
      discovery:
          discovery ??
          MockDiscoveryRepository(simulateError: error, simulateEmpty: empty),
      designers: designers ?? MockDesignerRepository(simulateError: error),
      feed: storePosts != null
          ? ApiFeedRepository(storePosts, follows: followRepo)
          : MockFeedRepository(
              follows: followRepo,
              simulateError: error,
              simulateEmpty: empty,
            ),
      portfolio:
          portfolio ??
          MockPortfolioRepository(simulateError: error, simulateEmpty: empty),
      availability: MockAvailabilityRepository(
        simulateError: error,
        simulateEmpty: empty,
      ),
      reels: storePosts != null
          ? ApiReelRepository(storePosts)
          : MockReelRepository(simulateError: error, simulateEmpty: empty),
      follows: followRepo,
      wishlist: wishlist ?? MockWishlistRepository(simulateError: error),
      userNotifications:
          userNotifications ??
          MockUserNotificationRepository(
            simulateError: error,
            simulateEmpty: empty,
          ),
      reports: reports ?? MockReportRepository(simulateError: error),
      wallet: wallet ?? MockWalletRepository(simulateError: error),
      content: content ?? MockContentRepository(simulateError: error),
      bookings: MockBookingRepository(
        simulateError: error,
        simulateEmpty: empty,
      ),
      profile: profile ?? MockProfileRepository(simulateError: error),
      designerPortfolio:
          designerPortfolio ??
          MockDesignerPortfolioRepository(
            simulateError: error,
            simulateEmpty: empty,
          ),
      designerAvailability: MockDesignerAvailabilityRepository(
        simulateError: error,
      ),
      designerDashboard:
          designerDashboard ??
          MockDesignerDashboardRepository(
            simulateError: error,
            simulateNoBookings: empty,
          ),
      designerBookings: MockDesignerBookingRepository(
        simulateError: error,
        simulateEmpty: empty,
      ),
      designerServices:
          designerServices ??
          MockDesignerServiceRepository(
            simulateError: error,
            simulateEmpty: empty,
          ),
      designerCoupons:
          designerCoupons ??
          MockDesignerCouponRepository(
            simulateError: error,
            simulateEmpty: empty,
          ),
      designerProfile:
          designerProfile ??
          MockDesignerProfileRepository(simulateError: error),
      support: support ?? MockSupportRepository(simulateError: error),
      storeLocation:
          storeLocation ?? MockStoreLocationRepository(simulateError: error),
      insights: MockDesignerInsightsRepository(
        simulateError: error,
        simulateEmpty: empty,
      ),
      reviews: MockDesignerReviewsRepository(
        simulateError: error,
        simulateEmpty: empty,
      ),
      legal: MockLegalRepository(simulateError: error),
      banners: banners,
      links: links,
      auth: auth,
      designerAuth: designerAuth,
      userAccount: userAccount,
      accountSettings:
          accountSettings ??
          MockAccountSettingsRepository(simulateError: error),
      storeSetup: storeSetup,
      designerCatalog:
          designerCatalog ??
          MockDesignerCatalogRepository(simulateError: error),
      notifications:
          designerNotifications ??
          MockDesignerNotificationRepository(
            simulateError: error,
            simulateEmpty: empty,
          ),
    );
  }

  /// Real backend ([ApiConfig.baseUrl]). Each `Mock…` is replaced by its
  /// `Api…` class as the backend gets that endpoint (same interface, so no
  /// screen changes). Connected so far: login, sign-up, email codes,
  /// password reset, session refresh / logout (customer and designer),
  /// the customer profile (gender, city, interests), designer store setup,
  /// the designer's collections, portfolio, profile and posts / reels, and
  /// (once their routes exist) location: the customer's browse location,
  /// search and the designer's store pin.
  /// Everything else still runs on mock data; see BACKEND_GUIDE.md for
  /// the list.
  factory Services.api() {
    final auth = ApiAuthRepository(apiClient);
    final store = ApiDesignerStore(apiClient);
    final designerServices = ApiDesignerServiceRepository(store);
    final designerPortfolio = ApiDesignerPortfolioRepository(store);
    final designerProfile = ApiDesignerProfileRepository(apiClient);
    final content = ApiContentRepository(store);
    final userAccount = ApiUserAccountRepository(apiClient);
    final wallet = ApiWalletRepository(apiClient);
    final designers = ApiDesignerRepository(
      store: store,
      profile: designerProfile,
      services: designerServices,
      portfolio: designerPortfolio,
      content: content,
    );
    if (ApiConfig.baseUrl.isEmpty) {
      debugPrint(
        'Services.api(): API_BASE_URL is empty; '
        'run with --dart-define=API_BASE_URL=https://…',
      );
    }
    // Parts not connected to the server yet start EMPTY, never with
    // sample data (MockBackend.sampleData is off in this build too).
    return Services.mock(
      scenario: MockScenario.empty,
      auth: auth,
      designerAuth: ApiDesignerAuthRepository(apiClient, auth),
      userAccount: userAccount,
      accountSettings: ApiAccountSettingsRepository(apiClient),
      storeSetup: ApiStoreSetupRepository(apiClient),
      designerServices: designerServices,
      designerCoupons: ApiDesignerCouponRepository(apiClient),
      designerPortfolio: designerPortfolio,
      designerProfile: designerProfile,
      content: content,
      wallet: wallet,
      profile: ApiProfileRepository(userAccount: userAccount, wallet: wallet),
      // Store Post tab and reels: the store's posts from the server.
      storePosts: ApiStorePosts(store),
      // Follow / unfollow and the followed stores (Profile → Following).
      follows: ApiFollowRepository(apiClient),
      // Device-persisted wishlist resolved via live store profiles.
      wishlist: ApiWishlistRepository(designers),
      // Real support contacts and feature-gated FAQs.
      support: const LiveSupportRepository(),
      // A store's Collection page and category galleries.
      portfolio: ApiPortfolioRepository(apiClient, designerPortfolio),
      // Store pages: the designer's own store from the server.
      designers: designers,
      // Own store data only: no sample store, bookings or notifications.
      designerDashboard: ApiDesignerDashboardRepository(
        store: store,
        setup: ApiStoreSetupRepository(apiClient),
        content: content,
      ),
      userNotifications: ApiUserNotificationRepository(apiClient),
      designerNotifications: ApiDesignerNotificationRepository(apiClient),
      // Home slider (admin banners) and home sections: GET /api/home.
      discovery: ApiDiscoveryRepository(apiClient),
      // Banner pictures the admin replaced: GET /api/banners.
      banners: ApiBannerRepository(apiClient),
      // Categories the admin switched on (GET /api/categories).
      designerCatalog: ApiDesignerCatalogRepository(apiClient),
      // Studio address + map pin: GET/PUT /api/designer/store/location.
      storeLocation: ApiStoreLocationRepository(store),
      // Content reporting: reasons, submit post/reel report, /api/me/reports.
      reports: ApiReportRepository(apiClient),
    );
  }

  /// The one HTTP client for every `Api…` repository (tokens, refresh).
  static final ApiClient apiClient = ApiClient();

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

  /// User side: the Bookings tab.
  final BookingRepository bookings;

  /// User side: the Profile tab header and tiles.
  final ProfileRepository profile;

  /// Designer sign-up and verification status.
  final DesignerAuthRepository designerAuth;

  /// Designer side: pick lists (categories, professions, delivery times).
  final DesignerCatalogRepository designerCatalog;

  /// Designer side: who is signed in (shell header, own store).
  final DesignerAccountRepository designerAccount;

  /// Designer side: the dashboard.
  final DesignerDashboardRepository designerDashboard;

  /// Designer side: bookings (history, details, calendar).
  final DesignerBookingRepository designerBookings;

  /// Designer side: the services they offer.
  final DesignerServiceRepository designerServices;

  /// Designer side: coupons customers unlock with the coins they earn on
  /// this designer's posts and reels (Store Coupons).
  final DesignerCouponRepository designerCoupons;

  /// Designer side: My Profile / Edit Profile.
  final DesignerProfileRepository designerProfile;

  /// Designer side: password, notification settings, delete account.
  final AccountSettingsRepository accountSettings;

  /// Designer onboarding: publishing the store.
  final StoreSetupRepository storeSetup;

  /// Designer side: help topics, FAQs and contact details.
  final SupportRepository support;

  /// Banner pictures the backend may replace.
  final BannerRepository banners;

  /// Designer side: their portfolio pictures (My Portfolio).
  final DesignerPortfolioRepository designerPortfolio;

  /// Designer side: weekly working hours, booking rules, blocked time.
  final DesignerAvailabilityRepository designerAvailability;

  /// Designer side: app-wide notifications (bell badge + page).
  final NotificationCenter designerNotifications;

  /// App-wide follow state (shared by store page, feed, …).
  final FollowStore followStore;

  /// App-wide saved designers (every heart, the Profile count and the
  /// Wishlist page).
  final WishlistStore wishlist;

  /// Customer notifications: every bell's dot and the Notifications page.
  final UserNotificationCenter userNotifications;

  /// Content reporting (`GET /api/stores/report-reasons`, submit, `GET /api/me/reports`).
  final ReportRepository reports;

  /// Coins earned by liking designers' posts / reels, and their coupons
  /// (Profile → Coins → My Wallet).
  final WalletRepository wallet;

  /// Designer side: where the store is (address + map pin).
  final StoreLocationRepository storeLocation;

  /// Designer side: analytics and post / reel insights.
  final DesignerInsightsRepository insights;

  /// Designer side: client reviews.
  final DesignerReviewsRepository reviews;

  /// Terms & Conditions and Privacy Policy (admin content).
  final LegalRepository legal;

  /// Opens Google Maps (directions, a place, a search).
  final MapsLauncher maps;

  /// Feature switches from the backend (e.g. booking on / off), read by
  /// [AppFeatures].
  final AppConfigRepository appConfig;

  /// Opens the phone dialer / mail app (e.g. Call store assistance).
  final ContactLauncher contacts;

  /// Opens the phone's share sheet.
  final ShareLauncher share;

  /// Opens web links (social profiles, websites).
  final LinkLauncher links;
}
