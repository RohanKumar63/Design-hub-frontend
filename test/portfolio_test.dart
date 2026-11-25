import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/router/app_routes.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/mock/mock_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_session.dart';

Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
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

// Expectations come from the mock backend, not from typed-in values.
final _designer = MockBackend.designer('aarna-couture')!;
final _bridal = _designer.collections.firstWhere((c) => c.id == 'bridal');
final _photos = '${_bridal.photoUrls.length} Photos';

void main() {
  setUpAll(_loadFonts);
  testWidgets('portfolio lists the collections', (tester) async {
    await _open(tester, AppRoutes.portfolio(_designer.id));

    expect(find.text('Collection'), findsOneWidget);
    expect(find.text(_designer.name), findsOneWidget);
    expect(find.text(_bridal.title), findsOneWidget);
    expect(find.text(_photos), findsOneWidget);
    expect(
      find.text(_designer.collections.firstWhere((c) => c.id == 'saree').title),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a collection opens its gallery; close returns', (
    tester,
  ) async {
    await _open(tester, AppRoutes.portfolio(_designer.id));

    await tester.tap(find.text(_bridal.title));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('${_bridal.title} Collection'), findsOneWidget);
    expect(find.text(_photos), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('${_bridal.title} Collection'), findsNothing);
    expect(find.text('Collection'), findsOneWidget);
  });

  testWidgets('store portfolio tile opens portfolio then the gallery', (
    tester,
  ) async {
    await _open(tester, AppRoutes.designerProfile(_designer.id));

    // The specialities row also says "Bridal Wear": match the portfolio tile
    // semantics label ("Bridal Wear, N photos").
    final tile = find.bySemanticsLabel(
      '${_bridal.title}, ${_bridal.photoUrls.length} photos',
    );
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(tile);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('${_bridal.title} Collection'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Collection'), findsOneWidget);
  });
}
