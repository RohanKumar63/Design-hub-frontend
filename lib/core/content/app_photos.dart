/// Photos used as app artwork (welcome, role cards, banners), served from
/// the Unsplash CDN (Unsplash License). Shown through `AppImage`, which
/// caches them; while loading or offline a soft placeholder shows.
abstract final class AppPhotos {
  // ── App artwork ───────────────────────────────────────────────────────

  /// Photo by Ardy Arjun (unsplash.com/photos/pkqmkwkApgA).
  static const String roleUser =
      'https://images.unsplash.com/photo-1649930055986-ca57250a7fd4?w=800&q=80&auto=format&fit=crop';

  /// Photo by Amirhossein Soltani (unsplash.com/photos/exFVWu1frv0).
  static const String roleDesigner =
      'https://images.unsplash.com/photo-1708234114270-16a791390e8d?w=800&q=80&auto=format&fit=crop';

  /// Photo by Taylor Heery (unsplash.com/photos/8p6s8h6BNjg).
  static const String bookingsPromo =
      'https://images.unsplash.com/photo-1664333570948-cb94f2985827?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Wolfgang Hasselmann (unsplash.com/photos/VdgSIq4khdA).
  static const String storeLiveHero =
      'https://images.unsplash.com/photo-1773218373348-34db6bb11662?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Abhishek Sharma (unsplash.com/photos/z8dUDjXEdno).
  static const String navReels =
      'https://images.unsplash.com/photo-1724856605022-106d6dd6e842?w=400&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/OsGg5pDBM9Y).
  static const String servicesHero =
      'https://images.unsplash.com/photo-1722952908681-944d47e45853?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/d9RsO9BHFVQ).
  static const String accountCreated =
      'https://images.unsplash.com/photo-1722952934708-749c22eb2e58?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Matthew Hamilton (unsplash.com/photos/tNCH0sKSZbA).
  static const String helpPortrait =
      'https://images.unsplash.com/photo-1479936343636-73cdc5aae0c3?w=400&q=80&auto=format&fit=crop';
}
