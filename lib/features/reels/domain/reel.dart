/// One short video in the reel player. Raw values only; the screen formats
/// counts with `Formatters` and loads pictures with `AppImage`.
class Reel {
  const Reel({
    required this.id,
    required this.designerId,
    required this.designerName,
    required this.designerHandle,
    required this.designerAvatarUrl,
    required this.isVerified,
    required this.posterUrl,
    required this.caption,
    required this.hashtags,
    required this.likeCount,
    required this.isLiked,
    required this.views,
    this.videoUrl,
    this.audioTitle,
    this.distanceText = '',
  });

  /// How far the store is, in the server's words ("2.6 km away"); `''` =
  /// unknown (not shown).
  final String distanceText;

  final String id;

  /// Owner of the reel; "View Store" opens this designer.
  final String designerId;
  final String designerName;

  /// Without the "@", e.g. "aarnacouture".
  final String designerHandle;
  final String? designerAvatarUrl;
  final bool isVerified;

  /// Full-screen picture shown while the video loads (or instead of it).
  final String? posterUrl;

  /// Playable video from the backend. `null` = show [posterUrl] only.
  final String? videoUrl;
  final String caption;

  /// Without the "#".
  final List<String> hashtags;

  /// `null` means "Original Audio".
  final String? audioTitle;
  final int likeCount;

  /// Whether the signed-in user liked it.
  final bool isLiked;
  final int views;

  Reel copyWith({bool? isLiked, int? likeCount}) => Reel(
    id: id,
    designerId: designerId,
    designerName: designerName,
    designerHandle: designerHandle,
    designerAvatarUrl: designerAvatarUrl,
    isVerified: isVerified,
    posterUrl: posterUrl,
    videoUrl: videoUrl,
    caption: caption,
    hashtags: hashtags,
    audioTitle: audioTitle,
    likeCount: likeCount ?? this.likeCount,
    isLiked: isLiked ?? this.isLiked,
    views: views,
    distanceText: distanceText,
  );
}

/// Which reels the player shows. Each maps to one backend endpoint.
sealed class ReelScope {
  const ReelScope();
}

/// Every designer's reels: the user's Reels tab (`GET /reels`).
final class AllReels extends ReelScope {
  const AllReels();

  @override
  bool operator ==(Object other) => other is AllReels;

  @override
  int get hashCode => 0;
}

/// One designer's reels: the Reels section of their store
/// (`GET /designers/{id}/reels`).
final class DesignerReels extends ReelScope {
  const DesignerReels(this.designerId);

  final String designerId;

  @override
  bool operator ==(Object other) =>
      other is DesignerReels && other.designerId == designerId;

  @override
  int get hashCode => designerId.hashCode;
}

/// The signed-in designer's own reels (`GET /me/reels`). The server decides
/// whose they are from the session, so the app never passes an id.
final class MyReels extends ReelScope {
  const MyReels();

  @override
  bool operator ==(Object other) => other is MyReels;

  @override
  int get hashCode => 1;
}

/// One page of reels. [nextCursor] is `null` on the last page.
class ReelPage {
  const ReelPage({required this.reels, this.nextCursor});

  final List<Reel> reels;
  final String? nextCursor;

  bool get hasMore => nextCursor != null;
}

/// Source of reels. Mock now, backend later (see `Services`).
abstract interface class ReelRepository {
  /// First page when [cursor] is `null`. With [startReelId] the first page
  /// begins at that reel (the one the user tapped).
  Future<ReelPage> loadReels(
    ReelScope scope, {
    String? startReelId,
    String? cursor,
  });

  Future<void> setLiked(String reelId, {required bool liked});

  /// Flags a reel for the admin team (user side).
  Future<void> report(String reelId);

  /// Removes one of the signed-in designer's own reels (designer side).
  Future<void> delete(String reelId);
}
