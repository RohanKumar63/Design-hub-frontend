import '../../core/session/user_role.dart';

/// Route paths in one place.
abstract final class AppRoutes {
  static const String welcome = '/';
  static const String role = '/role';
  static const String login = '/login';
  static const String signup = '/signup';

  /// Sign-up email code (extra: `SignupChallenge`).
  static const String signupVerify = '/signup/verify';
  static const String profileSetup = '/profile-setup';
  static const String success = '/success';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';

  /// Login page for the given side of the app.
  static String loginFor(UserRole role) =>
      role == UserRole.designer ? designerLogin : login;

  /// Terms & Conditions / Privacy Policy (public).
  static String legal(String slug) => '/legal/$slug';
  static const String legalPattern = '/legal/:doc';

  /// The designers' own Terms & Conditions / Privacy Policy.
  static const String designerTerms = '/legal/designer-terms';
  static const String designerPrivacy = '/legal/designer-privacy';

  // Designer section.
  static const String designerLogin = '/designer/login';
  static const String designerHome = '/designer/home';
  static const String designerSignup = '/designer/signup';
  static const String designerVerification = '/designer/verification';
  static const String storeBasicInfo = '/designer/store-setup/basic-info';
  static const String storeServices = '/designer/store-setup/services';
  static const String storePortfolio = '/designer/store-setup/portfolio';
  static const String storePreview = '/designer/store-setup/preview';
  static const String storeLive = '/designer/store-live';

  // Designer section after setup (inside the designer bottom-nav shell).
  static const String designerBookings = '/designer/bookings';
  static const String designerServices = '/designer/services';
  static const String designerPortfolio = '/designer/portfolio';
  static const String designerAccount = '/designer/profile';

  /// Weekly working hours and booking rules (Profile tab).
  static const String designerAvailability = '/designer/profile/availability';

  /// Month / week / day calendar of bookings (Bookings tab).
  static const String designerBookingCalendar = '/designer/bookings/calendar';

  /// The same calendar opened from My Profile (stays in the Profile tab,
  /// so Back returns to the profile).
  static const String designerProfileCalendar = '/designer/profile/calendar';

  /// Block dates or times, under the calendar at [calendar]; [date] is
  /// pre-selected.
  static String designerAddUnavailable({
    DateTime? date,
    String calendar = designerBookingCalendar,
  }) => date == null
      ? '$calendar/unavailable'
      : '$calendar/unavailable?date=${date.year}-${date.month}-${date.day}';

  /// Booking details opened from the Profile tab's calendar.
  static String designerProfileCalendarBooking(String id) =>
      '$designerProfileCalendar/booking/$id';

  /// Add / edit a service (full screen form).
  static const String designerServiceNew = '/designer/service/new';
  static String designerServiceEdit(String id) => '/designer/service/$id';

  /// Notifications (Home tab, keeps the designer nav).
  static const String designerNotifications = '/designer/home/notifications';

  /// New portfolio category / manage one category (full screen).
  static const String designerPortfolioNew = '/designer/portfolio-category/new';
  static String designerPortfolioCategory(String id) =>
      '/designer/portfolio-category/$id';
  static const String designerProfileEdit = '/designer/profile/edit';
  static const String designerNotificationSettings =
      '/designer/profile/notifications';
  static const String designerChangePassword = '/designer/profile/password';
  static const String designerLoginActivity = '/designer/profile/activity';
  static const String designerDeleteAccount = '/designer/profile/delete';
  static const String designerSupport = '/designer/profile/support';

  /// The designer's own store, as customers see it plus owner tools
  /// (full screen over the designer shell).
  static const String designerStore = '/designer/store';

  /// The designer's reels to manage (grid with "…" menus).
  static const String designerReelsManage = '/designer/my-reels';

  // Create / edit the designer's own posts and reels (full screen).
  static const String designerPostNew = '/designer/content/post/new';
  static String designerPostEdit(String id) => '/designer/content/post/$id';
  static const String designerReelNew = '/designer/content/reel/new';
  static String designerReelEdit(String id) => '/designer/content/reel/$id';

  /// The signed-in designer's own reels (full screen, no designer nav).
  static String myReels({String? startReelId}) => startReelId == null
      ? '/designer/reels'
      : '/designer/reels?start=$startReelId';

  /// All help articles; [topicId] narrows them to one support topic.
  static String designerFaqs({String? topicId}) => topicId == null
      ? '/designer/profile/support/faqs'
      : '/designer/profile/support/faqs?topic=$topicId';

  /// Shown after the account is deleted (outside the designer shell).
  static const String designerAccountDeleted = '/designer/account-deleted';

  /// Booking details opened from the Bookings tab (Back → history).
  static String designerBookingDetails(String id) => '/designer/bookings/$id';

  /// Client profile from a booking (Bookings tab).
  static String designerClient(String name) =>
      '/designer/bookings/client/${Uri.encodeComponent(name)}';

  // Designer Home tab extras.
  static const String designerAnalytics = '/designer/home/analytics';
  static const String designerReviews = '/designer/home/reviews';

  /// Store Coupons: coupons customers unlock with coins.
  static const String designerCoupons = '/designer/home/coupons';
  static const String designerCouponNew = '/designer/home/coupons/new';
  static String designerCouponEdit(String id) => '/designer/home/coupons/$id';

  /// Counter: scan a customer's coupon QR, then check the bill.
  static const String designerCouponRedeem = '/designer/home/coupons/redeem';
  static String designerRedemption(String redemptionId) =>
      '/designer/home/coupons/redeem/$redemptionId';

  /// Post / reel insights; [kind] is `post` or `reel`.
  static String designerContentInsights(String kind, String id) =>
      '/designer/home/insights/$kind/$id';

  // Designer Profile tab extras.
  static const String designerStoreLocation = '/designer/profile/location';
  static const String designerAbout = '/designer/profile/about';
  static const String designerSkills = '/designer/profile/skills';
  static const String designerDeactivate =
      '/designer/profile/delete/deactivate';

  // User extras.
  static String userBooking(String id) => '/bookings/$id';
  static const String loginActivity = '/profile/account/activity';
  static const String dataPrivacy = '/profile/account/privacy';
  static const String userReports = '/profile/account/reports';
  static const String userBlockedStores = '/profile/account/blocked';
  static const String following = '/feed/following';
  static const String searchMap = '/home/search/results/map';

  /// Booking details opened from the dashboard (Back → dashboard).
  static String designerHomeBooking(String id) => '/designer/home/booking/$id';

  // User section (inside the shared bottom-nav shell).
  static const String home = '/home';
  static const String search = '/home/search';
  static const String searchResults = '/home/search/results';

  /// Location Preferences opened from the city label on Home / search (the
  /// Profile tab has its own copy at [userLocation]).
  static const String homeLocation = '/home/location';

  /// A store's full service list ("Our Services"), pushed from the store
  /// page in whichever tab it is open (`storePath` = that page's path).
  static String storeServiceList(String storePath) => '$storePath/services';

  /// Designer store page; pushed inside the Home tab.
  static String designerProfile(String id, {String? tab}) =>
      tab == null ? '/home/designer/$id' : '/home/designer/$id?tab=$tab';

  // Booking flow: full-screen pages, outside the bottom-nav shell.
  static const String bookAppointmentPattern = '/book/:id';
  static String bookAppointment(String designerId, {String? serviceId}) =>
      serviceId == null
      ? '/book/$designerId'
      : '/book/$designerId?service=$serviceId';
  static String bookingConfirmed(String designerId) =>
      '/book/$designerId/confirmed';

  // Portfolio: full-screen pages, outside the bottom-nav shell.
  static const String portfolioPattern = '/portfolio/:id';
  static String portfolio(String designerId) => '/portfolio/$designerId';
  static String portfolioCollection(String designerId, String collectionId) =>
      '/portfolio/$designerId/$collectionId';
  static const String feed = '/feed';
  static const String reels = '/reels';

  /// Reels tab starting at [reelId] (e.g. a home reel card).
  static String reelsAt(String reelId) => '/reels?start=$reelId';

  /// A designer's store opened from the Reels tab (stays in that tab).
  static String reelsDesigner(String id) => '/reels/designer/$id';

  /// A store's posts as a feed, scrolled to the tapped grid tile.
  static const String designerPostsPattern = '/store/:id/posts';
  static String designerPosts(String designerId, {String? startPostId}) =>
      startPostId == null
      ? '/store/$designerId/posts'
      : '/store/$designerId/posts?start=$startPostId';

  // Store reel player: full screen, only that designer's reels.
  static const String designerReelsPattern = '/store/:id/reels';
  static String designerReels(String designerId, {String? startReelId}) =>
      startReelId == null
      ? '/store/$designerId/reels'
      : '/store/$designerId/reels?start=$startReelId';
  static const String bookings = '/bookings';

  /// Bookings tab → "See all".
  static const String bookingsUpcoming = '/bookings/upcoming';
  static const String bookingsPast = '/bookings/past';
  static const String profile = '/profile';

  // Pages opened from the user's Profile tab (keep the bottom nav).
  static const String userEditProfile = '/profile/edit';
  static const String userLocation = '/profile/location';
  static const String userHelp = '/profile/help';

  /// Home → Explore by Style → See all. Inside the Home tab (like Search),
  /// so a style's results open on top of it and Back returns here.
  static const String allStyles = '/home/styles';

  /// Customer notifications (full screen, from any bell).
  static const String userNotifications = '/notifications';
  static const String userWishlist = '/profile/wishlist';

  /// My Wallet (coins by designer) and its pages.
  static const String userCoins = '/profile/coins';
  static const String userMyCoupons = '/profile/coins/my-coupons';
  static String userWalletDesigner(String designerId) =>
      '/profile/coins/designer/$designerId';
  static String userCoupon(String couponId) =>
      '/profile/coins/coupon/$couponId';
  static const String userNotificationSettings = '/profile/notifications';
  static const String userAccountSettings = '/profile/account';
  static const String userChangePassword = '/profile/account/password';
}
