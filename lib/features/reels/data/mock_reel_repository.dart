import '../../../core/mock/fake_delay.dart';
import '../../../core/mock/mock_backend.dart';
import '../domain/reel.dart';

/// Reels built from [MockBackend], so a reel's designer is the same designer
/// the store, feed and home cards show. Likes, reports and deletes are kept
/// in memory for the app session, like a server would keep them.
class MockReelRepository implements ReelRepository {
  MockReelRepository({
    this.pageSize = 5,
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final int pageSize;
  final bool simulateError;
  final bool simulateEmpty;

  final Map<String, bool> _liked = {};

  /// Reels reported in this session (read by tests / a future admin mock).
  final Set<String> reported = {};

  List<Reel> _all(ReelScope scope) {
    final designers = switch (scope) {
      AllReels() => MockBackend.designers,
      DesignerReels(:final designerId) => [?MockBackend.designer(designerId)],
      MyReels() => [?MockBackend.designer(MockBackend.currentDesignerId)],
    };
    final rows = [
      for (final d in designers)
        for (final r in d.reels) (d, r),
    ];
    // Newest first; equal ages keep designer order (sort is not stable).
    final order = {for (var i = 0; i < rows.length; i++) rows[i].$2.id: i};
    rows.sort((a, b) {
      final byAge = a.$2.daysAgo.compareTo(b.$2.daysAgo);
      return byAge != 0 ? byAge : order[a.$2.id]!.compareTo(order[b.$2.id]!);
    });
    return [for (final (d, r) in rows) _toReel(d, r)];
  }

  Reel _toReel(MockDesigner d, MockReel r) {
    final liked = _liked[r.id] ?? false;
    return Reel(
      id: r.id,
      designerId: d.id,
      designerName: d.name,
      designerHandle: d.handle,
      designerAvatarUrl: d.avatarUrl,
      isVerified: d.isVerified,
      posterUrl: r.mediaUrl.isEmpty ? r.thumbnailUrl : r.mediaUrl,
      videoUrl: r.videoUrl,
      caption: r.caption.isEmpty ? r.title : r.caption,
      // Brand hashtag first, like designers usually post.
      hashtags: [d.name.replaceAll(RegExp(r'[^A-Za-z0-9]'), ''), ...r.hashtags],
      likeCount: r.likes + (liked ? 1 : 0),
      isLiked: liked,
      views: r.views,
    );
  }

  @override
  Future<ReelPage> loadReels(
    ReelScope scope, {
    String? startReelId,
    String? cursor,
  }) async {
    await fakeDelay(400);
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const ReelPage(reels: []);
    var all = _all(scope);
    if (startReelId != null) {
      final i = all.indexWhere((r) => r.id == startReelId);
      if (i > 0) all = all.sublist(i);
    }
    final from = int.tryParse(cursor ?? '') ?? 0;
    final to = (from + pageSize).clamp(0, all.length);
    return ReelPage(
      reels: from >= all.length ? const [] : all.sublist(from, to),
      nextCursor: to < all.length ? '$to' : null,
    );
  }

  @override
  Future<void> setLiked(String reelId, {required bool liked}) async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    _liked[reelId] = liked;
  }

  @override
  Future<void> report(String reelId) async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    reported.add(reelId);
  }

  @override
  Future<void> delete(String reelId) async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    // The server only lets designers delete their own reels.
    if (MockBackend.reelOwner(reelId) != MockBackend.currentDesignerId) {
      throw StateError('Not your reel');
    }
    MockBackend.removeReel(reelId);
  }
}
