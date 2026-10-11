/// Bundled brand artwork (backgrounds, heroes, banners, logo).
///
/// These are the app's own design images, not content. To change one, replace
/// the file or point the constant at a new file. Content pictures (reels,
/// stores, services, bookings, avatars…) are NOT here: they come from the
/// backend as URLs on the data models and render with `AppImage`.
///
/// Banners that marketing may want to change without an app update are also
/// listed in `BannerSlot` (core/content/app_banners.dart), which lets the
/// backend override them while these files stay as the fallback.
abstract final class AppImages {
  static const String _dir = 'assets/images';

  // Brand
  static const String logoEmblem = '$_dir/logo_emblem.png';

  // Onboarding / auth
  static const String welcomeBackground = '$_dir/welcome_bg.png';
  static const String roleUser = '$_dir/role_user.png';
  static const String roleDesigner = '$_dir/role_designer.png';
  static const String loginHero = '$_dir/login_hero_crop.png';
  static const String accountCreatedBanner = '$_dir/success_banner.png';
  static const String authWave = '$_dir/auth_wave.png';
  static const String authLeaf = '$_dir/auth_leaf.png';
  static const String authIllustration = '$_dir/auth_girl.png';
  static const String designerLoginHero = '$_dir/designer_login_hero.png';

  // User section
  static const String searchLeaf = '$_dir/search_leaf.png';
  static const String bookingsPromo = '$_dir/bookings_promo.png';
  static const String profileHeader = '$_dir/profile_header_bg.png';
  static const String navReels = '$_dir/nav_reels_media.png';

  // User account pages (decorative art from the designs).
  static const String helpPortrait = '$_dir/account/help_portrait.png';
  static const String locationMap = '$_dir/account/location_map.svg';
  static const String leafEditProfile = '$_dir/account/leaf_edit_profile.svg';
  static const String leafAccount = '$_dir/account/leaf_account.svg';
  static const String notificationArt = '$_dir/account/notification_art.svg';
  static const String servicesHero = '$_dir/services_hero.jpg';

  // Designer section
  static const String storeLiveHero = '$_dir/store_live_hero.png';
}
