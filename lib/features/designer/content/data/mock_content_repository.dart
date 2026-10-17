import '../../../../core/media/memory_images.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/content_models.dart';

/// The signed-in designer's posts and reels, edited straight in
/// [MockBackend], so the store page, feed and reel player show every change
/// at once. Picked photos are "uploaded" to [MemoryImages].
class MockContentRepository implements ContentRepository {
  const MockContentRepository({this.simulateError = false});

  final bool simulateError;

  String get _me => MockBackend.currentDesignerId;
  MockDesigner get _designer => MockBackend.designer(_me)!;

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<EditorOptions> loadEditorOptions() async {
    await _guard(200);
    final d = _designer;
    return EditorOptions(
      locations: {d.area, d.city}.toList(),
      products: [
        for (final s in d.services) TaggableProduct(id: s.id, title: s.title),
      ],
    );
  }

  @override
  Future<List<ContentSummary>> loadMyReels() async {
    await _guard();
    final now = DateTime.now();
    final reels = [
      for (final r in _designer.reels)
        ContentSummary(
          id: r.id,
          title: r.title,
          coverUrl: r.mediaUrl.isEmpty ? r.thumbnailUrl : r.mediaUrl,
          createdAt: now.subtract(Duration(days: r.daysAgo)),
          duration: Duration(seconds: r.seconds),
          isPinned: MockBackend.pinnedReelIds.contains(r.id),
        ),
    ];
    return [
      ...reels.where((r) => r.isPinned),
      ...reels.where((r) => !r.isPinned),
    ];
  }

  // ---- Posts ----

  MockPost _ownPost(String id) {
    final post = MockBackend.post(id);
    if (post == null || MockBackend.postOwner(id) != _me) {
      throw ContentNotFoundException(id);
    }
    return post;
  }

  @override
  Future<PostDraft> loadPost(String postId) async {
    await _guard(300);
    final p = _ownPost(postId);
    return PostDraft(
      media: [for (final url in p.mediaUrls) RemoteMedia(url)],
      caption: p.caption,
      hashtags: [for (final t in p.tags) _tag(t)],
      location: p.location,
      audience: _audience(p.audience),
      productIds: p.productIds,
    );
  }

  @override
  Future<String> createPost(PostDraft draft) async {
    await _guard();
    _checkPost(draft);
    final id = MockBackend.newId(_me, 'post');
    MockBackend.addPost(
      _me,
      MockPost(
        id: id,
        hoursAgo: 0,
        mediaUrls: _upload(draft.media, draft.coverIndex),
        aspectRatio: 4 / 5,
        likeCount: 0,
        title: _title(draft.caption),
        caption: draft.caption.trim(),
        tags: draft.hashtags,
        location: draft.location,
        audience: draft.audience.name,
        productIds: draft.productIds,
      ),
    );
    return id;
  }

  @override
  Future<void> updatePost(String postId, PostDraft draft) async {
    await _guard();
    _checkPost(draft);
    final old = _ownPost(postId);
    MockBackend.replacePost(
      MockPost(
        id: old.id,
        hoursAgo: old.hoursAgo,
        mediaUrls: _upload(draft.media, draft.coverIndex),
        aspectRatio: old.aspectRatio,
        likeCount: old.likeCount,
        title: _title(draft.caption),
        caption: draft.caption.trim(),
        tags: draft.hashtags,
        location: draft.location,
        audience: draft.audience.name,
        productIds: draft.productIds,
      ),
    );
  }

  @override
  Future<void> deletePost(String postId) async {
    await _guard(300);
    _ownPost(postId);
    MockBackend.removePost(postId);
  }

  @override
  Future<void> setPostPinned(String postId, {required bool pinned}) async {
    await _guard(200);
    _ownPost(postId);
    pinned
        ? MockBackend.pinnedPostIds.add(postId)
        : MockBackend.pinnedPostIds.remove(postId);
  }

  // ---- Reels ----

  MockReel _ownReel(String id) {
    final reel = MockBackend.reel(id);
    if (reel == null || MockBackend.reelOwner(id) != _me) {
      throw ContentNotFoundException(id);
    }
    return reel;
  }

  @override
  Future<ReelDraft> loadReel(String reelId) async {
    await _guard(300);
    final r = _ownReel(reelId);
    final cover = r.mediaUrl.isEmpty ? r.thumbnailUrl : r.mediaUrl;
    return ReelDraft(
      videoUrl: r.videoUrl ?? 'mock-video://${r.id}',
      cover: cover.isEmpty ? null : RemoteMedia(cover),
      duration: Duration(seconds: r.seconds),
      caption: r.caption,
      hashtags: [for (final t in r.hashtags) _tag(t)],
      location: r.location,
      audience: _audience(r.audience),
    );
  }

  @override
  Future<String> createReel(ReelDraft draft) async {
    await _guard();
    _checkReel(draft);
    final id = MockBackend.newId(_me, 'reel');
    MockBackend.addReel(_me, _reelFrom(id, draft, views: 0, likes: 0));
    return id;
  }

  @override
  Future<void> updateReel(String reelId, ReelDraft draft) async {
    await _guard();
    _checkReel(draft);
    final old = _ownReel(reelId);
    MockBackend.replaceReel(
      _reelFrom(
        old.id,
        draft,
        views: old.views,
        likes: old.likes,
        daysAgo: old.daysAgo,
        tag: old.tag,
      ),
    );
  }

  @override
  Future<void> deleteReel(String reelId) async {
    await _guard(300);
    _ownReel(reelId);
    MockBackend.removeReel(reelId);
  }

  @override
  Future<void> setReelPinned(String reelId, {required bool pinned}) async {
    await _guard(200);
    _ownReel(reelId);
    pinned
        ? MockBackend.pinnedReelIds.add(reelId)
        : MockBackend.pinnedReelIds.remove(reelId);
  }

  MockReel _reelFrom(
    String id,
    ReelDraft draft, {
    required int views,
    required int likes,
    int daysAgo = 0,
    String? tag,
  }) {
    final cover = switch (draft.cover) {
      null => '',
      final media => _upload([media], 0).first,
    };
    return MockReel(
      id,
      _title(draft.caption),
      tag ?? _tagLabel(draft.hashtags),
      views,
      cover,
      mediaUrl: cover,
      // An edit keeps the reel's video; a newly picked file has no CDN URL
      // in the mock (the real API uploads it and returns one).
      videoUrl:
          draft.video == null && (draft.videoUrl?.startsWith('http') ?? false)
          ? draft.videoUrl
          : null,
      caption: draft.caption.trim(),
      hashtags: draft.hashtags,
      likes: likes,
      daysAgo: daysAgo,
      seconds: draft.duration?.inSeconds ?? 30,
      location: draft.location,
      audience: draft.audience.name,
    );
  }

  // ---- Server-side rules and helpers ----

  static void _checkPost(PostDraft d) {
    if (d.media.isEmpty) throw ArgumentError('A post needs a photo');
    if (d.caption.trim().isEmpty) throw ArgumentError('Caption is required');
  }

  static void _checkReel(ReelDraft d) {
    if (!d.hasVideo) throw ArgumentError('A reel needs a video');
    if (d.caption.trim().isEmpty) throw ArgumentError('Caption is required');
  }

  /// Uploads picked photos; the cover goes first.
  static List<String> _upload(List<DraftMedia> media, int coverIndex) {
    final urls = [
      for (final m in media)
        switch (m) {
          RemoteMedia(:final url) => url,
          LocalMedia(:final image) => MemoryImages.put(image.bytes),
        },
    ];
    if (coverIndex > 0 && coverIndex < urls.length) {
      urls.insert(0, urls.removeAt(coverIndex));
    }
    return urls;
  }

  /// First line of the caption, shortened: the post/reel title.
  static String _title(String caption) {
    final line = caption.trim().split('\n').first.trim();
    return line.length <= 40 ? line : '${line.substring(0, 37).trim()}…';
  }

  static String _tag(String t) => t.replaceAll('#', '').toLowerCase();

  /// Reel filter chip from the first hashtag, e.g. "bridal" → "Bridal".
  static String _tagLabel(List<String> hashtags) {
    if (hashtags.isEmpty) return 'New';
    final t = hashtags.first;
    return t[0].toUpperCase() + t.substring(1);
  }

  static Audience _audience(String value) => Audience.values.firstWhere(
    (a) => a.name == value,
    orElse: () => Audience.public,
  );
}
