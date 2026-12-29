import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/router/app_routes.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/mock/mock_backend.dart';
import 'package:flaunze/core/mock/mock_scenario.dart';
import 'package:flaunze/core/utils/link_launcher.dart';
import 'package:flaunze/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/domain/designer_profile.dart';

import 'support/test_session.dart';

/// Remembers the links it was asked to open; [works] = false acts like a
/// phone with no app for the link.
class _FakeLinks implements LinkLauncher {
  _FakeLinks({this.works = true});

  final bool works;
  final opened = <String>[];

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return works;
  }
}

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _openStore(WidgetTester tester, String id) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final location = AppRoutes.designerProfile(id);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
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
    MockScenario.current = MockScenario.normal;
    MockBackend.resetContent();
    MockDesignerProfileRepository.reset();
  });

  const storeId = 'aarna-couture';

  testWidgets('About the Designer shows the owner and opens the full profile', (
    tester,
  ) async {
    Services.instance = Services.mock();
    final owner = MockBackend.ownerOf(MockBackend.designer(storeId)!);
    await _openStore(tester, storeId);

    await _scrollTo(tester, find.text(owner.name));
    expect(find.text('About the Designer'), findsOneWidget);
    expect(find.text(owner.role), findsOneWidget);
    expect(find.text('${owner.experienceYears}+ years'), findsOneWidget);
    expect(find.text(owner.languages.join(', ')), findsOneWidget);

    expect(find.text(owner.skills.first), findsOneWidget);

    // Bring the link to mid-screen, clear of the floating top bar.
    await tester.ensureVisible(find.text('View Full Profile'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Full Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Skills'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Skills'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(owner.skills.first),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('what the designer saves on About Me shows on their store', (
    tester,
  ) async {
    Services.instance = Services.mock();
    final repo = Services.instance.designerProfile;
    signInFor('/designer/profile');
    // Real timers: the mock repository waits a moment like a server.
    await tester.runAsync(() async {
      final before = await repo.loadExpertise();
      await repo.saveExpertise(
        before.copyWith(experienceYears: 14, languages: ['English', 'Marathi']),
      );
    });

    await _openStore(tester, storeId);
    await _scrollTo(tester, find.text('14+ years'));
    expect(find.text('English, Marathi'), findsOneWidget);
  });

  testWidgets('Connect with Designer opens the linked profile', (tester) async {
    final links = _FakeLinks();
    Services.instance = Services.mock(links: links);
    await _openStore(tester, storeId);

    await _scrollTo(tester, find.text('Connect with Designer'));
    await tester.tap(find.text('YouTube'));
    await tester.pump();
    expect(links.opened, [MockBackend.linksOf(storeId)['youtube']]);
  });

  testWidgets('a link no app can open shows a message', (tester) async {
    Services.instance = Services.mock(links: _FakeLinks(works: false));
    await _openStore(tester, storeId);

    await _scrollTo(tester, find.text('Connect with Designer'));
    await tester.tap(find.text('Pinterest'));
    await tester.pump();
    expect(find.text('Could not open Pinterest.'), findsOneWidget);
  });

  testWidgets('Connect shows exactly the links the designer saved', (
    tester,
  ) async {
    Services.instance = Services.mock();
    final repo = Services.instance.designerProfile;
    signInFor('/designer/profile');
    // Real timers: the mock repository waits a moment like a server.
    await tester.runAsync(() async {
      final p = await repo.loadProfile();
      await repo.saveProfile(
        p.copyWith(
          website: 'https://aarna.in',
          socialLinks: {
            SocialNetwork.youtube: 'https://youtube.com/@aarna',
            SocialNetwork.facebook: 'https://facebook.com/aarna',
          },
        ),
      );
    });

    await _openStore(tester, storeId);
    await _scrollTo(tester, find.text('Connect with Designer'));
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
    expect(find.text('Website'), findsOneWidget);
    // Removed on the form, so gone from the store; never a network the
    // form does not have (no Instagram).
    expect(find.text('Pinterest'), findsNothing);
    expect(find.text('Instagram'), findsNothing);
  });
}
