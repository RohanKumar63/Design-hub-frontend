import '../../core/config/app_features.dart';
import '../../core/session/session.dart';
import '../../core/session/user_role.dart';
import 'app_routes.dart';

/// Pages anyone can open without signing in.
const _public = {
  AppRoutes.welcome,
  AppRoutes.role,
  AppRoutes.login,
  AppRoutes.signup,
  AppRoutes.signupVerify,
  AppRoutes.forgotPassword,
  AppRoutes.verifyOtp,
  AppRoutes.resetPassword,
  AppRoutes.designerLogin,
  AppRoutes.designerSignup,
  AppRoutes.designerAccountDeleted,
};

/// Designer onboarding happens before the account is approved, so it is
/// open without a session; the dashboard needs a login.
bool _isDesignerOnboarding(String path) =>
    path == AppRoutes.designerVerification ||
    path.startsWith('/designer/store-setup') ||
    path == AppRoutes.storeLive;

/// Pages both sides use (a designer opens their own posts / reels /
/// portfolio through the customer pages).
bool _isShared(String path) =>
    path.startsWith('/store/') || path.startsWith('/portfolio/');

/// Customer pages that need an account (a guest is sent to Profile).
bool isAccountOnlyPath(String path) =>
    path.startsWith('${AppRoutes.profile}/') ||
    path == AppRoutes.profileSetup ||
    path == AppRoutes.success ||
    path == AppRoutes.userNotifications ||
    path == AppRoutes.following ||
    path.startsWith('/book/') ||
    path == AppRoutes.bookings ||
    path.startsWith('${AppRoutes.bookings}/');

/// Pages that only exist while booking is switched on ([AppFeatures]).
bool isBookingPath(String path) =>
    path.startsWith('/book/') ||
    path == AppRoutes.bookings ||
    path.startsWith('${AppRoutes.bookings}/') ||
    path.startsWith(AppRoutes.designerBookings) ||
    path.startsWith('/designer/home/booking/') ||
    path.startsWith(AppRoutes.designerAvailability) ||
    path.startsWith(AppRoutes.designerProfileCalendar);

/// go_router `redirect`: [authRedirect], then booking pages go back to
/// Home while booking is switched off (old links, notifications).
String? appRedirect(String path) {
  final auth = authRedirect(path);
  if (auth != null) return auth;
  if (!AppFeatures.instance.booking && isBookingPath(path)) {
    return path.startsWith('/designer')
        ? AppRoutes.designerHome
        : AppRoutes.home;
  }
  return null;
}

/// go_router `redirect`: signed-out visitors go to the right login, and
/// each role stays in its own part of the app. `null` = allowed.
String? authRedirect(String path) {
  // Signed in (e.g. login restored at app start): skip Welcome.
  final signedIn = Session.user;
  if (path == AppRoutes.welcome && signedIn != null) {
    return signedIn.role == UserRole.designer
        ? AppRoutes.designerHome
        : AppRoutes.home;
  }
  if (_public.contains(path) ||
      _isDesignerOnboarding(path) ||
      path.startsWith('/legal/')) {
    return null;
  }
  final designerArea = path.startsWith('/designer');
  final user = Session.user;
  if (user == null) {
    return designerArea ? AppRoutes.designerLogin : AppRoutes.login;
  }
  // A guest browses Home, search, stores, Feed and Reels; account pages
  // (Coins, wishlist, edit profile, notifications, bookings) show the
  // Profile tab's "Log in" panel instead.
  if (Session.isGuest && isAccountOnlyPath(path)) return AppRoutes.profile;
  if (_isShared(path)) return null;
  final isDesigner = user.role == UserRole.designer;
  if (designerArea && !isDesigner) return AppRoutes.home;
  if (!designerArea && isDesigner) return AppRoutes.designerHome;
  return null;
}
