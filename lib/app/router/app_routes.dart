import '../../core/session/user_role.dart';

/// Route paths in one place.
abstract final class AppRoutes {
  static const String welcome = '/';
  static const String role = '/role';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String profileSetup = '/profile-setup';
  static const String success = '/success';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';

  /// Login page for the given side of the app.
  static String loginFor(UserRole role) =>
      role == UserRole.designer ? designerLogin : login;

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

  // User section (inside the shared bottom-nav shell).
  static const String home = '/home';
  static const String search = '/home/search';
  static const String searchResults = '/home/search/results';

  /// Designer store page; pushed inside the Home tab.
  static String designerProfile(String id) => '/home/designer/$id';

  // Booking flow: full-screen pages, outside the bottom-nav shell.
  static const String bookAppointmentPattern = '/book/:id';
  static String bookAppointment(String designerId) => '/book/$designerId';
  static String bookingConfirmed(String designerId) =>
      '/book/$designerId/confirmed';

  // Portfolio: full-screen pages, outside the bottom-nav shell.
  static const String portfolioPattern = '/portfolio/:id';
  static String portfolio(String designerId) => '/portfolio/$designerId';
  static String portfolioCollection(String designerId, String collectionId) =>
      '/portfolio/$designerId/$collectionId';
  static const String feed = '/feed';
  static const String reels = '/reels';
  static const String bookings = '/bookings';
  static const String profile = '/profile';
}
