import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/utils/formatters.dart';
import 'package:design_hub/features/reels/data/mock_reel_repository.dart';
import 'package:design_hub/features/reels/domain/reel.dart';
import 'package:design_hub/features/reels/presentation/widgets/reel_video.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

/// Every reel of [scope], following the cursors to the end.
Future<List<Reel>> _everything(ReelRepository repo, ReelScope scope) async {
  final all = <Reel>[];
  String? cursor;
  do {
    final page = await repo.loadReels(scope, cursor: cursor);
    all.addAll(page.reels);
    cursor = page.nextCursor;
  } while (cursor != null);
  return all;
}

Future<void> _swipeUp(WidgetTester tester) async {
  await tester.fling(find.byType(PageView), const Offset(0, -500), 1500);
  await tester.pumpAndSettle();
}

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

  group('scopes', () {
    test('user sees every designer\'s reels, each exactly once', () async {
      final reels = await _everything(MockReelRepository(), const AllReels());
      final expected = MockBackend.designers.expand((d) => d.reels).length;
      expect(reels.length, expected);
      expect(reels.map((r) => r.id).toSet().length, expected);
      expect(reels.map((r) => r.designerId).toSet().length, greaterThan(5));
    });

    test('a store shows only that designer\'s reels', () async {
      final repo = MockReelRepository();
      for (final d in MockBackend.designers) {
        final reels = await _everything(repo, DesignerReels(d.id));
        expect(
          reels.map((r) => r.id),
          unorderedEquals(d.reels.map((r) => r.id)),
        );
        expect(reels.every((r) => r.designerName == d.name), isTrue);
      }
    });

    test('a designer sees only their own reels', () async {
      final me = MockBackend.designer(MockBackend.signedInDesignerId)!;
      final reels = await _everything(MockReelRepository(), const MyReels());
      expect(reels, isNotEmpty);
      expect(reels.every((r) => r.designerId == me.id), isTrue);
      expect(reels.length, me.reels.length);
    });

    test('player starts at the tapped reel', () async {
      final d = MockBackend.designer('house-of-sana')!;
      final tapped = d.reels[2].id;
      final page = await MockReelRepository().loadReels(
        DesignerReels(d.id),
        startReelId: tapped,
      );
      expect(page.reels.first.id, tapped);
    });

    test('like is remembered; deleting is only for own reels', () async {
      final repo = MockReelRepository();
      final first = (await repo.loadReels(const AllReels())).reels.first;
      await repo.setLiked(first.id, liked: true);
      final again = (await repo.loadReels(const AllReels())).reels.first;
      expect(again.isLiked, isTrue);
      expect(again.likeCount, first.likeCount + 1);

      final other = MockBackend.designer('house-of-sana')!.reels.first.id;
      expect(repo.delete(other), throwsStateError);

      final mine = (await repo.loadReels(const MyReels())).reels.first.id;
      await repo.delete(mine);
      final left = await _everything(repo, const MyReels());
      expect(left.map((r) => r.id), isNot(contains(mine)));
    });
  });

  testWidgets('Reels tab shows reels from different designers', (tester) async {
    await _openRoute(tester, AppRoutes.reels);
    expect(tester.takeException(), isNull);
    expect(find.text('View Store'), findsOneWidget);
    expect(find.text('Original Audio'), findsOneWidget);

    final names = <String>{};
    for (var i = 0; i < 6; i++) {
      names.addAll(
        MockBackend.designers
            .where((d) => find.text(d.name).evaluate().isNotEmpty)
            .map((d) => d.name),
      );
      await _swipeUp(tester);
      await _settle(tester); // next page may load
    }
    expect(names.length, greaterThan(1));
  });

  testWidgets('like on the Reels tab updates the count', (tester) async {
    await _openRoute(tester, AppRoutes.reels);
    final first = (await tester.runAsync(
      () => Services.instance.reels.loadReels(const AllReels()),
    ))!.reels.first;
    await tester.tap(find.bySemanticsLabel(RegExp('likes')));
    await tester.pump(const Duration(milliseconds: 300));
    final liked = await tester.runAsync(
      () => Services.instance.reels.loadReels(const AllReels()),
    );
    expect(liked!.reels.first.isLiked, !first.isLiked);
    // The like also earns a coin (and may show the "+1 Coin Earned!"
    // popup): let its short timers finish before the test ends.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  });

  testWidgets('home reel card opens the Reels tab at that reel', (
    tester,
  ) async {
    final d = MockBackend.designer('meher-studio')!;
    await _openRoute(tester, AppRoutes.reelsAt(d.reels.first.id));
    expect(find.text(d.name), findsOneWidget);
    expect(find.text('@${d.handle}'), findsOneWidget);
  });

  testWidgets('store reel shows only that designer, View Store goes back', (
    tester,
  ) async {
    final d = MockBackend.designer('aayra-designs')!;
    await _openRoute(tester, AppRoutes.designerProfile(d.id, tab: 'reels'));
    final first = d.reels.first;
    await tester.tap(
      find.bySemanticsLabel(
        '${first.title}, ${Formatters.compactCount(first.views)} views',
      ),
    );
    await _settle(tester);

    for (var i = 0; i < d.reels.length; i++) {
      expect(find.text(d.name), findsOneWidget);
      if (i < d.reels.length - 1) await _swipeUp(tester);
    }
    // No other designer slipped in.
    for (final other in MockBackend.designers.where((o) => o.id != d.id)) {
      expect(find.text(other.name), findsNothing);
    }

    await tester.tap(find.text('View Store'));
    await tester.pumpAndSettle();
    expect(find.text('Store Information'), findsNothing); // on Reels tab
    expect(find.text('View Store'), findsNothing);
    expect(find.text(d.name), findsOneWidget);
  });

  testWidgets('designer sees own reels without View Store and can delete', (
    tester,
  ) async {
    final me = MockBackend.designer(MockBackend.signedInDesignerId)!;
    await _openRoute(tester, AppRoutes.myReels());
    expect(tester.takeException(), isNull);
    expect(find.text(me.name), findsOneWidget);
    expect(find.text('View Store'), findsNothing);

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Report reel'), findsNothing);
    await tester.tap(find.text('Delete reel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Reel deleted'), findsOneWidget);
  });

  group('videos', () {
    test('every mock reel has a CDN video and its own poster', () async {
      final reels = await _everything(MockReelRepository(), const AllReels());
      expect(reels, isNotEmpty);
      for (final r in reels) {
        expect(r.videoUrl, startsWith('https://videos.pexels.com/'));
        expect(r.videoUrl, endsWith('.mp4'));
        expect(r.posterUrl, startsWith('https://images.pexels.com/videos/'));
      }
    });

    testWidgets('player shows the poster, a shared mute button, no plugin '
        'in tests', (tester) async {
      expect(ReelVideo.enabled, isFalse);
      ReelVideo.muted.value = false;
      addTearDown(() => ReelVideo.muted.value = false);
      await _openRoute(tester, AppRoutes.reels);
      expect(find.byType(ReelVideo), findsWidgets);
      expect(find.bySemanticsLabel('Mute'), findsWidgets);
      await tester.tap(find.bySemanticsLabel('Mute').first);
      await tester.pump();
      expect(ReelVideo.muted.value, isTrue);
      expect(find.bySemanticsLabel('Turn sound on'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
