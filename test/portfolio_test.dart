import 'dart:io';

import 'package:flutter/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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

void main() {
  setUpAll(_loadFonts);
  testWidgets('portfolio lists the collections', (tester) async {
    await _open(tester, AppRoutes.portfolio('dr1'));

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Aarna Couture'), findsOneWidget);
    expect(find.text('Bridal'), findsOneWidget);
    expect(find.text('24 Photos'), findsOneWidget);
    expect(find.text('Saree'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a collection opens its gallery; close returns', (
    tester,
  ) async {
    await _open(tester, AppRoutes.portfolio('dr1'));

    await tester.tap(find.text('Bridal'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Bridal Collection'), findsOneWidget);
    expect(find.text('24 Photos'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Bridal Collection'), findsNothing);
    expect(find.text('Portfolio'), findsOneWidget);
  });

  testWidgets('store portfolio tile opens portfolio then the gallery', (
    tester,
  ) async {
    await _open(tester, AppRoutes.designerProfile('dr1'));

    final tile = find.bySemanticsLabel('Lehenga Sets');
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(tile);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Bridal Collection'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Portfolio'), findsOneWidget);
  });
}
