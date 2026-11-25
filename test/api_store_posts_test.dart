import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/session_store.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/content/data/api_store_posts.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/reels/data/api_reel_repository.dart';
import 'package:design_hub/features/reels/domain/reel.dart';
import 'package:design_hub/features/user/feed/data/api_feed_repository.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';

/// The real answer of `GET /api/designer/store/posts` (2026-11-13): a reel
/// (video post) and two picture posts.
Map<String, dynamic> _posts(String base) => {
  'posts': [
    {
      'id': 3,
      'designerId': 7,
      'caption': 'Test',
      'hashtags': [],
      'createdAt': '2026-11-12T20:42:04.568Z',
      'videos': [
        {'videoId': 'v.mp4', 'url': '$base/videos/v.mp4'},
      ],
      'images': [],
    },
    {
      'id': 2,
      'designerId': 7,
      'caption': 'Tedt',
      'hashtags': ['bridal'],
      'createdAt': '2026-11-12T19:00:00.000Z',
      'videos': [],
      'images': [
        {'imageId': 'a.webp', 'url': '$base/images/a.webp'},
        {'imageId': 'b.webp'},
      ],
    },
    {
      'id': 1,
      'designerId': 7,
      'caption': 'Grhr',
      'hashtags': [],
      'createdAt': '2026-11-12T18:00:00.000Z',
      'videos': [],
      'images': [
        {'imageId': 'c.webp', 'url': '$base/images/c.webp'},
      ],
      'likeCount': 4,
      'likedByMe': true,
    },
  ],
  'nextBefore': null,
};

void main() {
  final calls = <String>[];
  late ApiStorePosts posts;

  setUp(() {
    calls.clear();
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        calls.add('${r.method} ${r.url.path}');
        final body = switch (r.url.path) {
          '/api/designer/store/posts' => _posts('/api/designer/store/posts'),
          '/api/stores/9/posts' => _posts('/api/stores/9/posts/x'),
          '/api/designer/store' => {
            'store': {
              'basicInfo': {'businessName': 'Rohan Couture'},
            },
          },
          _ => {'ok': true},
        };
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    posts = ApiStorePosts(ApiDesignerStore(api));
    Session.signIn(
      const SignedInUser(
        id: '7',
        role: UserRole.designer,
        fullName: 'Rohan',
        email: 'designer@test',
        city: '',
      ),
      tokens: const AuthTokens(accessToken: 't', refreshToken: 'r'),
    );
  });
  tearDown(Session.signOut);

  test('own store Post tab: the picture posts from the server', () async {
    final feed = ApiFeedRepository(posts, follows: MockFollowRepository());
    final list = await feed.loadDesignerPosts('7');
    expect(calls, contains('GET /api/designer/store/posts'));
    // The reel is not a post on the Post tab; newest first.
    expect(list.map((p) => p.caption), ['Tedt', 'Grhr']);
    expect(list.first.mediaUrls, [
      '/api/designer/store/posts/images/a.webp',
      // No url: the server's file path for the id.
      '/api/designer/store/posts/images/b.webp',
    ]);
    expect(list.first.tags, ['bridal']);
    expect(list.first.handle, 'rohancouture');
    expect(list.last.likeCount, 4);
    expect(list.last.liked, isTrue);
  });

  test("another store's Post tab uses the public route", () async {
    final feed = ApiFeedRepository(posts, follows: MockFollowRepository());
    final list = await feed.loadDesignerPosts('9');
    expect(calls, contains('GET /api/stores/9/posts'));
    expect(list, hasLength(2));
  });

  test('store reels are the video posts, and play from the server', () async {
    final reels = ApiReelRepository(posts);
    final mine = await reels.loadReels(const MyReels());
    expect(mine.reels.single.caption, 'Test');
    expect(
      mine.reels.single.videoUrl,
      '/api/designer/store/posts/videos/v.mp4',
    );
    expect(mine.reels.single.designerName, 'Rohan Couture');

    final theirs = await reels.loadReels(const DesignerReels('9'));
    expect(theirs.reels.single.id, '3');

    await reels.setLiked('3', liked: true);
    expect(calls, contains('PUT /api/stores/9/posts/3/like'));
    await reels.delete('3');
    expect(calls, contains('DELETE /api/designer/store/posts/3'));
  });
}
