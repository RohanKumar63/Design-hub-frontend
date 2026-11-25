import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/content/data/api_store_posts.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/user/feed/data/api_feed_repository.dart';
import 'package:design_hub/features/user/feed/domain/feed_models.dart';
import 'package:design_hub/features/user/following/data/api_follow_repository.dart';

Map<String, Object?> _post(
  int id,
  int designer, {
  int likes = 0,
  List<String> tags = const [],
  String category = 'Bridal Wear',
  String distance = '2.6 km away',
}) => {
  'id': id,
  'postId': id,
  'caption': 'Post $id',
  'hashtags': tags,
  'createdAt': '2026-11-15T11:30:00.000Z',
  'imageCount': 2,
  'primaryImage': {'url': '/api/stores/$designer/posts/$id/images/a.webp'},
  'images': [
    {'url': '/api/stores/$designer/posts/$id/images/a.webp'},
    {'url': '/api/stores/$designer/posts/$id/images/b.webp'},
  ],
  'designer': {
    'designerId': designer,
    'businessName': 'Store $designer',
    'displayName': 'Rk collection',
    'category': category,
    'profilePhotoUrl': '/api/stores/$designer/photo',
    'distanceText': distance,
  },
  'distanceText': distance,
  'likesCount': likes,
  'likedByMe': false,
};

/// Like the live answer (2026-11-15): nearest first; `feed` repeats `posts`.
final _answer = {
  'success': true,
  'pagination': {'totalPosts': 3, 'page': 1, 'hasMore': false},
  'posts': [
    _post(6, 19, likes: 1, tags: ['#festive']),
    _post(8, 7, likes: 9, category: 'Casual Wear', distance: '12 km away'),
    {
      'id': 9,
      'caption': 'no pictures',
      'designer': {'designerId': 7},
    },
  ],
};

void main() {
  final calls = <Uri>[];
  var routeMissing = false;

  ApiFeedRepository repo() {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        calls.add(r.url);
        http.Response json(Object b, [int s = 200]) => http.Response(
          jsonEncode(b),
          s,
          headers: {'content-type': 'application/json'},
        );
        if (r.url.path.endsWith('/like')) return json({'success': true});
        if (r.url.path == '/api/stores/feed' && !routeMissing) {
          return json({..._answer, 'feed': _answer['posts']});
        }
        if (r.url.path == '/api/stores/7/social') {
          return json({'followedByMe': true});
        }
        if (r.url.path == '/api/stores/7') {
          return json({
            'store': {'designerId': 7, 'businessName': 'Store 7'},
          });
        }
        return json({'message': 'Route not found'}, 404);
      }),
    );
    return ApiFeedRepository(
      ApiStorePosts(ApiDesignerStore(api)),
      follows: ApiFollowRepository(api),
    );
  }

  setUp(() {
    calls.clear();
    routeMissing = false;
    Session.signIn(
      const SignedInUser(
        id: 'u1',
        role: UserRole.user,
        fullName: 'Gautam',
        email: 'gautam@gmail.com',
        city: 'Gorakhpur',
        latitude: 26.76,
        longitude: 83.37,
      ),
    );
  });
  tearDown(Session.signOut);

  test('reads a post: pictures, store, distance, likes', () {
    final posts = ApiFeedRepository.feedFromJson(_answer);
    expect(posts, hasLength(2)); // the post without pictures is skipped
    final p = posts.first;
    expect(p.id, '6');
    expect(p.designerId, '19');
    expect(p.handle, 'store19');
    expect(p.avatarUrl, '/api/stores/19/photo');
    expect(p.mediaUrls, hasLength(2));
    expect(p.caption, 'Post 6');
    expect(p.tags, ['festive']);
    expect(p.distanceText, '2.6 km away');
    expect(p.category, 'Bridal Wear');
    expect(p.likeCount, 1);
  });

  test('For You: nearest first, asked with the customer position', () async {
    final page = await repo().loadFeed(FeedFilter.forYou);
    expect([for (final p in page.posts) p.id], ['6', '8']);
    final feed = calls.firstWhere((u) => u.path == '/api/stores/feed');
    expect(feed.queryParameters['latitude'], '26.760000');
    expect(feed.queryParameters['longitude'], '83.370000');
    expect(feed.queryParameters['limit'], '50');
  });

  test('Trending: most liked first', () async {
    final page = await repo().loadFeed(FeedFilter.trending);
    expect([for (final p in page.posts) p.id], ['8', '6']);
  });

  test('Bridal / Festive / Casual: hashtag or store category', () async {
    final r = repo();
    expect(
      [for (final p in (await r.loadFeed(FeedFilter.bridal)).posts) p.id],
      ['6'],
    );
    expect(
      [for (final p in (await r.loadFeed(FeedFilter.festive)).posts) p.id],
      ['6'],
    );
    expect(
      [for (final p in (await r.loadFeed(FeedFilter.casual)).posts) p.id],
      ['8'],
    );
  });

  test('Following: only followed stores, and the followed row', () async {
    FollowedIdsStore.memory = {
      'following.u1': ['7'],
    };
    final page = await repo().loadFeed(FeedFilter.following);
    expect([for (final p in page.posts) p.id], ['8']);
    expect(page.followed.single.id, '7');
  });

  test('liking a feed post uses its store', () async {
    final r = repo();
    await r.loadFeed(FeedFilter.forYou);
    await r.setLiked('8', liked: true);
    expect(calls.last.path, '/api/stores/7/posts/8/like');
  });

  test('a server without the feed: no posts, not an error', () async {
    routeMissing = true;
    expect((await repo().loadFeed(FeedFilter.forYou)).posts, isEmpty);
  });
}
