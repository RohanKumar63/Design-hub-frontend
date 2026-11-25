import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/core/constants/app_icons.dart';
import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_colors.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_scenario.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/widgets/app_icon.dart';
import 'package:design_hub/features/designer/bookings/data/mock_designer_booking_repository.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';

import 'support/routes.dart';
import 'support/test_session.dart';

/// Opens every page and checks each piece of text against the solid colour
/// behind it: WCAG AA, 4.5:1 for normal text and 3:1 for large text (24 px,
/// or 18.66 px bold). Text over photos, gradients or see-through fills is
/// skipped because the colour behind it is not known. Disabled text
/// ([AppColors.textDisabled]) is exempt, as WCAG allows. Icons ([AppIcon])
/// need 3:1, except decorative rating stars. Pages are checked with normal, empty and error mock data.

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// [fg] drawn over the opaque [bg].
Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

/// The solid colour a widget paints behind its child, or `null` when it
/// paints nothing; [_unknown] when it paints an image, gradient or a
/// see-through colour.
const _unknown = Color(0x01000000);

Color? _paints(Widget w, BuildContext context) {
  Color? fromDecoration(Decoration? d) {
    if (d is BoxDecoration) {
      if (d.image != null || d.gradient != null) return _unknown;
      return d.color;
    }
    if (d is ShapeDecoration) {
      if (d.image != null || d.gradient != null) return _unknown;
      return d.color;
    }
    return null;
  }

  final c = switch (w) {
    ColoredBox(:final color) => color,
    DecoratedBox(:final decoration, :final position)
        when position == DecorationPosition.background =>
      fromDecoration(decoration),
    Container(:final color?) => color,
    Container(:final decoration) => fromDecoration(decoration),
    Ink(:final decoration) => fromDecoration(decoration),
    Material(:final type, :final color)
        when type != MaterialType.transparency =>
      color ?? Theme.of(context).colorScheme.surface,
    Card(:final color) => color ?? Theme.of(context).cardTheme.color,
    Scaffold(:final backgroundColor) =>
      backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
    Image() => _unknown,
    _ => null,
  };
  if (c == null || c.a == 0) return null;
  if (c.a < 1) return _unknown;
  return c;
}

class _Finding {
  _Finding(this.route, this.text, this.fg, this.bg, this.ratio, this.need);
  final String route, text;
  final Color fg, bg;
  final double ratio, need;
  String hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  @override
  String toString() =>
      '$route  "$text"  ${hex(fg)} on ${hex(bg)} = ${ratio.toStringAsFixed(2)} (needs $need)';
}

/// The solid colour behind [element], or `null` when unknown or hidden.
Color? _behind(Element element) {
  var hidden = false;
  Color? bg;
  Element? child = element;
  element.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Offstage && w.offstage) hidden = true;
    if (w is Opacity && w.opacity < 1) hidden = true;
    if (w is Visibility && !w.visible) hidden = true;
    if (w is Stack) {
      // Laid over an earlier child (e.g. a photo): unknown behind.
      final idx = w.children.indexWhere((k) => _contains(a, k, child!));
      if (idx > 0) {
        bg = _unknown;
        return false;
      }
    }
    final p = _paints(w, a);
    if (p != null) {
      bg = p;
      return false;
    }
    child = a;
    return true;
  });
  if (hidden || bg == _unknown) return null;
  return bg;
}

List<_Finding> _check(WidgetTester tester, String route) {
  final found = <_Finding>[];
  for (final element in find.byType(AppIcon).evaluate()) {
    final icon = element.widget as AppIcon;
    final fg = icon.color;
    if (fg.a == 0 || fg == AppColors.textDisabled) continue;
    // Rating stars sit next to the rating number, so they are decorative
    // (WCAG 1.4.11 does not apply); they keep the gold fill.
    if (icon.asset == AppIcons.starFilled) continue;
    final bg = _behind(element);
    if (bg == null) continue;
    final ratio = _contrast(_over(fg, bg), bg);
    if (ratio < 3 - 0.005) {
      final name = icon.asset.split('/').last;
      found.add(_Finding(route, 'icon $name', fg, bg, ratio, 3));
    }
  }
  for (final element in find.byType(RichText).evaluate()) {
    final rich = element.widget as RichText;
    final style = rich.text.style;
    final fg = style?.color;
    final text = rich.text.toPlainText().trim();
    if (fg == null || fg.a == 0 || text.isEmpty) continue;
    if (fg == AppColors.textDisabled) continue;
    final bg = _behind(element);
    if (bg == null) continue;
    final size = style?.fontSize ?? 14;
    final bold = (style?.fontWeight?.value ?? 400) >= 700;
    final large = size >= 24 || (bold && size >= 18.66);
    final need = large ? 3.0 : 4.5;
    final ratio = _contrast(_over(fg, bg), bg);
    if (ratio < need - 0.005) {
      found.add(_Finding(route, text.split('\n').first, fg, bg, ratio, need));
    }
  }
  return found;
}

/// Whether [stackChild] (a direct child widget of the Stack element
/// [stack]) is the subtree that holds [descendant].
bool _contains(Element stack, Widget stackChild, Element descendant) {
  var hit = false;
  stack.visitChildElements((c) {
    // Stack's render object element children map 1:1 to its children.
    c.widget == stackChild ? hit = _isAncestor(c, descendant) || hit : null;
  });
  if (hit) return true;
  // Stack builds a MultiChildRenderObjectElement under itself.
  var found = false;
  stack.visitChildElements((inner) {
    inner.visitChildElements((c) {
      if (c.widget == stackChild && _isAncestor(c, descendant)) found = true;
    });
  });
  return found;
}

bool _isAncestor(Element a, Element d) {
  if (a == d) return true;
  var yes = false;
  d.visitAncestorElements((x) {
    if (x == a) {
      yes = true;
      return false;
    }
    return true;
  });
  return yes;
}

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });

  var scenario = MockScenario.normal;

  void reset() {
    MockScenario.current = MockScenario.normal;
    MockBackend.resetContent();
    MockUserAccountRepository.reset();
    Services.instance = Services.mock(scenario: scenario);
  }

  setUp(reset);
  tearDown(() {
    scenario = MockScenario.normal;
    reset();
  });

  Future<void> sweep(
    WidgetTester tester,
    List<String> routes, {
    bool signedIn = true,
  }) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final all = <String>{};
    for (final route in routes) {
      reset();
      signedIn ? signInFor(route) : Session.signOut();
      appRouter.go(route);
      await tester.pumpWidget(
        MaterialApp.router(
          key: UniqueKey(),
          theme: buildAppTheme(),
          routerConfig: appRouter,
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      all.addAll(_check(tester, route).map((f) => '$f'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
      while (tester.takeException() != null) {}
    }
    expect(all, isEmpty, reason: '\n${all.join('\n')}\n');
  }

  testWidgets('sign-in and onboarding pages', (tester) async {
    await sweep(tester, publicRoutes, signedIn: false);
  });
  testWidgets('user pages', (tester) async {
    await sweep(tester, userRoutes);
  });
  testWidgets('designer pages', (tester) async {
    MockDesignerBookingRepository.clock = DateTime.now;
    await sweep(tester, designerRoutes);
  });

  for (final s in [MockScenario.empty, MockScenario.error]) {
    testWidgets('all pages with ${s.name} data', (tester) async {
      scenario = s;
      MockDesignerBookingRepository.clock = DateTime.now;
      await sweep(tester, [...userRoutes, ...designerRoutes]);
    });
  }
}
