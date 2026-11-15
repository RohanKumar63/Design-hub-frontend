import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/content/data/api_store_posts.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/reels/data/api_reel_repository.dart';
import 'package:design_hub/features/reels/domain/reel.dart';

/// The real answer of `GET /api/stores/reels` (2026-11-15, near Gorakhpur).
Map<String, Object?> _feed({bool hasMore = false, int page = 1}) => {
  'success': true,
  'userCoordinates': {'latitude': 26.76, 'longitude': 83.37},
  'appliedFilter': {
    'radiusKm': null,
    'category': null,
    'sortedBy': 'distance_ascending',
  },
  'pagination': {
    'totalReels': 1,
    'page': page,
    'limit': 20,
    'totalPages': 1,
    'hasMore': hasMore,
  },
  'reels': [
    {
      'id': 7 + page * 100,
      'postId': 7 + page * 100,
      'caption': 'Trending',
      'hashtags': ['#bridal', 'couture'],
      'location': 'Gorakhpur',
      'createdAt': '2026-11-15T12:00:00.000Z',
      'video': {
        'videoId': 'cf.mp4',
        'mimeType': 'video/mp4',
        'url': '/api/stores/19/posts/7/videos/cf.mp4',
      },
      'designer': {
        'designerId': 19,
        'businessName': 'Rohan',
        'displayName': 'Rk collection',
        'profilePhotoUrl': '/api/stores/19/photo',
        'distanceText': '2.6 km away',
        'followedByMe': false,
      },
      'distanceKm': 2.6,
      'distanceText': '2.6 km away',
      'likesCount': 24,
      'likedByMe': true,
    },
    // No video: not a reel, skipped.
    {
      'id': 8,
      'caption': 'x',
      'designer': {'designerId': 19},
    },
  ],
};

void main() {
  final calls = <Uri>[];
  var routeMissing = false;

  ApiReelRepository repo() => ApiReelRepository(
    ApiStorePosts(
      ApiDesignerStore(
        ApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((r) async {
            calls.add(r.url);
            if (r.url.path.endsWith('/like')) {
              return http.Response('{"success":true}', 200);
            }
            if (routeMissing || r.url.path != '/api/stores/reels') {
              return http.Response('{"message":"Route not found"}', 404);
            }
            final page = int.parse(r.url.queryParameters['page'] ?? '1');
            return http.Response(
              jsonEncode(_feed(page: page, hasMore: page == 1)),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      ),
    ),
  );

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

  test('reads a reel: video, store, distance, likes', () {
    final r = ApiReelRepository.feedFromJson(_feed()).single;
    expect(r.id, '107');
    expect(r.designerId, '19');
    expect(r.designerName, 'Rohan');
    expect(r.designerHandle, 'rkcollection');
    expect(r.designerAvatarUrl, '/api/stores/19/photo');
    expect(r.videoUrl, '/api/stores/19/posts/7/videos/cf.mp4');
    expect(r.caption, 'Trending');
    expect(r.hashtags, ['bridal', 'couture']);
    expect(r.distanceText, '2.6 km away');
    expect(r.likeCount, 24);
    expect(r.isLiked, isTrue);
  });

  test('the Reels tab asks the feed with the customer position', () async {
    final page = await repo().loadReels(const AllReels());
    expect(page.reels.single.caption, 'Trending');
    final q = calls.single.queryParameters;
    expect(calls.single.path, '/api/stores/reels');
    expect(q['latitude'], '26.760000');
    expect(q['longitude'], '83.370000');
    expect(q['page'], '1');
    expect(q['limit'], '20');
  });

  test('pages follow pagination.hasMore', () async {
    final r = repo();
    final first = await r.loadReels(const AllReels());
    expect(first.nextCursor, '2');
    final second = await r.loadReels(const AllReels(), cursor: '2');
    expect(second.reels.single.id, '207');
    expect(second.hasMore, isFalse);
    expect(calls.last.queryParameters['page'], '2');
  });

  test('liking a feed reel uses its store', () async {
    final r = repo();
    await r.loadReels(const AllReels());
    await r.setLiked('107', liked: true);
    expect(calls.last.path, '/api/stores/19/posts/107/like');
  });

  test('a server without the feed: no reels, not an error', () async {
    routeMissing = true;
    expect((await repo().loadReels(const AllReels())).reels, isEmpty);
  });
}
