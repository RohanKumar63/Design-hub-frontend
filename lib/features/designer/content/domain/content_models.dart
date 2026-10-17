import '../../../../core/media/media_picker.dart';

/// A picture in a post/reel draft: already on the server, or just picked
/// from the gallery (uploaded when the draft is saved).
sealed class DraftMedia {
  const DraftMedia();
}

final class RemoteMedia extends DraftMedia {
  const RemoteMedia(this.url);

  /// Backend URL (mock: bundled asset path).
  final String url;
}

final class LocalMedia extends DraftMedia {
  const LocalMedia(this.image);

  final PickedImage image;
}

/// Who can see a post or reel.
enum Audience {
  public('Public'),
  followers('Followers only');

  const Audience(this.label);

  final String label;
}

/// Everything the Create / Edit Post form edits (Figma 494:101, 494:211).
class PostDraft {
  const PostDraft({
    required this.media,
    this.coverIndex = 0,
    this.caption = '',
    this.hashtags = const [],
    this.location,
    this.audience = Audience.public,
    this.productIds = const [],
  });

  /// Photos in display order; at least one to publish.
  final List<DraftMedia> media;

  /// Which photo is the cover (grid tile, feed first slide).
  final int coverIndex;
  final String caption;

  /// Without "#", lower case.
  final List<String> hashtags;
  final String? location;
  final Audience audience;

  /// Services tagged on the post ("Tag Products").
  final List<String> productIds;
}

/// Everything the Create / Edit Reel form edits (Figma 503:785).
class ReelDraft {
  const ReelDraft({
    this.video,
    this.videoUrl,
    this.cover,
    this.duration,
    this.caption = '',
    this.hashtags = const [],
    this.location,
    this.audience = Audience.public,
  });

  /// Newly picked video (create, or a replacement).
  final PickedVideo? video;

  /// The video already on the server (edit).
  final String? videoUrl;

  /// Cover picture shown on grids and before the video plays.
  final DraftMedia? cover;
  final Duration? duration;
  final String caption;
  final List<String> hashtags;
  final String? location;
  final Audience audience;

  bool get hasVideo => video != null || videoUrl != null;
}

/// One post or reel in the designer's own lists and action sheets.
class ContentSummary {
  const ContentSummary({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.createdAt,
    this.duration,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String? coverUrl;
  final DateTime createdAt;

  /// Reels only.
  final Duration? duration;
  final bool isPinned;
}

/// A service the designer can tag on a post.
class TaggableProduct {
  const TaggableProduct({required this.id, required this.title});

  final String id;
  final String title;
}

/// Choices the editors offer: the store's own location(s) and services.
class EditorOptions {
  const EditorOptions({required this.locations, required this.products});

  final List<String> locations;
  final List<TaggableProduct> products;
}

/// The post or reel no longer exists (deleted elsewhere).
class ContentNotFoundException implements Exception {
  const ContentNotFoundException(this.id);

  final String id;

  @override
  String toString() => 'ContentNotFoundException($id)';
}

/// The signed-in designer's own posts and reels. The server knows who is
/// signed in, so no designer id is passed. Mock now, backend later.
abstract interface class ContentRepository {
  Future<EditorOptions> loadEditorOptions();

  /// Own reels, newest first (pinned first), for the Reels manage grid.
  Future<List<ContentSummary>> loadMyReels();

  Future<PostDraft> loadPost(String postId);
  Future<String> createPost(PostDraft draft);
  Future<void> updatePost(String postId, PostDraft draft);
  Future<void> deletePost(String postId);
  Future<void> setPostPinned(String postId, {required bool pinned});

  Future<ReelDraft> loadReel(String reelId);
  Future<String> createReel(ReelDraft draft);
  Future<void> updateReel(String reelId, ReelDraft draft);
  Future<void> deleteReel(String reelId);
  Future<void> setReelPinned(String reelId, {required bool pinned});
}
