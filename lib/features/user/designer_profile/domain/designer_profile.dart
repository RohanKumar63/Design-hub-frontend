import '../../../../core/utils/maps_launcher.dart';

/// Everything the designer (store) profile page shows (Figma 179:1417, 182:2225).
class DesignerProfile {
  const DesignerProfile({
    required this.id,
    required this.name,
    required this.isVerified,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.area,
    required this.bio,
    required this.bannerUrl,
    required this.categories,
    required this.opensAt,
    required this.closesAt,
    required this.address,
    required this.driveMinutes,
    required this.promoUrl,
    required this.services,
    required this.portfolio,
    required this.reels,
    this.logoUrl,
    this.handle = '',
    this.latitude,
    this.longitude,
    this.featuredCollections = const [],
    this.postCount = 0,
    this.followerCount = 0,
    this.followedByMe,
    this.owner,
    this.socialLinks = const [],
    this.tagline = '',
    this.assistantPhone,
  });

  DesignerProfile copyWith({int? followerCount, bool? followedByMe}) =>
      DesignerProfile(
        id: id,
        name: name,
        isVerified: isVerified,
        rating: rating,
        reviewCount: reviewCount,
        distanceKm: distanceKm,
        area: area,
        bio: bio,
        bannerUrl: bannerUrl,
        categories: categories,
        opensAt: opensAt,
        closesAt: closesAt,
        address: address,
        driveMinutes: driveMinutes,
        promoUrl: promoUrl,
        services: services,
        portfolio: portfolio,
        reels: reels,
        logoUrl: logoUrl,
        handle: handle,
        latitude: latitude,
        longitude: longitude,
        featuredCollections: featuredCollections,
        postCount: postCount,
        followerCount: followerCount ?? this.followerCount,
        followedByMe: followedByMe ?? this.followedByMe,
        owner: owner,
        socialLinks: socialLinks,
        tagline: tagline,
        assistantPhone: assistantPhone,
      );

  final String id;
  final String name;

  /// Social-style handle without the "@", e.g. "aarna.couture". Empty when
  /// the designer has none.
  final String handle;
  final bool isVerified;
  final double rating;
  final int reviewCount;
  final double distanceKm;

  /// Studio position for Get Directions; `null` = use [address].
  final double? latitude;
  final double? longitude;

  /// Locality shown under the name, e.g. "Indiranagar, Bangalore".
  final String area;
  final String bio;

  /// One-line pitch over the banner, e.g. "Premium Bridal & Festive Wear".
  final String tagline;

  /// Pictures from the backend (mock data may use bundled asset paths).
  final String? bannerUrl;
  final String? promoUrl;

  /// Brand logo; when null a monogram is drawn from [name].
  final String? logoUrl;

  /// Speciality labels, e.g. "Bridal Wear". Icons are picked by the UI.
  final List<String> categories;

  /// Today's opening hours; null [opensAt] means closed today.
  final DateTime? opensAt;
  final DateTime? closesAt;
  final String address;
  final int driveMinutes;

  final List<PortfolioItem> featuredCollections;
  final List<DesignerService> services;
  final List<PortfolioItem> portfolio;
  final List<DesignerReel> reels;

  final int postCount;
  final int followerCount;
  final bool? followedByMe;

  /// "About the Designer"; `null` hides the section.
  final StoreOwner? owner;

  /// "Connect with Designer" buttons, in display order.
  final List<StoreSocialLink> socialLinks;

  /// Optional store assistant number ("Store Assistance"); `null` hides it.
  final String? assistantPhone;

  bool get isOpenToday => opensAt != null && closesAt != null;

  /// Where Get Directions goes: the studio pin, else the address.
  MapPlace get place => MapPlace(
    name: name,
    address: address,
    latitude: latitude,
    longitude: longitude,
  );

  /// Reel filter chips: every distinct tag, in first-seen order.
  List<String> get reelTags => {for (final r in reels) r.tag}.toList();
}

/// The person behind a store, shown under "About the Designer".
class StoreOwner {
  const StoreOwner({
    required this.name,
    required this.role,
    required this.about,
    this.photoUrl,
    this.experienceYears = 0,
    this.languages = const [],
    this.skills = const [],
    this.specializations = const [],
    this.highlights = const [],
  });

  final String name;

  /// e.g. "Founder & Designer".
  final String role;
  final String? photoUrl;

  /// Long "About me" text.
  final String about;
  final int experienceYears;
  final List<String> languages;

  /// Techniques, e.g. "Zardozi".
  final List<String> skills;

  /// What they make, e.g. "Bridal Wear".
  final List<String> specializations;

  /// Short credentials under the role, from the backend, e.g.
  /// `["NIFT Alumna", "140+ Brides Styled"]`: the first shows as a badge,
  /// the rest as plain text. Empty = no row.
  final List<String> highlights;
}

/// Links a store shows under "Connect with Designer": the same fields the
/// designer fills on Edit Profile (Social Links: YouTube, Facebook,
/// Pinterest, Other; plus Website), in that order. Unknown names from the
/// backend map to [other].
enum SocialNetworkKind {
  youtube('YouTube'),
  facebook('Facebook'),
  pinterest('Pinterest'),
  other('Other'),
  website('Website');

  const SocialNetworkKind(this.label);

  final String label;

  static SocialNetworkKind parse(String name) => values.firstWhere(
    (k) => k.name == name,
    orElse: () => SocialNetworkKind.other,
  );
}

/// One "Connect with Designer" link.
class StoreSocialLink {
  const StoreSocialLink({required this.network, required this.url});

  final SocialNetworkKind network;
  final String url;
}

class DesignerService {
  const DesignerService({
    required this.id,
    required this.title,
    required this.price,
    required this.turnaroundDays,
    required this.imageUrl,
    this.priceMax,
    this.description = '',
    this.about = '',
    this.iconKey,
    this.photoUrls = const [],
    this.badge,
  });

  final String id;
  final String title;

  /// Small label on the card photo, e.g. the category the designer chose
  /// ("Bridal Wear"); `null` or empty = none.
  final String? badge;

  /// Price range in raw rupees, from [price] up to [priceMax] (`null` =
  /// one fixed price); format with `Formatters.priceRange`.
  final num price;
  final num? priceMax;
  final int turnaroundDays;

  /// Card / list picture.
  final String? imageUrl;

  /// One or two lines for the list card.
  final String description;

  /// Longer "About this Service" text in the detail popup.
  final String about;

  /// Backend icon name (e.g. "bridal", "saree"); unknown or `null` shows a
  /// default icon.
  final String? iconKey;

  /// Gallery in the detail popup. Empty → just [imageUrl].
  final List<String> photoUrls;

  /// What the popup gallery shows: [photoUrls], else the cover alone.
  List<String> get gallery => photoUrls.isNotEmpty
      ? photoUrls
      : [if (imageUrl != null && imageUrl!.isNotEmpty) imageUrl!];
}

class PortfolioItem {
  const PortfolioItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.collectionId,
    this.photoCount = 0,
  });

  final String id;
  final String title;
  final String? imageUrl;

  /// Photos in the collection ("12 PHOTOS" on the tile); 0 = not shown.
  final int photoCount;

  /// Portfolio collection this picture belongs to; tapping it opens that
  /// collection. Null when it has no collection page.
  final String? collectionId;
}

class DesignerReel {
  const DesignerReel({
    required this.id,
    required this.title,
    required this.tag,
    required this.views,
    required this.thumbnailUrl,
    this.posterUrl,
    this.duration = Duration.zero,
    this.postedAt,
    this.isPinned = false,
  });

  final String id;
  final String title;

  /// Clean full-size picture (owner sheets, manage grid).
  final String? posterUrl;
  final Duration duration;
  final DateTime? postedAt;

  /// Pinned by the designer: shown first.
  final bool isPinned;

  /// Filter chip this reel belongs to, e.g. "Bridal".
  final String tag;
  final int views;
  final String? thumbnailUrl;
}
