import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/features/user/feed/data/mock_feed_repository.dart';
import 'package:flaunze/features/user/following/data/mock_follow_repository.dart';
import 'package:flaunze/features/user/feed/presentation/screens/user_feed_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {MockFeedRepository? repo}) async {
  repo ??= MockFeedRepository(follows: MockFollowRepository());
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: UserFeedScreen(repository: repo)),
    ),
  );
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
  await _loadFont('PlayfairDisplay', 'assets/google_fonts/PlayfairDisplay.ttf');
}

void main() {
  setUpAll(_loadFonts);
  testWidgets('shows header, filters, followed designers and posts', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.bySemanticsLabel('Flaunze'), findsOneWidget);
    // The search bar was removed from the feed.
    expect(
      find.text('Search designers, styles, or inspiration...'),
      findsNothing,
    );
    for (final label in ['For You', 'Following', 'Trending', 'Bridal']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Designers You Follow'), findsOneWidget);
    expect(find.text('See All'), findsOneWidget);
    expect(find.text('Pastel Elegance'), findsOneWidget);
    expect(find.text('1/3'), findsWidgets);
    expect(find.text('1.2K'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('liking a post updates the count; filters narrow the list', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.bySemanticsLabel('Like').first);
    await tester.pump();
    expect(find.bySemanticsLabel('Unlike'), findsOneWidget);

    await tester.ensureVisible(find.text('Bridal'));
    await tester.pump();
    await tester.tap(find.text('Bridal'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Pastel Elegance'), findsOneWidget);
    expect(find.text('Atelier Moments'), findsNothing);
  });

  testWidgets('double-tap a photo likes it; a second double tap keeps it', (
    tester,
  ) async {
    await _pump(tester);
    final photo = find.byType(PageView).first;
    await tester.ensureVisible(photo);
    await tester.pumpAndSettle();
    final likesBefore = find.bySemanticsLabel('Unlike').evaluate().length;

    Future<void> doubleTap() async {
      await tester.tap(photo);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(photo);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    await doubleTap();
    expect(find.bySemanticsLabel('Unlike'), findsNWidgets(likesBefore + 1));
    // Never unlikes: still liked after another double tap.
    await doubleTap();
    expect(find.bySemanticsLabel('Unlike'), findsNWidgets(likesBefore + 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state', (tester) async {
    await _pump(
      tester,
      repo: MockFeedRepository(
        follows: MockFollowRepository(),
        simulateEmpty: true,
      ),
    );
    expect(find.text('No posts here yet.'), findsOneWidget);
  });

  testWidgets('error state', (tester) async {
    await _pump(
      tester,
      repo: MockFeedRepository(
        follows: MockFollowRepository(),
        simulateError: true,
      ),
    );
    expect(find.text('Something went wrong.'), findsOneWidget);
  });

  testWidgets('header profile avatar shows initials when no photo is set', (
    tester,
  ) async {
    Session.signIn(
      const SignedInUser(
        id: 'u1',
        role: UserRole.user,
        fullName: 'Rohan Kumar',
        email: 'rohan@example.com',
        city: 'Gorakhpur',
      ),
    );
    addTearDown(Session.signOut);

    await _pump(tester);
    expect(find.text('RK'), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
  });
}
