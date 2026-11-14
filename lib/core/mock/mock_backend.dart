/// The mock "server database" for the user side.
///
/// Every mock repository (home, search, feed, designer store, portfolio,
/// booking) reads designers from [MockBackend.designers], so one designer id
/// means the same name, photos, services and posts on every screen, exactly
/// like a real backend. Screens never import this file; only `Mock…Repository`
/// classes do. When the API is connected those classes are swapped out (see
/// `lib/app/di/services.dart`) and this file is no longer used.
library;

import 'dart:math' as math;

import '../config/api_config.dart';
import '../session/session.dart';
import '../../features/user/discovery/domain/discovery_models.dart';
import 'mock_coupon_offers.dart';
import 'mock_media.dart';

/// One designer row, as the backend would store it. Raw values only.
class MockDesigner {
  // Not const: the lists are edited in place by the designer-side mocks.
  MockDesigner({
    required this.id,
    required this.name,
    required this.handle,
    required this.city,
    required this.area,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.driveMinutes,
    required this.tags,
    required this.categories,
    required this.bio,
    required this.avatarUrl,
    required this.coverUrl,
    required this.bannerUrl,
    required this.promoUrl,
    required this.opensHour,
    required this.closesHour,
    required this.services,
    required this.collections,
    required this.reels,
    required this.posts,
    this.isVerified = true,
    this.isPromoted = false,
    this.followerCount = 0,
    this.tagline = '',
  });

  final String id;
  final String name;

  /// Social-style handle used on the feed, e.g. "stylebyneha".
  final String handle;
  final String city;
  final String area;
  final String address;

  /// Where the studio is; distances are measured to here.
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final int driveMinutes;
  final List<String> tags;
  final List<String> categories;
  final String bio;
  final String avatarUrl;

  /// Card / tile picture (home, search).
  final String coverUrl;
  final String bannerUrl;
  final String? promoUrl;

  /// Opening hours today; `null` [opensHour] = closed today.
  final int? opensHour;
  final int? closesHour;
  final List<MockService> services;

  /// Portfolio categories (collections). The designer adds, renames and
  /// fills them on My Portfolio; customers browse the same list.
  final List<MockCollection> collections;

  final List<MockReel> reels;
  final List<MockPost> posts;
  final bool isVerified;
  final bool isPromoted;
  final int followerCount;

  /// One-line pitch on the designer dashboard banner.
  final String tagline;

  /// Same designer with the fields a designer can edit on My Profile.
  MockDesigner copyWith({
    String? name,
    String? bio,
    String? city,
    String? area,
    String? address,
    double? latitude,
    double? longitude,
  }) => MockDesigner(
    id: id,
    name: name ?? this.name,
    handle: handle,
    city: city ?? this.city,
    area: area ?? this.area,
    address: address ?? this.address,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    rating: rating,
    reviewCount: reviewCount,
    distanceKm: distanceKm,
    driveMinutes: driveMinutes,
    tags: tags,
    categories: categories,
    bio: bio ?? this.bio,
    avatarUrl: avatarUrl,
    coverUrl: coverUrl,
    bannerUrl: bannerUrl,
    promoUrl: promoUrl,
    opensHour: opensHour,
    closesHour: closesHour,
    services: services,
    collections: collections,
    reels: reels,
    posts: posts,
    isVerified: isVerified,
    isPromoted: isPromoted,
    followerCount: followerCount,
    tagline: tagline,
  );
}

/// The person behind a store ("About the Designer" on the store page).
class MockStoreOwner {
  const MockStoreOwner({
    required this.name,
    this.role = 'Founder & Designer',
    this.photoUrl,
    this.about,
    this.experienceYears = 0,
    this.languages = const [],
    this.skills = const [],
    this.specializations,
    this.highlights = const [],
  });

  final String name;
  final String role;

  /// Badges under the role, e.g. "NIFT Alumna".
  final List<String> highlights;

  /// `null` = the store's own avatar.
  final String? photoUrl;

  /// Long "About me" text; `null` = the store bio.
  final String? about;
  final int experienceYears;
  final List<String> languages;

  /// Techniques, e.g. "Zardozi".
  final List<String> skills;

  /// What they make; `null` = the store's categories.
  final List<String>? specializations;

  MockStoreOwner copyWith({
    String? name,
    String? about,
    int? experienceYears,
    List<String>? languages,
    List<String>? skills,
    List<String>? specializations,
  }) => MockStoreOwner(
    name: name ?? this.name,
    role: role,
    photoUrl: photoUrl,
    about: about ?? this.about,
    experienceYears: experienceYears ?? this.experienceYears,
    languages: languages ?? this.languages,
    skills: skills ?? this.skills,
    specializations: specializations ?? this.specializations,
    highlights: highlights,
  );
}

class MockService {
  const MockService(
    this.id,
    this.title,
    this.price,
    this.days,
    this.imageUrl, {
    this.description = '',
    this.about = '',
    this.iconKey = '',
    this.photoUrls = const [],
    this.category = '',
    this.status = 'active',
    this.priceMax,
  });

  final String id;
  final String title;

  /// Lowest price in rupees (the range starts here).
  final num price;

  /// Highest price; `null` = filled in by [MockBackend.serviceDetails].
  final num? priceMax;
  final int days;
  final String imageUrl;

  /// Empty values are filled from a template by [MockBackend.serviceDetails].
  final String description;
  final String about;
  final String iconKey;
  final List<String> photoUrls;

  /// Designer-chosen category, e.g. "Bridal Wear" (empty = from the title).
  final String category;

  /// "active" (customers can book), "inactive" or "draft".
  final String status;
}

class MockCollection {
  const MockCollection(this.id, this.title, this.photoUrls);

  final String id;
  final String title;
  final List<String> photoUrls;
}

class MockReel {
  const MockReel(
    this.id,
    this.title,
    this.tag,
    this.views,
    this.thumbnailUrl, {
    this.mediaUrl = '',
    this.videoUrl,
    this.caption = '',
    this.hashtags = const [],
    this.likes = 0,
    this.daysAgo = 0,
    this.seconds = 30,
    this.location,
    this.audience = 'public',
  });

  final String id;
  final String title;
  final String tag;
  final int views;

  /// Grid tile (may have the title baked in).
  final String thumbnailUrl;

  /// Full-screen poster for the reel player, shown while the video loads.
  final String mediaUrl;

  /// The reel's video (MP4 on a CDN). `null` = poster only.
  final String? videoUrl;
  final String caption;
  final List<String> hashtags;
  final int likes;
  final int daysAgo;

  /// Video length.
  final int seconds;
  final String? location;

  /// "public" or "followers".
  final String audience;
}

class MockPost {
  const MockPost({
    required this.id,
    required this.hoursAgo,
    required this.mediaUrls,
    required this.aspectRatio,
    required this.likeCount,
    required this.title,
    required this.caption,
    required this.tags,
    this.location,
    this.audience = 'public',
    this.productIds = const [],
  });

  final String id;
  final int hoursAgo;
  final List<String> mediaUrls;
  final double aspectRatio;
  final int likeCount;
  final String title;
  final String caption;
  final List<String> tags;
  final String? location;

  /// "public" or "followers".
  final String audience;

  /// Services tagged on the post ("Tag Products").
  final List<String> productIds;
}

/// One bookable time window of a weekday (minutes after midnight).
class MockSlot {
  const MockSlot(this.id, this.start, this.end, this.capacity);

  final String id;
  final int start;
  final int end;

  /// Clients who can book this window.
  final int capacity;
}

/// Time the designer blocked ("Add Unavailable Time").
class MockBlock {
  const MockBlock({
    required this.id,
    required this.date,
    required this.reason,
    this.start,
    this.end,
    this.note = '',
  });

  final String id;

  /// Day only (time ignored).
  final DateTime date;

  /// Minutes after midnight; both `null` = the whole day.
  final int? start;
  final int? end;

  /// "personal", "travel", "holiday", "health" or "other".
  final String reason;
  final String note;

  bool get fullDay => start == null || end == null;
}

/// A designer's weekly working hours, booking rules and blocked time.
class MockSchedule {
  MockSchedule({
    required this.accepting,
    required this.open,
    required this.slots,
    required this.advanceNoticeHours,
    required this.urgentBookings,
    List<MockBlock>? blocks,
  }) : blocks = blocks ?? [];

  bool accepting;

  /// Weekdays (1 = Monday … 7 = Sunday) the designer works.
  Set<int> open;

  /// Windows per weekday (kept even while the day is switched off).
  Map<int, List<MockSlot>> slots;
  int advanceNoticeHours;
  bool urgentBookings;
  final List<MockBlock> blocks;
}

typedef _Snapshot = ({
  MockDesigner designer,
  List<MockPost> posts,
  List<MockReel> reels,
  List<MockService> services,
  List<MockCollection> collections,
});

abstract final class MockBackend {
  // ---- Shared picture pools (real photos on the CDN, see MockMedia) ----

  static const _bridalPhotos = [
    MockMedia.bridal01,
    MockMedia.bridal02,
    MockMedia.bridal03,
    MockMedia.bridal04,
    MockMedia.bridal05,
    MockMedia.bridal06,
    MockMedia.bridal07,
    MockMedia.bridal08,
    MockMedia.bridal09,
    MockMedia.bridal10,
    MockMedia.bridal11,
    MockMedia.bridal12,
  ];

  static MockCollection _bridal(int from, int count) => MockCollection(
    'bridal',
    'Bridal',
    [for (var i = 0; i < count; i++) _bridalPhotos[(from + i) % 12]],
  );

  static const _saree = MockCollection('saree', 'Saree', [
    MockMedia.collectionSaree,
    MockMedia.portfolio3,
  ]);
  static const _festive = MockCollection('festive', 'Festive Wear', [
    MockMedia.collectionFestive,
    MockMedia.portfolio2,
  ]);
  static const _custom = MockCollection('custom', 'Custom Design', [
    MockMedia.collectionCustom,
    MockMedia.portfolio4,
  ]);
  static const _blouse = MockCollection('blouse', 'Blouse Designs', [
    MockMedia.collectionBlouse,
    MockMedia.serviceBlouseDesign,
  ]);

  static const _allReels = [
    MockReel(
      'r-a',
      'A bridal look for forever',
      'Bridal',
      12400,
      MockMedia.posterBridalRedLehenga,
      mediaUrl: MockMedia.posterBridalRedLehenga,
      videoUrl: MockMedia.videoBridalRedLehenga,
      caption: 'Timeless bridal elegance ❤️',
      hashtags: ['BridalWear', 'Lehenga', 'IndianWear'],
      likes: 2400,
      daysAgo: 1,
    ),
    MockReel(
      'r-b',
      'Crafted with care',
      'Behind the Scenes',
      8700,
      MockMedia.posterBridalBangles,
      mediaUrl: MockMedia.posterBridalBangles,
      videoUrl: MockMedia.videoBridalBangles,
      caption: 'Every stitch, crafted with care ✨',
      hashtags: ['Handcrafted', 'BehindTheScenes'],
      likes: 1300,
      daysAgo: 2,
    ),
    MockReel(
      'r-c',
      'Real Brides Real Stories',
      'Client Stories',
      24100,
      MockMedia.posterBridalVeil,
      mediaUrl: MockMedia.posterBridalVeil,
      videoUrl: MockMedia.videoBridalVeil,
      caption: 'Real brides, real stories 💍',
      hashtags: ['RealBride', 'ClientStories', 'BridalWear'],
      likes: 5200,
      daysAgo: 3,
    ),
    MockReel(
      'r-d',
      'Behind the Scenes',
      'Behind the Scenes',
      6300,
      MockMedia.posterBridalGettingReady,
      mediaUrl: MockMedia.posterBridalGettingReady,
      videoUrl: MockMedia.videoBridalGettingReady,
      caption: 'A day inside our atelier',
      hashtags: ['Atelier', 'BehindTheScenes'],
      likes: 890,
      daysAgo: 4,
    ),
    MockReel(
      'r-e',
      'New Collection Alert',
      'Bridal',
      18900,
      MockMedia.posterBridalPortrait,
      mediaUrl: MockMedia.posterBridalPortrait,
      videoUrl: MockMedia.videoBridalPortrait,
      caption: 'Our new bridal collection is here 🌸',
      hashtags: ['NewCollection', 'BridalWear', 'Couture'],
      likes: 3600,
      daysAgo: 5,
    ),
    MockReel(
      'r-f',
      'Saree Elegance Never Fades',
      'Saree',
      11200,
      MockMedia.posterSilkSaree,
      mediaUrl: MockMedia.posterSilkSaree,
      videoUrl: MockMedia.videoSilkSaree,
      caption: 'Saree elegance never fades',
      hashtags: ['Saree', 'Handloom', 'IndianWear'],
      likes: 1900,
      daysAgo: 6,
    ),
    MockReel(
      'r-g',
      'Traditional look',
      'Bridal',
      9100,
      MockMedia.posterBridalNath,
      mediaUrl: MockMedia.posterBridalNath,
      videoUrl: MockMedia.videoBridalNath,
      caption: 'Rooted in tradition, made for you',
      hashtags: ['Traditional', 'BridalWear'],
      likes: 1500,
      daysAgo: 7,
    ),
    MockReel(
      'r-h',
      'From Sketch to Reality',
      'Behind the Scenes',
      7400,
      MockMedia.posterBridalJewellery,
      mediaUrl: MockMedia.posterBridalJewellery,
      videoUrl: MockMedia.videoBridalJewellery,
      caption: 'From sketch to reality ✏️',
      hashtags: ['DesignProcess', 'CustomDesign'],
      likes: 1100,
      daysAgo: 8,
    ),
    MockReel(
      'r-i',
      'Traditional Meets Modern',
      'Saree',
      5600,
      MockMedia.posterPurpleSaree,
      mediaUrl: MockMedia.posterPurpleSaree,
      videoUrl: MockMedia.videoPurpleSaree,
      caption: 'Where traditional meets modern',
      hashtags: ['Saree', 'ModernIndian'],
      likes: 760,
      daysAgo: 9,
    ),
    MockReel(
      'r-j',
      'Ivory gown',
      'Gown',
      8700,
      MockMedia.posterBridalLook,
      mediaUrl: MockMedia.posterBridalLook,
      videoUrl: MockMedia.videoBridalLook,
      caption: 'An ivory gown for the reception',
      hashtags: ['Gown', 'Reception'],
      likes: 1400,
      daysAgo: 10,
    ),
    MockReel(
      'r-k',
      'Emerald saree',
      'Saree',
      15200,
      MockMedia.posterBridalCloseUp,
      mediaUrl: MockMedia.posterBridalCloseUp,
      videoUrl: MockMedia.videoBridalCloseUp,
      caption: 'Emerald silk for the festive season',
      hashtags: ['Saree', 'Festive'],
      likes: 2800,
      daysAgo: 11,
    ),
    MockReel(
      'r-l',
      'Festive edit',
      'Festive',
      9300,
      MockMedia.posterPurpleSaree,
      mediaUrl: MockMedia.posterPurpleSaree,
      videoUrl: MockMedia.videoPurpleSaree,
      caption: 'Our festive edit is live 🪔',
      hashtags: ['FestiveWear', 'Celebration'],
      likes: 1700,
      daysAgo: 12,
    ),
  ];

  /// [count] reels starting at [from], with ids unique to [designerId].
  static List<MockReel> _reels(String designerId, int from, int count) => [
    for (var i = 0; i < count; i++)
      () {
        final r = _allReels[(from + i) % _allReels.length];
        return MockReel(
          '$designerId-${r.id}',
          r.title,
          r.tag,
          r.views,
          r.thumbnailUrl,
          mediaUrl: r.mediaUrl,
          videoUrl: r.videoUrl,
          caption: r.caption,
          hashtags: r.hashtags,
          likes: r.likes,
          daysAgo: r.daysAgo + i,
          seconds: 26 + (r.views + i * 7) % 23,
        );
      }(),
  ];

  // ---- Service details (popup text, icon, gallery) ----

  /// Templates by kind; the first whose keyword is in the title wins, so
  /// the more specific kinds come first ("Bridal Blouse" is a blouse).
  static const _serviceKinds = [
    (
      ['blouse'],
      'blouse',
      'Elegant blouse designs to complete your look. Custom fittings available.',
      'From classic cuts to statement backs, every blouse is drafted to your measurements and finished with hand embroidery, so it fits perfectly and pairs with your saree or lehenga.',
      [
        MockMedia.blouseDesign,
        MockMedia.serviceBlouseDesign,
        MockMedia.collectionBlouse,
      ],
    ),
    (
      ['choli', 'festive'],
      'festive',
      'Perfect for festivals and celebrations. Modern and traditional designs.',
      'Celebrate in colour. Our festive edit mixes traditional craft with modern silhouettes, made in your size and palette in time for the occasion.',
      [
        MockMedia.lehengaCholi,
        MockMedia.collectionFestive,
        MockMedia.portfolio2,
      ],
    ),
    (
      ['sherwani', 'men', 'kurta'],
      'menswear',
      'Royal attire for your special moments. Custom designs and fittings.',
      'Tailored menswear with fine fabrics and hand-finished details. We take your measurements, help you pick the fabric and fit you until it is just right.',
      [MockMedia.sherwani, MockMedia.serviceCustomSaree],
    ),
    (
      ['fabric'],
      'fabric',
      'Premium fabrics for premium outfits. Get expert guidance on fabric and material.',
      'Not sure which fabric suits your design? Sit with our team, feel the materials and get advice on drape, colour and care before your outfit is made.',
      [MockMedia.fabricSelection, MockMedia.serviceOccasionWear],
    ),
    (
      ['saree'],
      'saree',
      'Tailored sarees for your unique style. Wide range of fabrics and designs.',
      'Choose from silks, organzas and handlooms, then make it yours with custom borders, embroidery and a matching blouse.',
      [MockMedia.customSaree, MockMedia.collectionSaree, MockMedia.portfolio3],
    ),
    (
      ['gown', 'reception'],
      'gown',
      'Evening and reception gowns, made to measure.',
      'Flowing silhouettes with hand-placed embellishment, designed with you for receptions, cocktails and parties.',
      [MockMedia.reel2, MockMedia.portfolio1],
    ),
    (
      ['lehenga', 'bridal'],
      'bridal',
      'Exquisite bridal wear for your special day. Customized designs with premium fabrics.',
      'Make your big day unforgettable with our custom-designed bridal lehengas. From traditional to contemporary styles, our expert designers create exquisite outfits that reflect your unique personality and make you feel truly special.',
      [
        MockMedia.bridalDetail,
        MockMedia.bridal01,
        MockMedia.bridal02,
        MockMedia.bridal03,
        MockMedia.bridal04,
      ],
    ),
  ];

  static const _customKind = (
    <String>[],
    'custom',
    'Made to measure by our designers, from sketch to final fitting.',
    'Share your idea and our designers will sketch it, pick fabrics with you and fit it until it is perfect.',
    <String>[],
  );

  /// [s] with empty description, about, icon and photos filled from its
  /// kind.
  static MockService serviceDetails(MockService s) {
    final title = s.title.toLowerCase();
    final kind = _serviceKinds.firstWhere(
      (k) => k.$1.any(title.contains),
      orElse: () => _customKind,
    );
    // The kind's gallery leads (larger photos), then the card cover.
    final photos = s.photoUrls.isNotEmpty
        ? s.photoUrls
        : [...kind.$5, if (!kind.$5.contains(s.imageUrl)) s.imageUrl];
    return MockService(
      s.id,
      s.title,
      s.price,
      s.days,
      s.imageUrl,
      // Rows without a top price get a typical range (about +60 %,
      // rounded to ₹500); the real backend stores both.
      priceMax: s.priceMax ?? (s.price * 1.6 / 500).round() * 500,
      description: s.description.isNotEmpty ? s.description : kind.$3,
      about: s.about.isNotEmpty ? s.about : kind.$4,
      iconKey: s.iconKey.isNotEmpty ? s.iconKey : kind.$2,
      photoUrls: photos,
      category: s.category,
    );
  }

  // ---- Older posts (fills each store's Post grid) ----

  static const _archivePhotos = [
    ..._bridalPhotos,
    MockMedia.collectionSaree,
    MockMedia.collectionFestive,
    MockMedia.collectionCustom,
    MockMedia.collectionOccasion,
    MockMedia.collectionBlouse,
    MockMedia.portfolio1,
    MockMedia.portfolio2,
    MockMedia.portfolio3,
    MockMedia.portfolio4,
    MockMedia.serviceBridalLehenga,
    MockMedia.serviceCustomSaree,
    MockMedia.serviceOccasionWear,
  ];

  static const _archiveTopics = [
    ('Bridal Edit', 'Hand-finished for the big day.', ['Bridal', 'Lehenga']),
    ('Festive Drape', 'Colour and shine for the season.', ['Festive', 'Saree']),
    ('Everyday Ease', 'Light fabrics, easy silhouettes.', ['Casual']),
    ('Custom Fit', 'Made to your measurements.', ['Custom Design']),
    ('Blouse Stories', 'Details that finish the look.', ['Blouse', 'Festive']),
    (
      'Reception Ready',
      'Evening looks with quiet sparkle.',
      ['Bridal', 'Gown'],
    ),
  ];

  /// [count] older posts for [designerId] (a day apart, after the newest
  /// hand-written ones), each with its own photos.
  static List<MockPost> _archive(String designerId, int count) {
    final seed = designerId.codeUnits.fold(0, (a, c) => a + c);
    return [
      for (var i = 0; i < count; i++)
        () {
          final topic = _archiveTopics[(seed + i) % _archiveTopics.length];
          final first = (seed + i * 3) % _archivePhotos.length;
          final photos = i.isEven ? 2 : 1;
          return MockPost(
            id: '$designerId-a$i',
            hoursAgo: 30 + i * 26,
            mediaUrls: [
              for (var k = 0; k < photos; k++)
                _archivePhotos[(first + k) % _archivePhotos.length],
            ],
            aspectRatio: 4 / 5,
            likeCount: 300 + (seed * (i + 7)) % 1900,
            title: topic.$1,
            caption: topic.$2,
            tags: topic.$3,
          );
        }(),
    ];
  }

  // ---- Designers ----

  /// Sample stores, posts and reels. Off when the app talks to the real
  /// server (`USE_MOCK=false`): then [designers] is empty and [designer]
  /// finds nothing, so production never shows sample data.
  static bool sampleData = ApiConfig.useMockData;

  /// Every sample designer; empty when [sampleData] is off.
  static List<MockDesigner> get designers => sampleData ? _designers : [];

  static final List<MockDesigner> _designers = [
    MockDesigner(
      id: 'aarna-couture',
      name: 'Aarna Couture',
      handle: 'aarna.couture',
      city: 'Bangalore, India',
      area: 'Indiranagar, Bangalore',
      address: '12th Main Road, Indiranagar, Bangalore - 560038',
      latitude: 12.9784,
      longitude: 77.6408,
      rating: 4.8,
      reviewCount: 120,
      distanceKm: 1.2,
      driveMinutes: 5,
      tags: const ['Bridal', 'Lehenga', 'Custom Design'],
      categories: const ['Bridal Wear', 'Custom Design', 'Festive Wear'],
      bio: 'Bridal, festive and contemporary wear designed for your special moments.',
      avatarUrl: MockMedia.aarnaDesignerPortraitAsset,
      coverUrl: MockMedia.aarnaStorefrontAsset,
      bannerUrl: MockMedia.aarnaStorefrontAsset,
      promoUrl: MockMedia.aarnaPromo,
      opensHour: 10,
      closesHour: 20,
      followerCount: 12500,
      tagline: 'Premium Bridal & Festive Wear',
      isPromoted: true,
      services: [
        MockService(
          'aarna-s1',
          'Bridal Lehenga',
          15000,
          7,
          MockMedia.bridalLehenga,
          category: 'Bridal',
        ),
        MockService(
          'aarna-s2',
          'Custom Saree',
          8000,
          5,
          MockMedia.customSaree,
          category: 'Handloom',
        ),
        MockService(
          'aarna-s3',
          'Blouse Design',
          3000,
          3,
          MockMedia.blouseDesign,
          category: 'Festive',
        ),
        MockService(
          'aarna-s5',
          'Sherwani (Men’s Wear)',
          18000,
          7,
          MockMedia.sherwani,
        ),
        MockService(
          'aarna-s6',
          'Fabric Selection',
          5000,
          3,
          MockMedia.fabricSelection,
        ),
      ],
      collections: [_bridal(0, 12), _saree, _festive, _custom, _blouse],
      reels: _reels('aarna-couture', 0, 9),
      posts: [
        ..._archive('aarna-couture', 8),
        ...const [
          MockPost(
            id: 'aarna-p1',
            hoursAgo: 3,
            mediaUrls: [
              MockMedia.bridal01,
              MockMedia.bridal02,
              MockMedia.bridal03,
            ],
            aspectRatio: 4 / 5,
            likeCount: 2100,
            title: 'The Royal Red Edit',
            caption: 'Our new bridal lehengas, hand-embroidered in zari.',
            tags: ['Bridal', 'Lehenga'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'style-by-neha',
      name: 'Style by Neha',
      handle: 'stylebyneha',
      city: 'Bangalore, India',
      area: 'Koramangala, Bangalore',
      address: '80 Feet Road, Koramangala, Bangalore - 560034',
      latitude: 12.9352,
      longitude: 77.6245,
      rating: 4.7,
      reviewCount: 98,
      distanceKm: 2.1,
      driveMinutes: 9,
      tags: const ['Bridal', 'Handwork'],
      categories: const ['Bridal Wear', 'Custom Design'],
      bio: 'Pastel bridal wear with hand embroidery, made to measure.',
      avatarUrl: MockMedia.nehaAvatar,
      coverUrl: MockMedia.nehaAvatar,
      bannerUrl: MockMedia.storefront,
      promoUrl: MockMedia.feedBridal,
      opensHour: 11,
      closesHour: 19,
      followerCount: 8400,
      services: [
        MockService(
          'neha-s1',
          'Pastel Bridal Lehenga',
          22000,
          10,
          MockMedia.serviceBridalLehenga,
        ),
        MockService(
          'neha-s2',
          'Hand-Embroidered Blouse',
          4500,
          4,
          MockMedia.serviceBlouseDesign,
        ),
      ],
      collections: [_bridal(2, 8), _blouse, _custom],
      reels: _reels('style-by-neha', 4, 5),
      posts: [
        ..._archive('style-by-neha', 5),
        ...const [
          MockPost(
            id: 'neha-p1',
            hoursAgo: 2,
            mediaUrls: [
              MockMedia.feedBridal,
              MockMedia.bridal04,
              MockMedia.bridal05,
            ],
            aspectRatio: 390 / 216,
            likeCount: 1200,
            title: 'Pastel Elegance',
            caption: 'A hand-embroidered lehenga for your special days 🍃',
            tags: ['Bridal', 'Lehenga', 'Handwork'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'aayra-designs',
      name: 'Aayra Designs',
      handle: 'aayra.designs',
      city: 'Bangalore, India',
      area: 'HSR Layout, Bangalore',
      address: '27th Main, HSR Layout Sector 1, Bangalore - 560102',
      latitude: 12.9116,
      longitude: 77.6389,
      rating: 4.6,
      reviewCount: 86,
      distanceKm: 2.8,
      driveMinutes: 12,
      tags: const ['Festive', 'Couture'],
      categories: const ['Festive Wear', 'Custom Design'],
      bio: 'Draped in tradition, tailored for today. Couture for every festival.',
      avatarUrl: MockMedia.aayraAvatar,
      coverUrl: MockMedia.aayraAvatar,
      bannerUrl: MockMedia.feedAtelier,
      promoUrl: MockMedia.collectionFestive,
      opensHour: 10,
      closesHour: 21,
      followerCount: 6100,
      services: [
        MockService(
          'aayra-s1',
          'Festive Anarkali',
          9500,
          6,
          MockMedia.serviceCustomSaree,
        ),
        MockService(
          'aayra-s2',
          'Couture Gown',
          18000,
          12,
          MockMedia.serviceOccasionWear,
        ),
        MockService(
          'aayra-s3',
          'Occasion Saree Draping',
          2500,
          1,
          MockMedia.serviceSaree,
        ),
      ],
      collections: [_festive, _custom],
      reels: _reels('aayra-designs', 9, 4),
      posts: [
        ..._archive('aayra-designs', 6),
        ...const [
          MockPost(
            id: 'aayra-p1',
            hoursAgo: 5,
            mediaUrls: [MockMedia.feedAtelier, MockMedia.collectionFestive],
            aspectRatio: 390 / 252,
            likeCount: 860,
            title: 'Atelier Moments',
            caption: 'Draped in tradition, tailored for today.',
            tags: ['Festive', 'Couture'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'meher-studio',
      name: 'Meher Studio',
      handle: 'meher.studio',
      city: 'Bangalore, India',
      area: 'Jayanagar, Bangalore',
      address: '9th Block, Jayanagar, Bangalore - 560069',
      latitude: 12.925,
      longitude: 77.5938,
      rating: 4.5,
      reviewCount: 64,
      distanceKm: 3.4,
      driveMinutes: 15,
      tags: const ['Casual', 'Indo-Western'],
      categories: const ['Custom Design'],
      bio: 'Easy everyday Indo-Western pieces with a handcrafted touch.',
      avatarUrl: MockMedia.meherAvatar,
      coverUrl: MockMedia.designerCard2,
      bannerUrl: MockMedia.storeBanner,
      promoUrl: MockMedia.collectionCustom,
      opensHour: 11,
      closesHour: 20,
      followerCount: 3900,
      services: [
        MockService(
          'meher-s1',
          'Indo-Western Co-ord',
          6500,
          5,
          MockMedia.serviceCustomSaree,
        ),
        MockService(
          'meher-s2',
          'Kurta Set',
          3500,
          4,
          MockMedia.serviceBlouseForm,
        ),
      ],
      collections: [_custom],
      reels: _reels('meher-studio', 6, 4),
      posts: [
        ..._archive('meher-studio', 4),
        ...const [
          MockPost(
            id: 'meher-p1',
            hoursAgo: 20,
            mediaUrls: [MockMedia.collectionCustom, MockMedia.portfolio4],
            aspectRatio: 4 / 5,
            likeCount: 430,
            title: 'Weekend Ease',
            caption: 'Breezy co-ords for long sunny days ☀️',
            tags: ['Casual', 'Indo-Western'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'house-of-sana',
      name: 'House of Sana',
      handle: 'houseofsana',
      city: 'Bangalore, India',
      area: 'Whitefield, Bangalore',
      address: 'ITPL Main Road, Whitefield, Bangalore - 560066',
      latitude: 12.9698,
      longitude: 77.75,
      rating: 4.4,
      reviewCount: 52,
      distanceKm: 4.1,
      driveMinutes: 18,
      tags: const ['Saree', 'Festive'],
      categories: const ['Festive Wear', 'Bridal Wear'],
      bio: 'Handwoven sarees and festive blouses from our own looms.',
      avatarUrl: MockMedia.sanaAvatar,
      coverUrl: MockMedia.designerCard3,
      bannerUrl: MockMedia.profileBanner,
      promoUrl: MockMedia.collectionSaree,
      opensHour: 10,
      closesHour: 19,
      followerCount: 5200,
      services: [
        MockService(
          'sana-s1',
          'Handwoven Saree',
          12000,
          8,
          MockMedia.serviceSaree,
        ),
        MockService(
          'sana-s2',
          'Festive Blouse',
          3200,
          3,
          MockMedia.serviceBlouseDesign,
        ),
      ],
      collections: [_saree, _festive, _blouse],
      reels: _reels('house-of-sana', 5, 4),
      posts: [
        ..._archive('house-of-sana', 5),
        ...const [
          MockPost(
            id: 'sana-p1',
            hoursAgo: 30,
            mediaUrls: [MockMedia.collectionSaree, MockMedia.portfolio3],
            aspectRatio: 4 / 5,
            likeCount: 980,
            title: 'Woven Stories',
            caption: 'Six yards of Kanjeevaram, straight from our looms.',
            tags: ['Festive', 'Saree'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'dhan-mill',
      name: 'Dhan Mill',
      handle: 'dhanmill',
      city: 'New Delhi, India',
      area: 'Chhatarpur, New Delhi',
      address: 'Dhan Mill Compound, Chhatarpur, New Delhi - 110074',
      latitude: 28.496,
      longitude: 77.184,
      rating: 4.8,
      reviewCount: 128,
      distanceKm: 2.4,
      driveMinutes: 10,
      tags: const ['Bridal', 'Lehenga', 'Custom Design'],
      categories: const ['Bridal Wear', 'Custom Design', 'Festive Wear'],
      bio: 'Heirloom bridal lehengas and couture from the heart of Delhi.',
      avatarUrl: MockMedia.designerCard1,
      coverUrl: MockMedia.designerCard1,
      bannerUrl: MockMedia.storefront,
      promoUrl: MockMedia.feedBridal,
      opensHour: 11,
      closesHour: 20,
      followerCount: 21400,
      services: [
        MockService(
          'dhan-s1',
          'Heirloom Bridal Lehenga',
          45000,
          21,
          MockMedia.serviceBridalStudio,
        ),
        MockService(
          'dhan-s2',
          'Couture Sherwani',
          32000,
          14,
          MockMedia.serviceOccasionWear,
        ),
      ],
      collections: [_bridal(4, 10), _festive, _custom],
      reels: _reels('dhan-mill', 0, 6),
      posts: [
        ..._archive('dhan-mill', 5),
        ...const [
          MockPost(
            id: 'dhan-p1',
            hoursAgo: 8,
            mediaUrls: [
              MockMedia.bridal06,
              MockMedia.bridal07,
              MockMedia.bridal08,
              MockMedia.bridal09,
            ],
            aspectRatio: 4 / 5,
            likeCount: 3400,
            title: 'Heirloom Gold',
            caption: 'Every motif hand-stitched over 400 hours.',
            tags: ['Bridal', 'Lehenga'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'tarun-tahiliani',
      name: 'Tarun Tahiliani',
      handle: 'taruntahiliani',
      city: 'Mumbai, India',
      area: 'Bandra West, Mumbai',
      address: 'Linking Road, Bandra West, Mumbai - 400050',
      latitude: 19.0596,
      longitude: 72.8295,
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      driveMinutes: 14,
      tags: const ['Indo-Western', 'Fusion', 'Party Wear'],
      categories: const ['Custom Design'],
      bio: 'Indian couture with a modern, fluid silhouette.',
      avatarUrl: MockMedia.designerCard2,
      coverUrl: MockMedia.designerCard2,
      bannerUrl: MockMedia.storeBanner,
      promoUrl: MockMedia.collectionOccasion,
      opensHour: 11,
      closesHour: 21,
      followerCount: 18700,
      services: [
        MockService(
          'tarun-s1',
          'Draped Gown',
          28000,
          12,
          MockMedia.serviceOccasionWear,
        ),
        MockService(
          'tarun-s2',
          'Fusion Co-ord',
          14000,
          8,
          MockMedia.serviceCustomSaree,
        ),
      ],
      collections: [_custom, _festive],
      reels: _reels('tarun-tahiliani', 9, 3),
      posts: [
        ..._archive('tarun-tahiliani', 4),
        ...const [
          MockPost(
            id: 'tarun-p1',
            hoursAgo: 48,
            mediaUrls: [MockMedia.collectionOccasion, MockMedia.reel2],
            aspectRatio: 4 / 5,
            likeCount: 2700,
            title: 'Fluid Drapes',
            caption: 'Party season, reimagined.',
            tags: ['Festive', 'Couture'],
          ),
        ],
      ],
    ),
    MockDesigner(
      id: 'anita-dongre',
      name: 'Anita Dongre',
      handle: 'anitadongre',
      city: 'Bangalore, India',
      area: 'UB City, Bangalore',
      address: 'UB City, Vittal Mallya Road, Bangalore - 560001',
      latitude: 12.9716,
      longitude: 77.5963,
      rating: 4.7,
      reviewCount: 112,
      distanceKm: 2.8,
      driveMinutes: 11,
      tags: const ['Pret Wear', 'Saree'],
      categories: const ['Festive Wear'],
      bio: 'Sustainable craft-led pret and sarees.',
      avatarUrl: MockMedia.designerCard3,
      coverUrl: MockMedia.designerCard3,
      bannerUrl: MockMedia.profileBanner,
      promoUrl: MockMedia.collectionSaree,
      opensHour: 10,
      closesHour: 20,
      followerCount: 15300,
      services: [
        MockService(
          'anita-s1',
          'Pret Kurta Set',
          7500,
          5,
          MockMedia.serviceBlouseForm,
        ),
        MockService(
          'anita-s2',
          'Craft Saree',
          16000,
          9,
          MockMedia.serviceSaree,
        ),
      ],
      collections: [_saree],
      reels: _reels('anita-dongre', 10, 3),
      posts: _archive('anita-dongre', 4),
    ),
    MockDesigner(
      id: 'meera-couture',
      name: 'Meera Couture',
      handle: 'meeracouture',
      city: 'Bangalore, India',
      area: 'Indiranagar, Bangalore',
      address: '100 Feet Road, Indiranagar, Bangalore - 560038',
      latitude: 12.9719,
      longitude: 77.6412,
      rating: 4.8,
      reviewCount: 120,
      distanceKm: 1.2,
      driveMinutes: 5,
      tags: const ['Bridal Wear', 'Lehenga', 'Custom Design'],
      categories: const ['Bridal Wear', 'Custom Design'],
      bio: 'Custom bridal lehengas, fitted in three sittings.',
      avatarUrl: MockMedia.featured2,
      coverUrl: MockMedia.storefront,
      bannerUrl: MockMedia.storefront,
      promoUrl: MockMedia.aarnaPromo,
      opensHour: 10,
      closesHour: 20,
      followerCount: 9800,
      services: [
        MockService(
          'meera-s1',
          'Custom Bridal Lehenga',
          19000,
          9,
          MockMedia.serviceBridalLehenga,
        ),
        MockService(
          'meera-s2',
          'Bridal Blouse',
          4000,
          3,
          MockMedia.serviceBlouseForm,
        ),
      ],
      collections: [_bridal(6, 9), _custom],
      reels: _reels('meera-couture', 2, 4),
      posts: _archive('meera-couture', 3),
    ),
    MockDesigner(
      id: 'the-silk-room',
      name: 'The Silk Room',
      handle: 'thesilkroom',
      city: 'Bangalore, India',
      area: 'Koramangala, Bangalore',
      address: '5th Block, Koramangala, Bangalore - 560095',
      latitude: 12.934,
      longitude: 77.619,
      rating: 4.6,
      reviewCount: 98,
      distanceKm: 2.1,
      driveMinutes: 9,
      tags: const ['Sarees', 'Ethnic Wear'],
      categories: const ['Festive Wear'],
      bio: 'Pure silk sarees, curated from weavers across India.',
      avatarUrl: MockMedia.featured3,
      coverUrl: MockMedia.shopInterior,
      bannerUrl: MockMedia.shopInterior,
      promoUrl: MockMedia.collectionSaree,
      opensHour: 10,
      closesHour: 21,
      followerCount: 4300,
      services: [
        MockService(
          'silk-s1',
          'Silk Saree Styling',
          2000,
          1,
          MockMedia.serviceSaree,
        ),
        MockService(
          'silk-s2',
          'Saree Blouse Stitching',
          1800,
          3,
          MockMedia.serviceBlouseDesign,
        ),
      ],
      collections: [_saree, _blouse],
      reels: _reels('the-silk-room', 5, 2),
      posts: _archive('the-silk-room', 3),
    ),
    MockDesigner(
      id: 'aarohi-couture',
      name: 'Aarohi Couture',
      handle: 'aarohi.couture',
      city: 'Bangalore, India',
      area: 'Indiranagar, Bangalore',
      address: '12th Main Road, Indiranagar, Bangalore - 560038',
      latitude: 12.9784,
      longitude: 77.6408,
      rating: 4.8,
      reviewCount: 128,
      distanceKm: 2.4,
      driveMinutes: 10,
      tags: const ['Bridal', 'Lehengas', 'Custom Design'],
      categories: const ['Bridal Wear', 'Custom Design', 'Festive Wear'],
      bio: 'Bespoke bridal lehengas, festive wear and custom designs.',
      avatarUrl: MockMedia.featured1,
      coverUrl: MockMedia.shopInterior,
      bannerUrl: MockMedia.aarnaStorefront,
      promoUrl: MockMedia.bridal01,
      opensHour: 10,
      closesHour: 20,
      followerCount: 12500,
      isVerified: true,
      services: [
        MockService(
          'aarohi-s1',
          'Bridal Lehenga',
          45000,
          21,
          MockMedia.bridalLehenga,
        ),
        MockService(
          'aarohi-s2',
          'Custom Saree',
          18000,
          7,
          MockMedia.customSaree,
        ),
        MockService(
          'aarohi-s3',
          'Blouse Design',
          4000,
          3,
          MockMedia.blouseDesign,
        ),
      ],
      collections: [_bridal(0, 12), _saree, _festive, _custom],
      reels: [
        const MockReel(
          'aarohi-r1',
          'A bridal look for forever',
          'Bridal',
          12400,
          MockMedia.posterBridalRedLehenga,
          mediaUrl: MockMedia.posterBridalRedLehenga,
          videoUrl: MockMedia.videoBridalRedLehenga,
          caption: 'Timeless bridal elegance ❤️',
          hashtags: ['BridalWear', 'Lehenga', 'IndianWear'],
          likes: 2400,
          daysAgo: 1,
        ),
        const MockReel(
          'aarohi-r2',
          'Crafted with care',
          'Behind the Scenes',
          8700,
          MockMedia.posterBridalBangles,
          mediaUrl: MockMedia.posterBridalBangles,
          videoUrl: MockMedia.videoBridalBangles,
          caption: 'Every stitch, crafted with care ✨',
          hashtags: ['Handcrafted', 'BehindTheScenes'],
          likes: 1300,
          daysAgo: 2,
        ),
        const MockReel(
          'aarohi-r3',
          'Emerald saree',
          'Saree',
          15200,
          MockMedia.posterBridalCloseUp,
          mediaUrl: MockMedia.posterBridalCloseUp,
          videoUrl: MockMedia.videoBridalCloseUp,
          caption: 'Emerald silk for the festive season',
          hashtags: ['Saree', 'Festive'],
          likes: 2800,
          daysAgo: 3,
        ),
        const MockReel(
          'aarohi-r4',
          'Festive edit',
          'Festive',
          9300,
          MockMedia.posterPurpleSaree,
          mediaUrl: MockMedia.posterPurpleSaree,
          videoUrl: MockMedia.videoPurpleSaree,
          caption: 'Our festive edit is live 🪔',
          hashtags: ['FestiveWear', 'Celebration'],
          likes: 1700,
          daysAgo: 4,
        ),
      ],
      posts: _archive('aarohi-couture', 5),
    ),
    MockDesigner(
      id: 'label-nyra',
      name: 'Label Nyra',
      handle: 'labelnyra',
      city: 'Bangalore, India',
      area: 'JP Nagar, Bangalore',
      address: '15th Cross, JP Nagar Phase 6, Bangalore - 560078',
      latitude: 12.9063,
      longitude: 77.5857,
      rating: 4.6,
      reviewCount: 96,
      distanceKm: 3.1,
      driveMinutes: 14,
      tags: const ['Sarees', 'Indo-Western', 'Festive Wear'],
      categories: const ['Custom Design', 'Festive Wear'],
      bio: 'Bespoke sarees, fusion silhouettes and festive collections.',
      avatarUrl: MockMedia.featured2,
      coverUrl: MockMedia.storefront,
      bannerUrl: MockMedia.storeBanner,
      promoUrl: MockMedia.collectionSaree,
      opensHour: 10,
      closesHour: 20,
      followerCount: 9800,
      isVerified: true,
      services: [
        MockService(
          'nyra-s1',
          'Designer Saree',
          16000,
          7,
          MockMedia.serviceSaree,
        ),
        MockService(
          'nyra-s2',
          'Indo-Western Co-ord',
          12000,
          5,
          MockMedia.serviceCustomSaree,
        ),
      ],
      collections: [_saree, _custom],
      reels: _reels('label-nyra', 4, 3),
      posts: _archive('label-nyra', 4),
    ),
    MockDesigner(
      id: 'riwaaz-studio',
      name: 'Riwaaz Studio',
      handle: 'riwaaz.studio',
      city: 'Bangalore, India',
      area: 'Koramangala, Bangalore',
      address: '80 Feet Road, Koramangala, Bangalore - 560034',
      latitude: 12.9352,
      longitude: 77.6245,
      rating: 4.7,
      reviewCount: 228,
      distanceKm: 4.8,
      driveMinutes: 19,
      tags: const ['Bridal', 'Lehengas', 'Couture'],
      categories: const ['Festive Wear', 'Bridal Wear'],
      bio: 'Heritage craft and festive wear with a contemporary flair.',
      avatarUrl: MockMedia.aayraAvatar,
      coverUrl: MockMedia.aarnaStorefront,
      bannerUrl: MockMedia.aarnaStorefront,
      promoUrl: MockMedia.collectionFestive,
      opensHour: 10,
      closesHour: 20,
      followerCount: 8100,
      isVerified: true,
      services: [
        MockService(
          'riwaaz-s1',
          'Festive Anarkali',
          14000,
          8,
          MockMedia.serviceCustomSaree,
        ),
      ],
      collections: [_festive, _custom],
      reels: _reels('riwaaz-studio', 2, 3),
      posts: _archive('riwaaz-studio', 3),
    ),
    MockDesigner(
      id: 'meher-designs',
      name: 'Meher Designs',
      handle: 'meher.designs',
      city: 'Bangalore, India',
      area: 'Jayanagar, Bangalore',
      address: '9th Block, Jayanagar, Bangalore - 560069',
      latitude: 12.9250,
      longitude: 77.5938,
      rating: 4.5,
      reviewCount: 75,
      distanceKm: 4.0,
      driveMinutes: 18,
      tags: const ['Indo-Western', 'Casual', 'Gowns'],
      categories: const ['Custom Design'],
      bio: 'Breezy silhouettes and modern Indo-Western pieces.',
      avatarUrl: MockMedia.meherAvatar,
      coverUrl: MockMedia.designerCard2,
      bannerUrl: MockMedia.storeBanner,
      promoUrl: MockMedia.collectionCustom,
      opensHour: 11,
      closesHour: 20,
      followerCount: 6400,
      isVerified: true,
      services: [
        MockService(
          'meher-s1',
          'Indo-Western Gown',
          15000,
          9,
          MockMedia.serviceOccasionWear,
        ),
      ],
      collections: [_custom],
      reels: _reels('meher-designs', 4, 3),
      posts: _archive('meher-designs', 3),
    ),
    MockDesigner(
      id: 'kavya-designs',
      name: 'Kavya Designs',
      handle: 'kavya.designs',
      city: 'Bangalore, India',
      area: 'Whitefield, Bangalore',
      address: 'Whitefield Main Road, Bangalore - 560066',
      latitude: 12.9698,
      longitude: 77.7500,
      rating: 4.6,
      reviewCount: 82,
      distanceKm: 4.5,
      driveMinutes: 20,
      tags: const ['Pret Wear', 'Saree', 'Custom'],
      categories: const ['Festive Wear', 'Bridal Wear'],
      bio: 'Handcrafted sarees and custom festive wear with artisanal grace.',
      avatarUrl: MockMedia.sanaAvatar,
      coverUrl: MockMedia.designerCard3,
      bannerUrl: MockMedia.profileBanner,
      promoUrl: MockMedia.collectionSaree,
      opensHour: 10,
      closesHour: 19,
      followerCount: 5900,
      isVerified: true,
      services: [
        MockService(
          'kavya-s1',
          'Handcrafted Saree',
          13500,
          7,
          MockMedia.serviceSaree,
        ),
      ],
      collections: [_saree, _festive],
      reels: _reels('kavya-designs', 6, 3),
      posts: _archive('kavya-designs', 3),
    ),
  ];

  static final Map<String, MockDesigner> _byId = {
    for (final d in _designers) d.id: d,
  };

  /// `null` when no designer has this id (always, without [sampleData]).
  static MockDesigner? designer(String id) => sampleData ? _byId[id] : null;

  // ---- Location (what the server works out from the customer's position) --

  /// Centres of the cities the app serves, used when the phone's position is
  /// not known (location off) but the customer's city is.
  static const cityCentres = <String, (double, double)>{
    'Bangalore': (12.9716, 77.5946),
    'Mumbai': (19.0760, 72.8777),
    'Delhi': (28.6139, 77.2090),
    'Hyderabad': (17.3850, 78.4867),
    'Chennai': (13.0827, 80.2707),
    'Pune': (18.5204, 73.8567),
    'Kolkata': (22.5726, 88.3639),
    'Jaipur': (26.9124, 75.7873),
  };

  /// Designers within this distance count as "nearby".
  static const nearbyRadiusKm = 50.0;

  /// Where distances are measured from: the phone, else the centre of the
  /// customer's city; `null` when neither is known.
  static (double, double)? get _origin {
    final u = Session.user;
    if (u?.latitude != null && u?.longitude != null) {
      return (u!.latitude!, u.longitude!);
    }
    return cityCentres[Session.city];
  }

  /// Straight-line distance from the customer to the studio. Falls back to
  /// the stored sample value when the customer's place is unknown.
  static double distanceKm(MockDesigner d) {
    final from = _origin;
    if (from == null) return d.distanceKm;
    const earthKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(d.latitude - from.$1);
    final dLng = rad(d.longitude - from.$2);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(from.$1)) *
            math.cos(rad(d.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthKm * 2 * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Rough drive time: city traffic nearby, highway speed further out.
  static int driveMinutes(MockDesigner d) {
    if (_origin == null) return d.driveMinutes;
    final km = distanceKm(d);
    final minutes = km <= 30 ? km * 60 / 20 : 90 + (km - 30) * 60 / 55;
    return math.max(1, minutes.round());
  }

  /// Designers near the customer, closest first. Without a known place it
  /// is the designers whose city matches by name.
  static List<MockDesigner> nearby({int limit = 5}) {
    final city = Session.city.toLowerCase();
    final list = _origin == null
        ? designers.where((d) => d.city.toLowerCase().startsWith(city)).toList()
        : designers.where((d) => distanceKm(d) <= nearbyRadiusKm).toList();
    list.sort((a, b) => distanceKm(a).compareTo(distanceKm(b)));
    return list.take(limit).toList();
  }

  // ---- Availability (designer side edits it, customer booking reads it) ----

  static Map<String, MockSchedule> _newSchedules() => {
    // Mon–Fri two windows, Saturday mornings, Sunday off.
    signedInDesignerId: MockSchedule(
      accepting: true,
      open: {1, 2, 3, 4, 5, 6},
      slots: {
        for (var day = 1; day <= 5; day++)
          day: [
            MockSlot('d$day-am', 9 * 60, 13 * 60, 3),
            MockSlot('d$day-pm', 14 * 60, 18 * 60, 2),
          ],
        6: const [MockSlot('d6-am', 9 * 60, 13 * 60, 4)],
        7: const [],
      },
      advanceNoticeHours: 12,
      urgentBookings: true,
    ),
  };

  /// Working hours by designer id. Designers without an entry are bookable
  /// through their store opening hours only.
  static Map<String, MockSchedule> schedules = _newSchedules();

  /// Service categories designers pick from.
  static const serviceCategories = [
    'Bridal Wear',
    'Custom Design',
    'Festive Wear',
    'Blouse Design',
    'Menswear',
    'Alteration',
    'Fabric & Styling',
  ];

  /// The store of whoever is signed in on the designer side (the server
  /// knows this from the login token). Falls back to the test designer,
  /// also for a real backend designer, whose id is not in the mock data:
  /// screens not connected yet then show the sample store instead of
  /// failing.
  static String get currentDesignerId {
    final id = Session.user?.designerId;
    return id != null && designer(id) != null ? id : signedInDesignerId;
  }

  /// My Profile / Store Location saved new details: the store page, every
  /// card, distances and directions show them too.
  static void updateDesigner(
    String id, {
    String? name,
    String? bio,
    String? city,
    String? area,
    String? address,
    double? latitude,
    double? longitude,
  }) {
    _beforeChange();
    final i = designers.indexWhere((d) => d.id == id);
    if (i < 0) return;
    final updated = designers[i].copyWith(
      name: name,
      bio: bio,
      city: city,
      area: area,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
    designers[i] = updated;
    _byId[id] = updated;
  }

  // ---- Changes made by designers (create / edit / delete / pin) ----
  //
  // Posts and reels lists are edited in place, so every mock repository
  // (feed, store, reels, designer content) sees the change at once, like a
  // shared server database. Tests call [resetContent] to start clean.

  static final Set<String> pinnedPostIds = {};
  static final Set<String> pinnedReelIds = {};
  static int _nextId = 1;

  /// Content as it was before any change (taken before the first change).
  static final Map<String, _Snapshot> _original = {
    for (final d in _designers)
      d.id: (
        designer: d,
        posts: List.of(d.posts),
        reels: List.of(d.reels),
        services: List.of(d.services),
        collections: List.of(d.collections),
      ),
  };

  static void _beforeChange() => _original.length;

  /// A new unique id, e.g. "aarna-couture-post-3".
  static String newId(String designerId, String kind) =>
      '$designerId-$kind-${_nextId++}';

  /// Undo every change (tests).
  static void resetContent() {
    for (var i = 0; i < designers.length; i++) {
      final o = _original[designers[i].id]!;
      final d = o.designer;
      d.posts
        ..clear()
        ..addAll(o.posts);
      d.reels
        ..clear()
        ..addAll(o.reels);
      d.services
        ..clear()
        ..addAll(o.services);
      d.collections
        ..clear()
        ..addAll(o.collections);
      designers[i] = d;
      _byId[d.id] = d;
    }
    pinnedPostIds.clear();
    pinnedReelIds.clear();
    schedules = _newSchedules();
    styleCategories = _defaultStyleCategories();
    resetOwners();
    MockCouponOffers.reset();
  }

  /// Call before editing a designer's lists in place, so [resetContent]
  /// can undo it.
  static void beforeChange() => _beforeChange();

  static (MockDesigner, int)? _findPost(String id) {
    for (final d in designers) {
      final i = d.posts.indexWhere((p) => p.id == id);
      if (i >= 0) return (d, i);
    }
    return null;
  }

  static (MockDesigner, int)? _findReel(String id) {
    for (final d in designers) {
      final i = d.reels.indexWhere((r) => r.id == id);
      if (i >= 0) return (d, i);
    }
    return null;
  }

  static MockPost? post(String id) {
    final at = _findPost(id);
    return at == null ? null : at.$1.posts[at.$2];
  }

  static MockReel? reel(String id) {
    final at = _findReel(id);
    return at == null ? null : at.$1.reels[at.$2];
  }

  /// Owner of a post or reel, or `null`.
  static String? postOwner(String id) => _findPost(id)?.$1.id;
  static String? reelOwner(String id) => _findReel(id)?.$1.id;

  static void addPost(String designerId, MockPost post) {
    _beforeChange();
    designer(designerId)!.posts.insert(0, post);
  }

  static void addReel(String designerId, MockReel reel) {
    _beforeChange();
    designer(designerId)!.reels.insert(0, reel);
  }

  /// Replaces the post with the same id. False when it does not exist.
  static bool replacePost(MockPost post) {
    _beforeChange();
    final at = _findPost(post.id);
    if (at == null) return false;
    at.$1.posts[at.$2] = post;
    return true;
  }

  static bool replaceReel(MockReel reel) {
    _beforeChange();
    final at = _findReel(reel.id);
    if (at == null) return false;
    at.$1.reels[at.$2] = reel;
    return true;
  }

  static bool removePost(String id) {
    _beforeChange();
    final at = _findPost(id);
    if (at == null) return false;
    at.$1.posts.removeAt(at.$2);
    pinnedPostIds.remove(id);
    return true;
  }

  static bool removeReel(String id) {
    _beforeChange();
    final at = _findReel(id);
    if (at == null) return false;
    at.$1.reels.removeAt(at.$2);
    pinnedReelIds.remove(id);
    return true;
  }

  // Ids used by each home / search section, in display order.
  static const topIds = [
    'aarohi-couture',
    'label-nyra',
    'riwaaz-studio',
    'meher-designs',
    'kavya-designs',
  ];

  /// The designer signed in on the designer side (their dashboard shows
  /// this store). Stand-in for the session until login is connected.
  static const signedInDesignerId = 'aarna-couture';

  /// Who the signed-in user follows when the app starts.
  static Set<String> get initialFollowing =>
      sampleData ? _initialFollowing : const {};

  static const _initialFollowing = {
    'style-by-neha',
    'aayra-designs',
    'meher-studio',
    'house-of-sana',
  };

  static List<MockDesigner> byIds(List<String> ids) => [
    for (final id in ids) ?designer(id),
  ];

  // ── Store owner ("About the Designer") and social links ──────────────────
  //
  // The designer edits these on About Me / Edit Profile; customers see them
  // on the store page. Kept here so both sides read the same "row".

  static Map<String, MockStoreOwner> owners = _defaultOwners();
  static Map<String, Map<String, String>> socialLinks = _defaultSocialLinks();

  /// Optional store assistant numbers (Edit Profile → Assistant Number),
  /// shown to customers on the store page and their bookings.
  static Map<String, String> assistantPhones = _defaultAssistantPhones();

  /// [designerId]'s assistant number; `null` = none set.
  static String? assistantPhoneOf(String designerId) {
    final v = assistantPhones[designerId]?.trim() ?? '';
    return v.isEmpty ? null : v;
  }

  /// Empty [phone] removes the number.
  static void updateAssistantPhone(String designerId, String phone) {
    assistantPhones = {...assistantPhones}..remove(designerId);
    if (phone.trim().isNotEmpty) assistantPhones[designerId] = phone.trim();
  }

  static Map<String, String> _defaultAssistantPhones() => {
    signedInDesignerId: '+91 98450 22110',
    'anita-dongre': '+91 98111 40221',
    'style-by-neha': '+91 99000 31245',
  };

  /// The owner of [d]'s store; a store missing from the table shows its
  /// own name and bio.
  static MockStoreOwner ownerOf(MockDesigner d) =>
      owners[d.id] ?? MockStoreOwner(name: d.name);

  /// Links of [designerId]'s store, keyed like the designer's Edit Profile
  /// fields ('youtube', 'facebook', 'pinterest', 'other', 'website').
  static Map<String, String> linksOf(String designerId) =>
      socialLinks[designerId] ?? const {};

  static void updateOwner(String designerId, MockStoreOwner owner) =>
      owners[designerId] = owner;

  static void updateSocialLinks(String designerId, Map<String, String> links) =>
      socialLinks[designerId] = Map.unmodifiable(links);

  static Map<String, MockStoreOwner> _defaultOwners() => {
    signedInDesignerId: const MockStoreOwner(
      name: 'Aarna Singh',
      role: 'Founder & Lead Designer',
      photoUrl: MockMedia.aarnaDesignerPortraitAsset,
      highlights: ['NIFT Alumna', '140+ Brides Styled'],
      about: 'Aarna Couture is led by Aarna, a passionate fashion designer with a vision to create timeless ethnic wear that blends tradition with modern elegance.',
      experienceYears: 8,
      languages: ['English', 'Hindi', 'Kannada'],
      skills: ['Zardozi', 'Hand embroidery', 'Draping'],
    ),
    'style-by-neha': const MockStoreOwner(
      name: 'Neha Sharma',
      experienceYears: 6,
      languages: ['English', 'Hindi'],
    ),
    'aayra-designs': const MockStoreOwner(
      name: 'Aayra Khan',
      experienceYears: 5,
      languages: ['English', 'Hindi', 'Urdu'],
    ),
    'house-of-sana': const MockStoreOwner(
      name: 'Sana Iyer',
      experienceYears: 12,
      languages: ['English', 'Tamil', 'Kannada'],
    ),
    'dhan-mill': const MockStoreOwner(
      name: 'Dhanya Malhotra',
      experienceYears: 15,
      languages: ['English', 'Hindi', 'Punjabi'],
    ),
    'tarun-tahiliani': const MockStoreOwner(
      name: 'Tarun Tahiliani',
      experienceYears: 25,
      languages: ['English', 'Hindi'],
    ),
    'anita-dongre': const MockStoreOwner(
      name: 'Anita Dongre',
      experienceYears: 25,
      languages: ['English', 'Hindi', 'Marathi'],
    ),
    'meera-couture': const MockStoreOwner(
      name: 'Meera Reddy',
      experienceYears: 9,
      languages: ['English', 'Telugu', 'Kannada'],
    ),
    'the-silk-room': const MockStoreOwner(
      name: 'Lakshmi Rao',
      experienceYears: 11,
      languages: ['English', 'Kannada', 'Tamil'],
    ),
    'aarohi-couture': const MockStoreOwner(
      name: 'Aarohi Menon',
      experienceYears: 7,
      languages: ['English', 'Malayalam', 'Hindi'],
    ),
    'label-nyra': const MockStoreOwner(
      name: 'Nyra Kapoor',
      experienceYears: 4,
      languages: ['English', 'Hindi'],
    ),
    'riwaaz-studio': const MockStoreOwner(
      name: 'Ritika Jain',
      experienceYears: 10,
      languages: ['English', 'Hindi', 'Gujarati'],
    ),
    'kavya-designs': const MockStoreOwner(
      name: 'Kavya Nair',
      experienceYears: 6,
      languages: ['English', 'Malayalam', 'Kannada'],
    ),
  };

  /// Every store links YouTube and Pinterest from its handle; a few add
  /// Facebook or a website.
  static Map<String, Map<String, String>> _defaultSocialLinks() => {
    for (final d in designers)
      d.id: () {
        final h = d.handle.replaceAll('.', '');
        if (d.id == signedInDesignerId) {
          return {
            'youtube': 'https://youtube.com/@$h',
            'pinterest': 'https://pinterest.com/$h',
          };
        }
        return {
          'youtube': 'https://youtube.com/@$h',
          'pinterest': 'https://pinterest.com/$h',
          if (d.followerCount > 9000) 'website': 'https://$h.in',
        };
      }(),
  };

  /// Owners and links back to their starting values (tests).
  static void resetOwners() {
    owners = _defaultOwners();
    socialLinks = _defaultSocialLinks();
    assistantPhones = _defaultAssistantPhones();
  }

  // ── Style Categories (Explore by Style, dress photos only, admin editable) ──
  static List<StyleCategory> styleCategories = _defaultStyleCategories();

  static List<StyleCategory> _defaultStyleCategories() => [
    const StyleCategory(
      id: 'bridal',
      name: 'Bridal',
      imageUrl: MockMedia.styleBridal,
      tag: 'Bridal',
    ),
    const StyleCategory(
      id: 'sarees',
      name: 'Sarees',
      imageUrl: MockMedia.styleSarees,
      tag: 'Sarees',
    ),
    const StyleCategory(
      id: 'lehengas',
      name: 'Lehengas',
      imageUrl: MockMedia.styleLehengas,
      tag: 'Lehengas',
    ),
    const StyleCategory(
      id: 'blouses',
      name: 'Blouses',
      imageUrl: MockMedia.styleBlouses,
      tag: 'Blouses',
    ),
    const StyleCategory(
      id: 'indo-western',
      name: 'Indo-Western',
      imageUrl: MockMedia.styleIndoWestern,
      tag: 'Indo-Western',
    ),
    const StyleCategory(
      id: 'gowns',
      name: 'Gowns',
      imageUrl: MockMedia.styleGowns,
      tag: 'Gowns',
    ),
    const StyleCategory(
      id: 'custom-design',
      name: 'Custom Design',
      imageUrl: MockMedia.styleCustomDesign,
      tag: 'Custom Design',
    ),
  ];

  /// Simulates an administrator updating a style category's cover photo or title
  /// from the admin panel / CMS.
  static void updateStyleCategory(String id, {String? name, String? imageUrl}) {
    final index = styleCategories.indexWhere((c) => c.id == id);
    if (index != -1) {
      final current = styleCategories[index];
      styleCategories[index] = StyleCategory(
        id: current.id,
        name: name ?? current.name,
        imageUrl: imageUrl ?? current.imageUrl,
        tag: current.tag,
      );
    }
  }
}
