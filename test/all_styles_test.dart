import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/search_results_screen.dart';

import 'support/test_session.dart';

Future<void> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(402, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(route);
  appRouter.go(route);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUp(() {
    MockBackend.resetContent();
    Services.instance = Services.mock();
  });

  test('every style comes back with a designer count', () async {
    final styles = await const MockDiscoveryRepository().loadStyleCategories(
      city: 'Bangalore',
    );
    expect(styles.length, MockBackend.styleCategories.length);
    expect(styles.every((s) => s.designerCount != null), isTrue);
    expect(
      styles.firstWhere((s) => s.id == 'bridal').designerCount,
      greaterThan(0),
    );
  });

  testWidgets('Home "See all" opens All Styles; a tile opens its designers', (
    tester,
  ) async {
    await _open(tester, AppRoutes.home);
    await tester.tap(find.bySemanticsLabel(RegExp('See all')).first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Explore by Style'), findsOneWidget);
    expect(find.textContaining('designers'), findsWidgets);

    await tester.tap(find.bySemanticsLabel(RegExp('^Bridal')).first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.byType(SearchResultsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
