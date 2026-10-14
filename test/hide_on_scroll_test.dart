import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_animations.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/widgets/hide_on_scroll.dart';
import 'package:design_hub/features/designer/shell/presentation/widgets/designer_bottom_nav.dart';
import 'package:design_hub/features/user/shell/presentation/widgets/user_bottom_nav.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// A list with a header and a bar, the way a shell page uses them.
class _Page extends StatefulWidget {
  const _Page({this.enabled = true});

  final bool enabled;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final visibility = ChromeVisibility();

  @override
  void dispose() {
    visibility.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: HideOnScroll(
        visibility: visibility,
        enabled: widget.enabled,
        child: Column(
          children: [
            const HideOnScrollHeader(
              child: SizedBox(height: 60, child: Text('Header')),
            ),
            Expanded(
              child: ListView(
                children: [
                  // A horizontal strip: scrolling it must not hide anything.
                  SizedBox(
                    height: 80,
                    child: ListView(
                      key: const Key('strip'),
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var i = 0; i < 20; i++)
                          SizedBox(width: 90, child: Text('chip $i')),
                      ],
                    ),
                  ),
                  for (var i = 0; i < 60; i++)
                    SizedBox(height: 60, child: Text('Row $i')),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: HideOnScrollBar(
        visibility: visibility,
        child: const SizedBox(height: 70, child: Text('Bar')),
      ),
    );
  }
}

bool _shown(WidgetTester tester) =>
    tester.state<_PageState>(find.byType(_Page)).visibility.value;

/// Moves the list by [dy] (negative = scroll down) in small steps, like a
/// finger, without a fling.
Future<void> _drag(WidgetTester tester, double dy) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byType(Scrollable).first),
  );
  const steps = 10;
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(Offset(0, dy / steps));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/// The bar's slide offset as drawn (0 = in place, >0 = moved down).
double _barOffset(WidgetTester tester, Type nav) => tester
    .widget<AnimatedSlide>(
      find.ancestor(of: find.byType(nav), matching: find.byType(AnimatedSlide)),
    )
    .offset
    .dy;

void main() {
  group('HideOnScroll', () {
    Future<void> pump(WidgetTester tester, {bool enabled = true}) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: _Page(enabled: enabled)));
    }

    testWidgets('scroll down hides; a small scroll up shows', (tester) async {
      await pump(tester);
      expect(_shown(tester), isTrue);

      await _drag(tester, -300);
      expect(_shown(tester), isFalse);
      // The bar is slid out and the header folded away.
      final bar = tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
      expect(bar.offset.dy, greaterThan(1));
      expect(tester.getSize(find.byType(HideOnScrollHeader)).height, 0);

      await _drag(tester, 40); // ~18 px of it is touch slop
      expect(_shown(tester), isTrue);
      expect(tester.getSize(find.byType(HideOnScrollHeader)).height, 60);
    });

    testWidgets('a tiny scroll does nothing', (tester) async {
      await pump(tester);
      await _drag(tester, -40); // leave the very top first
      await _drag(tester, 30); // ...and come back up: shown
      expect(_shown(tester), isTrue);
      await _drag(tester, -12); // below the threshold
      expect(_shown(tester), isTrue);
    });

    testWidgets('back at the top it is always shown', (tester) async {
      await pump(tester);
      await _drag(tester, -400);
      expect(_shown(tester), isFalse);
      await tester.fling(find.text('Row 8'), const Offset(0, 2000), 4000);
      await tester.pumpAndSettle();
      expect(_shown(tester), isTrue);
    });

    testWidgets('horizontal rows do not hide it', (tester) async {
      await pump(tester);
      await tester.drag(find.byKey(const Key('strip')), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(_shown(tester), isTrue);
    });

    testWidgets('switched off: scrolling never hides it', (tester) async {
      await pump(tester, enabled: false);
      await _drag(tester, -400);
      expect(_shown(tester), isTrue);
    });

    testWidgets('reduce motion: it moves without animating', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester);
      await _drag(tester, -300);
      final bar = tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
      expect(bar.duration, Duration.zero);
      expect(
        AppAnimations.of(
          tester.element(find.byType(_Page)),
          AppAnimations.chromeHide,
        ),
        Duration.zero,
      );
    });
  });

  group('in the app', () {
    setUpAll(() async {
      await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
      await _loadFont(
        'PlayfairDisplay',
        'assets/google_fonts/PlayfairDisplay.ttf',
      );
    });
    setUp(() => Services.instance = Services.mock());

    Future<void> open(WidgetTester tester, String location) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      signInFor(location);
      appRouter.go(location);
      await tester.pumpWidget(
        MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pumpAndSettle();
    }

    Future<void> scroll(WidgetTester tester, double dy) async {
      await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
      await tester.pumpAndSettle();
    }

    testWidgets('user Feed: down hides the bar, up brings it back', (
      tester,
    ) async {
      await open(tester, AppRoutes.feed);
      expect(_barOffset(tester, UserBottomNav), 0);
      await scroll(tester, -500);
      expect(_barOffset(tester, UserBottomNav), greaterThan(1));
      await scroll(tester, 60);
      expect(_barOffset(tester, UserBottomNav), 0);
    });

    testWidgets('hidden bar comes back when another page opens', (
      tester,
    ) async {
      await open(tester, AppRoutes.bookings);
      await scroll(tester, -400);
      expect(_barOffset(tester, UserBottomNav), greaterThan(1));
      appRouter.go(AppRoutes.profile);
      await tester.pumpAndSettle();
      expect(_barOffset(tester, UserBottomNav), 0);
    });

    testWidgets('Reels never hides the bar', (tester) async {
      await open(tester, AppRoutes.reels);
      await tester.fling(
        find.byType(PageView).first,
        const Offset(0, -500),
        1500,
      );
      await tester.pumpAndSettle();
      expect(_barOffset(tester, UserBottomNav), 0);
    });

    testWidgets('designer Bookings: same behaviour', (tester) async {
      await open(tester, AppRoutes.designerBookings);
      await scroll(tester, -500);
      expect(_barOffset(tester, DesignerBottomNav), greaterThan(1));
      await scroll(tester, 40);
      expect(_barOffset(tester, DesignerBottomNav), 0);
    });
  });
}
