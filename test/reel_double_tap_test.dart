import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/widgets/like_burst.dart';
import 'package:design_hub/features/reels/domain/reel.dart';
import 'package:design_hub/features/reels/presentation/widgets/reel_video.dart';
import 'package:design_hub/features/reels/presentation/widgets/reel_view.dart';
import 'package:design_hub/features/user/rewards/presentation/like_rewards.dart';

import 'support/test_session.dart';

Reel _reel({bool liked = false}) => Reel(
  id: '7',
  designerId: '19',
  designerName: 'Rohan',
  designerHandle: 'rkcollection',
  designerAvatarUrl: null,
  isVerified: false,
  posterUrl: null,
  caption: 'Trending',
  hashtags: const [],
  likeCount: liked ? 1 : 0,
  isLiked: liked,
  views: 0,
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Reel reel,
    VoidCallback? onLike,
  }) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ReelView(reel: reel, bottomInset: 0, onLike: onLike),
        ),
      ),
    );
  }

  Future<void> doubleTap(WidgetTester tester) async {
    final centre = tester.getCenter(find.byType(ReelView));
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// The big heart is on screen while its animation runs.
  bool heartShowing(WidgetTester tester) =>
      tester.state<State<LikeBurst>>(find.byType(LikeBurst)).mounted &&
      find
          .descendant(of: find.byType(LikeBurst), matching: find.byType(Center))
          .evaluate()
          .isNotEmpty;

  testWidgets('double tap on a new reel: one like (the screen decides '
      'heart or coin popup)', (tester) async {
    var likes = 0;
    await pump(tester, reel: _reel(), onLike: () => likes++);
    await doubleTap(tester);
    expect(likes, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('heartTrigger from the screen plays the big heart', (
    tester,
  ) async {
    Widget view(int trigger) => MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: ReelView(
          reel: _reel(liked: true),
          bottomInset: 0,
          onLike: () {},
          heartTrigger: trigger,
        ),
      ),
    );
    await tester.pumpWidget(view(0));
    expect(heartShowing(tester), isFalse);
    await tester.pumpWidget(view(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(heartShowing(tester), isTrue);
    await tester.pumpAndSettle();
    expect(heartShowing(tester), isFalse); // fades away
  });

  testWidgets('already liked: heart again, never unliked', (tester) async {
    var likes = 0;
    await pump(tester, reel: _reel(liked: true), onLike: () => likes++);
    await doubleTap(tester);
    expect(likes, 0);
    expect(heartShowing(tester), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('own reel (no likes): nothing happens', (tester) async {
    await pump(tester, reel: _reel());
    await doubleTap(tester);
    expect(heartShowing(tester), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('sound button sits under the like button', (tester) async {
    await pump(
      tester,
      reel: Reel(
        id: '8',
        designerId: '19',
        designerName: 'Rohan',
        designerHandle: 'rk',
        designerAvatarUrl: null,
        isVerified: false,
        posterUrl: null,
        videoUrl: '/api/stores/19/posts/8/videos/v.mp4',
        caption: '',
        hashtags: const [],
        likeCount: 0,
        isLiked: false,
        views: 0,
      ),
      onLike: () {},
    );
    final like = tester.getCenter(find.bySemanticsLabel('0 likes'));
    final sound = tester.getCenter(find.byType(ReelMuteButton));
    expect(sound.dy, greaterThan(like.dy));
  });

  group('Reels screen: coin popup first, then the heart', () {
    setUp(() {
      MockBackend.resetContent();
      Services.instance = Services.mock();
      LikeRewards.resetRun();
    });

    Future<void> settle(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
    }

    /// Unlikes the reel on screen if it starts liked.
    Future<void> makeUnliked(WidgetTester tester) async {
      final view = tester.widget<ReelView>(find.byType(ReelView).first);
      if (!view.reel.isLiked) return;
      await tester.tap(find.bySemanticsLabel(RegExp('likes')).first);
      await settle(tester);
    }

    testWidgets('first like: "+1 Coin Earned!" and no heart; next: heart', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      signInFor(AppRoutes.reels);
      appRouter.go(AppRoutes.reels);
      await tester.pumpWidget(
        MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
      );
      await settle(tester);

      await makeUnliked(tester);
      await doubleTap(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('+1 Coin Earned!'), findsOneWidget);
      expect(heartShowing(tester), isFalse);
      await settle(tester);
      await tester.tapAt(const Offset(10, 300)); // close the popup
      await settle(tester);

      // Next reel: the popup was used this run, so the heart plays.
      await tester.fling(find.byType(PageView), const Offset(0, -500), 1500);
      await settle(tester);
      await makeUnliked(tester);
      await doubleTap(tester);
      expect(heartShowing(tester), isTrue);
      expect(find.text('+1 Coin Earned!'), findsNothing);
      await settle(tester);
    });
  });
}
