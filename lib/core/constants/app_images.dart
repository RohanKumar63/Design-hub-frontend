/// Bundled brand artwork: the logo, the Get Started background, the user and
/// designer login heroes, the role-choice cards, line-art illustrations, decorative SVGs and the
/// profile header texture. These are part of the design and change only with
/// an app update.
///
/// Other artwork photos (help portrait, banners) are real photos
/// on the Unsplash CDN in `AppPhotos`
/// (core/content/app_photos.dart); content pictures (reels, stores,
/// services, bookings, avatars…) come from the backend as URLs on the data
/// models. Both render with `AppImage`. Banners marketing may change without
/// an app update are listed in `BannerSlot` (core/content/app_banners.dart).
abstract final class AppImages {
  static const String _dir = 'assets/images';

  // Brand
  /// Flaunze wordmark (needle, thread, globe) on a transparent background;
  /// the light one has cream lettering for dark photos.
  static const String logoWordmark = '$_dir/logo_flaunze.png';
  static const String logoWordmarkLight = '$_dir/logo_flaunze_light.png';

  /// Opening animation: "flaunze" written out, then the globe (2.4 s,
  /// plays once and holds the last frame).
  static const String splashAnimation = '$_dir/splash_flaunze.gif';

  // Onboarding / auth (fixed design artwork; changes only with an app update)
  static const String welcomeBackground = '$_dir/welcome_bg.png';
  static const String welcomeLeafRight = '$_dir/welcome_leaf_right.png';
  static const String welcomeLeafLeft = '$_dir/welcome_leaf_left.png';
  static const String loginHero = '$_dir/login_hero_crop.png';
  static const String designerLoginHero = '$_dir/designer_login_hero.png';
  static const String authWave = '$_dir/auth_wave.png';
  static const String authLeaf = '$_dir/auth_leaf.png';
  static const String authIllustration = '$_dir/auth_girl.png';
  static const String roleUser = '$_dir/role_user.png';
  static const String roleDesigner = '$_dir/role_designer.png';

  // Bundled banner defaults (the backend may still replace them).
  static const String accountCreatedBanner = '$_dir/success_banner.png';
  static const String servicesHero = '$_dir/services_hero.jpg';

  // User section
  static const String profileHeader = '$_dir/profile_header_bg.png';

  // User account pages (decorative art from the designs).
  static const String locationMap = '$_dir/account/location_map.svg';
  static const String leafEditProfile = '$_dir/account/leaf_edit_profile.svg';
  static const String leafAccount = '$_dir/account/leaf_account.svg';
  static const String notificationArt = '$_dir/account/notification_art.svg';
}
