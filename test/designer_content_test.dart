import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/designer/content/data/mock_content_repository.dart';
import 'package:design_hub/features/designer/content/domain/content_models.dart';
import 'package:design_hub/features/designer/content/presentation/screens/post_editor_screen.dart';
import 'package:design_hub/features/designer/content/presentation/screens/reel_editor_screen.dart';
import 'package:design_hub/features/designer/content/presentation/widgets/editor_widgets.dart';
import 'package:design_hub/features/reels/data/mock_reel_repository.dart';
import 'package:design_hub/features/reels/domain/reel.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';
import 'package:design_hub/features/user/feed/data/mock_feed_repository.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// A real 1×1 PNG, so `Image.memory` can decode it.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _Picker implements MediaPicker {
  _Picker({
    this.video = const PickedVideo(name: 'reel.mp4', path: '/tmp/reel.mp4'),
  });

  final PickedVideo video;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'look.png', bytes: _png),
  ];

  @override
  Future<PickedVideo?> pickVideo() async => video;
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Several short pumps: pages load in steps (account → store → posts).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

/// Pushes [editor] from a tiny router, like the app does, so `context.pop`
/// works. [onResult] receives what the editor popped with.
Future<void> _pumpEditor(
  WidgetTester tester,
  Widget editor, {
  void Function(Object?)? onResult,
}) async {
  _phone(tester);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () async {
              // Push first: a null-aware call would skip its argument.
              final result = await context.push<Object?>('/editor');
              onResult?.call(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(path: '/editor', builder: (_, _) => editor),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
}

Finder get _menus => find.bySemanticsLabel(RegExp('^Options for '));

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockBackend.resetContent();
    Services.instance = Services.mock();
  });

  final me = MockBackend.signedInDesignerId;

  group('one database: designer changes show for customers', () {
    const content = MockContentRepository();
    final feed = MockFeedRepository(follows: MockFollowRepository());

    test('a new post leads the store and the feed', () async {
      final id = await content.createPost(
        const PostDraft(
          media: [RemoteMedia('assets/images/logo_flaunze.png')],
          caption: 'Fresh drop\nMore soon',
          hashtags: ['bridal'],
        ),
      );
      final store = await feed.loadDesignerPosts(me);
      expect(store.first.id, id);
      expect(store.first.title, 'Fresh drop');
      final profile = await const MockDesignerRepository().loadProfile(me);
      expect(profile.postCount, MockBackend.designer(me)!.posts.length);
    });

    test('edit keeps likes; delete removes it everywhere', () async {
      final post = (await feed.loadDesignerPosts(me)).last;
      final draft = await content.loadPost(post.id);
      await content.updatePost(
        post.id,
        PostDraft(
          media: draft.media,
          caption: 'Edited caption',
          hashtags: const ['new'],
        ),
      );
      final edited = (await feed.loadDesignerPosts(me))
          .firstWhere((p) => p.id == post.id);
      expect(edited.caption, 'Edited caption');
      expect(edited.tags, ['new']);
      expect(edited.likeCount, post.likeCount);

      await content.deletePost(post.id);
      expect(
        (await feed.loadDesignerPosts(me)).map((p) => p.id),
        isNot(contains(post.id)),
      );
    });

    test('a pinned post comes first on the store', () async {
      final last = (await feed.loadDesignerPosts(me)).last;
      await content.setPostPinned(last.id, pinned: true);
      final posts = await feed.loadDesignerPosts(me);
      expect(posts.first.id, last.id);
      expect(posts.first.isPinned, isTrue);
    });

    test('a new reel plays for customers on the store', () async {
      final id = await content.createReel(
        const ReelDraft(
          video: PickedVideo(name: 'a.mp4', path: '/a.mp4'),
          cover: RemoteMedia('assets/images/logo_flaunze.png'),
          caption: 'Behind the seams',
        ),
      );
      final page = await MockReelRepository().loadReels(DesignerReels(me));
      expect(page.reels.first.id, id);
      final mine = await content.loadMyReels();
      expect(mine.first.id, id);
    });

    test('rules the server enforces', () async {
      expect(
        content.createPost(const PostDraft(media: [], caption: 'x')),
        throwsArgumentError,
      );
      expect(
        content.createReel(const ReelDraft(caption: 'no video')),
        throwsArgumentError,
      );
      // Another designer's post cannot be edited.
      final other = MockBackend.designer('house-of-sana')!.posts.first.id;
      expect(content.loadPost(other), throwsA(isA<ContentNotFoundException>()));
      expect(
        content.deletePost(other),
        throwsA(isA<ContentNotFoundException>()),
      );
    });
  });

  test('hashtag cleanup', () {
    expect(HashtagField.clean('#Bridal,'), 'bridal');
    expect(HashtagField.clean('  '), isNull);
  });

  group('same store page, role-based tools', () {
    testWidgets('customer: Follow and Book, no edit tools', (tester) async {
      await _openRoute(tester, AppRoutes.designerProfile(me, tab: 'post'));
      expect(find.text('Follow'), findsOneWidget);
      expect(find.text('Edit Profile'), findsNothing);
      expect(_menus, findsNothing);
      expect(find.text('Create Post'), findsNothing);
      expect(find.text('Book Appointment'), findsOneWidget);
    });

    testWidgets('owner: Edit Profile, menus and Create Post', (tester) async {
      await _openRoute(tester, '${AppRoutes.designerStore}?tab=post');
      expect(tester.takeException(), isNull);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Follow'), findsNothing);
      expect(find.text('Book Appointment'), findsNothing);
      expect(find.text('Create Post'), findsOneWidget);
      expect(_menus, findsWidgets);

      await tester.tap(find.text('Reels'));
      await _settle(tester);
      expect(find.text('Create Reel'), findsOneWidget);
      expect(_menus, findsWidgets);
    });

    testWidgets('owner pins a post from its menu', (tester) async {
      await _openRoute(tester, '${AppRoutes.designerStore}?tab=post');
      await tester.tap(_menus.last);
      await tester.pumpAndSettle();
      expect(find.text('View Insights'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await _settle(tester);
      expect(MockBackend.pinnedPostIds, hasLength(1));
      await tester.tap(find.byTooltip('Close'));
      await _settle(tester);
      // Pinned first: its menu is now the first one.
      final pinned = MockBackend.post(MockBackend.pinnedPostIds.first)!;
      expect(
        find.bySemanticsLabel('Options for ${pinned.title}').first,
        findsOneWidget,
      );
    });

    testWidgets('owner deletes a post from its menu', (tester) async {
      final before = MockBackend.designer(me)!.posts.length;
      await _openRoute(tester, '${AppRoutes.designerStore}?tab=post');
      await tester.tap(_menus.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await _settle(tester);
      expect(MockBackend.designer(me)!.posts.length, before - 1);
      expect(find.text('Post deleted'), findsOneWidget);
    });

    testWidgets('dashboard Store Status opens the owner store', (tester) async {
      await _openRoute(tester, AppRoutes.designerHome);
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Store Status')));
      await _settle(tester);
      expect(find.text('Edit Profile'), findsOneWidget);
    });
  });

  group('editors', () {
    testWidgets('Create Post: photo + caption + hashtag publishes', (
      tester,
    ) async {
      Object? result;
      await _pumpEditor(
        tester,
        PostEditorScreen(picker: _Picker()),
        onResult: (r) => result = r,
      );
      expect(find.text('Create Post'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Add photos'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Write a caption...'),
        'Ivory reception gown',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Add hashtags (e.g. #bridal, #lehenga)'),
        '#Reception ',
      );
      await tester.pumpAndSettle();
      expect(find.text('#reception'), findsOneWidget);
      expect(find.text('20/2200'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Post'));
      await _settle(tester);
      expect(result, EditorResult.saved);
      final created = MockBackend.designer(me)!.posts.first;
      expect(created.caption, 'Ivory reception gown');
      expect(created.tags, ['reception']);
      expect(created.mediaUrls.single, startsWith('memory://'));
    });

    testWidgets('Edit Post: loads the post, saves the new caption', (
      tester,
    ) async {
      final post = MockBackend.designer(me)!.posts.first;
      await _pumpEditor(
        tester,
        PostEditorScreen(postId: post.id, picker: _Picker()),
      );
      expect(find.text('Edit Post'), findsOneWidget);
      expect(find.text(post.caption), findsOneWidget);
      expect(find.text('Delete Post'), findsOneWidget);
      await tester.enterText(find.text(post.caption), 'New words');
      await tester.tap(find.bySemanticsLabel('Save'));
      await _settle(tester);
      expect(MockBackend.post(post.id)!.caption, 'New words');
    });

    testWidgets('leaving with changes asks first', (tester) async {
      await _pumpEditor(tester, PostEditorScreen(picker: _Picker()));
      await tester.enterText(
        find.widgetWithText(TextField, 'Write a caption...'),
        'draft',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('Create Reel: only an MP4 / WebM up to 10 MB', (tester) async {
      for (final (video, message) in [
        (
          const PickedVideo(
            name: 'big.mp4',
            path: '/big.mp4',
            bytes: 10 * 1024 * 1024 + 1,
          ),
          'This video is over 10 MB. Choose a shorter one.',
        ),
        (
          const PickedVideo(name: 'clip.mov', path: '/clip.mov', bytes: 100),
          'Choose an MP4 or WebM video.',
        ),
      ]) {
        await _pumpEditor(
          tester,
          ReelEditorScreen(picker: _Picker(video: video)),
        );
        await tester.tap(find.bySemanticsLabel('Select a video'));
        await tester.pump();
        expect(find.text(message), findsOneWidget);
        // Not taken: still asks for a video.
        expect(find.bySemanticsLabel('Select a video'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      }
    });

    testWidgets('Create Reel: needs a video, then posts', (tester) async {
      Object? result;
      await _pumpEditor(
        tester,
        ReelEditorScreen(picker: _Picker()),
        onResult: (r) => result = r,
      );
      expect(find.text('Create Reel'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Select a video'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Cover'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Write a caption...'),
        'Draping 101',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Next').last);
      await _settle(tester);
      expect(result, EditorResult.saved);
      final reel = MockBackend.designer(me)!.reels.first;
      expect(reel.caption, 'Draping 101');
      expect(reel.mediaUrl, startsWith('memory://'));
    });

    testWidgets('My Reels grid: new reel shows first', (tester) async {
      // Real async: the mock waits with a timer the fake clock never runs.
      await tester.runAsync(
        () => const MockContentRepository().createReel(
          const ReelDraft(
            video: PickedVideo(name: 'a.mp4', path: '/a.mp4'),
            caption: 'Brand new reel',
          ),
        ),
      );
      await _openRoute(tester, AppRoutes.designerReelsManage);
      expect(find.text('Brand new reel'), findsOneWidget);
      expect(find.text('Create Reel'), findsOneWidget);
    });
  });
}
