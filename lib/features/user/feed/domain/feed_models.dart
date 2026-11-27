/// Filter chips above the feed. Order = display order.
enum FeedFilter {
  forYou('For You'),
  following('Following'),
  trending('Trending'),
  bridal('Bridal'),
  festive('Festive'),
  casual('Casual');

  const FeedFilter(this.label);

  final String label;
}

/// A designer in the "Designers You Follow" row.
class FollowedDesigner {
  const FollowedDesigner({
    required this.id,
    required this.handle,
    required this.avatarUrl,
    this.name = '',
    this.category = '',
  });

  final String id;
  final String handle;
  final String? avatarUrl;

  /// Store name ("Aarna Couture"); `''` = show the handle.
  final String name;

  /// What the store makes ("Bridal Wear"); `''` = unknown.
  final String category;
}

/// One designer post (photo carousel + caption).
class FeedPost {
  const FeedPost({
    required this.id,
    required this.designerId,
    required this.handle,
    required this.avatarUrl,
    required this.createdAt,
    required this.mediaUrls,
    required this.mediaAspectRatio,
    required this.likeCount,
    required this.title,
    required this.caption,
    required this.tags,
    this.liked = false,
    this.saved = false,
    this.isPinned = false,
    this.distanceText = '',
    this.category = '',
  });

  /// How far the store is, in the server's words ("2.6 km away"); `''` =
  /// unknown (not shown).
  final String distanceText;

  /// What the store makes ("Bridal Wear"), for the Bridal / Festive /
  /// Casual chips; `''` = unknown.
  final String category;

  final String id;
  final String designerId;

  /// Pinned by the designer: shown first on their store's Post tab.
  final bool isPinned;

  /// Designer's display handle, e.g. "stylebyneha".
  final String handle;
  final String? avatarUrl;
  final DateTime createdAt;

  /// Pictures from the backend (mock data may use bundled asset paths).
  final List<String> mediaUrls;

  /// Width / height of the picture area, from the uploaded image.
  final double mediaAspectRatio;
  final int likeCount;
  final String title;
  final String caption;

  /// Hashtags without the "#", e.g. "Bridal".
  final List<String> tags;
  final bool liked;
  final bool saved;

  FeedPost copyWith({bool? saved}) => FeedPost(
    id: id,
    designerId: designerId,
    handle: handle,
    avatarUrl: avatarUrl,
    createdAt: createdAt,
    mediaUrls: mediaUrls,
    mediaAspectRatio: mediaAspectRatio,
    likeCount: likeCount,
    title: title,
    caption: caption,
    tags: tags,
    liked: liked,
    saved: saved ?? this.saved,
    isPinned: isPinned,
    distanceText: distanceText,
    category: category,
  );
}

/// Everything the Feed page shows for one filter.
class FeedPage {
  const FeedPage({required this.followed, required this.posts});

  final List<FollowedDesigner> followed;
  final List<FeedPost> posts;

  bool get isEmpty => posts.isEmpty;
}
