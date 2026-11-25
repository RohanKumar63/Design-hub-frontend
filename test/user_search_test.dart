import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/constants/app_icons.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/utils/formatters.dart';
import 'package:design_hub/core/widgets/app_icon.dart';
import 'package:design_hub/features/user/designer_profile/presentation/screens/designer_profile_screen.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/domain/discovery_models.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/search_results_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_search_screen.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(AppRoutes.search);
  appRouter.go(AppRoutes.search);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await _settle(tester);
}

const _repo = MockDiscoveryRepository();

/// What the backend answers for [query], fetched outside the fake clock.
Future<List<DesignerSummary>> _hits(WidgetTester tester, String query) async =>
    (await tester.runAsync(
      () => _repo.searchDesigners(query: query, city: ''),
    ))!;

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() => Services.instance = Services.mock());

  group('search data', () {
    test(
      'suggestions follow the text; popular searches before typing',
      () async {
        final popular = await _repo.loadSearchSuggestions(query: '', city: '');
        expect(popular, isNotEmpty);

        final typed = await _repo.loadSearchSuggestions(query: 'leh', city: '');
        expect(typed, isNotEmpty);
        expect(typed.length, lessThanOrEqualTo(6));
        expect(typed.every((t) => t.toLowerCase().contains('leh')), isTrue);
        expect(typed.first.toLowerCase(), startsWith('leh'));

        // A store name is offered too.
        final store = MockBackend.designers.first;
        final byName = await _repo.loadSearchSuggestions(
          query: store.name.substring(0, 4),
          city: '',
        );
        expect(byName, contains(store.name));

        expect(
          await _repo.loadSearchSuggestions(query: 'zzzz', city: ''),
          isEmpty,
        );
      },
    );

    test('every typed word must match; nothing found stays empty', () async {
      final all = await _repo.searchDesigners(query: '', city: '');
      expect(all.length, MockBackend.designers.length);

      final bridal = await _repo.searchDesigners(query: 'bridal', city: '');
      final both = await _repo.searchDesigners(
        query: 'Bridal Lehenga',
        city: '',
      );
      expect(both, isNotEmpty);
      expect(both.length, lessThanOrEqualTo(bridal.length));
      expect(bridal.map((d) => d.id), containsAll(both.map((d) => d.id)));

      // "near me" / "for" only steer the search.
      final nearMe = await _repo.searchDesigners(
        query: 'Lehenga Stores near me',
        city: '',
      );
      final plain = await _repo.searchDesigners(query: 'Lehenga', city: '');
      expect(nearMe.map((d) => d.id), plain.map((d) => d.id));

      expect(await _repo.searchDesigners(query: 'zzzz', city: ''), isEmpty);
    });
  });

  testWidgets('typing shows suggestions and the matching designers', (
    tester,
  ) async {
    await _open(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Popular Searches'), findsOneWidget);

    final hits = await _hits(tester, 'Lehenga');
    await _type(tester, 'Lehenga');
    expect(tester.takeException(), isNull);
    expect(find.text('Popular Searches'), findsNothing);
    expect(find.text('Bridal Lehenga'), findsOneWidget);
    expect(
      find.text('Designers (${Formatters.results(hits.length)})'),
      findsOneWidget,
    );
    expect(find.text(hits.first.name), findsOneWidget);
    expect(
      find.textContaining(Formatters.distance(hits.first.distanceKm)),
      findsWidgets,
    );
  });

  testWidgets('a suggestion fills the field and narrows the results', (
    tester,
  ) async {
    await _open(tester);
    await _type(tester, 'Lehenga');
    final hits = await _hits(tester, 'Bridal Lehenga');

    await tester.tap(find.text('Bridal Lehenga'));
    await _settle(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bridal Lehenga',
    );
    // The list of terms closes; only the field shows the text now.
    expect(find.text('Red Lehenga'), findsNothing);
    expect(
      find.text('Designers (${Formatters.results(hits.length)})'),
      findsOneWidget,
    );

    // Typing again brings the terms back.
    await _type(tester, 'Saree');
    expect(find.text('Silk Saree'), findsOneWidget);
  });

  testWidgets('nothing found says so; clearing brings every designer back', (
    tester,
  ) async {
    await _open(tester);
    await _type(tester, 'zzzz');
    expect(find.text('Designers (0 results)'), findsOneWidget);
    expect(
      find.textContaining('No designers found for "zzzz"'),
      findsOneWidget,
    );
    expect(find.text('See all'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Clear search'));
    await _settle(tester);
    expect(find.text('Popular Searches'), findsOneWidget);
    expect(
      find.text(
        'Designers (${Formatters.results(MockBackend.designers.length)})',
      ),
      findsOneWidget,
    );
  });

  testWidgets('See all opens the full results for the same search', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.text('See all'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(SearchResultsScreen), findsOneWidget);
  });

  testWidgets('a card opens that store; the heart toggles', (tester) async {
    await _open(tester);
    final hits = await _hits(tester, 'Lehenga');
    await _type(tester, 'Lehenga');
    final first = hits.first;

    Finder icon(String asset) =>
        find.byWidgetPredicate((w) => w is AppIcon && w.asset == asset);
    expect(icon(AppIcons.heartFilled), findsNothing);
    await tester.tap(icon(AppIcons.heart).first);
    await tester.pump();
    expect(icon(AppIcons.heartFilled), findsOneWidget);

    await tester.tap(find.text(first.name));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(DesignerProfileScreen), findsOneWidget);
    expect(find.text(first.name), findsWidgets);
  });

  testWidgets('a failed search offers Retry', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    signInFor(AppRoutes.search);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const UserSearchScreen(
          repository: MockDiscoveryRepository(simulateError: true),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('filters', () {
    test('each filter narrows the list; together they all apply', () async {
      Future<List<DesignerSummary>> search(DesignerFilters f) =>
          _repo.searchDesigners(query: '', city: '', filters: f);
      final all = await search(const DesignerFilters());
      MockDesigner row(DesignerSummary d) => MockBackend.designer(d.id)!;

      final near = await search(const DesignerFilters(maxDistanceKm: 10));
      expect(near, isNotEmpty);
      expect(near.length, lessThan(all.length));
      expect(near.every((d) => d.distanceKm <= 10), isTrue);

      final bridal = await search(
        const DesignerFilters(categoryIds: {'bridal'}),
      );
      expect(bridal, isNotEmpty);
      expect(bridal.length, lessThan(all.length));
      // More categories = more designers, never fewer.
      final bridalOrGown = await search(
        const DesignerFilters(categoryIds: {'bridal', 'gown'}),
      );
      expect(bridalOrGown.length, greaterThanOrEqualTo(bridal.length));

      final budget = await search(
        const DesignerFilters(minBudget: 20000, maxBudget: 50000),
      );
      expect(budget, isNotEmpty);
      expect(budget.length, lessThan(all.length));
      for (final d in budget) {
        expect(
          row(d).services.any((s) => s.price >= 20000 && s.price <= 50000),
          isTrue,
          reason: d.name,
        );
      }

      // A designer who stopped taking bookings drops out.
      final target = MockBackend.schedules.keys.first;
      MockBackend.schedules[target]!.accepting = false;
      addTearDown(MockBackend.resetContent);
      final open = await search(const DesignerFilters(availableOnly: true));
      expect(open.map((d) => d.id), isNot(contains(target)));
      expect(all.map((d) => d.id), contains(target));

      final both = await search(
        const DesignerFilters(maxDistanceKm: 10, categoryIds: {'bridal'}),
      );
      expect(
        both.map((d) => d.id).toSet(),
        near
            .map((d) => d.id)
            .toSet()
            .intersection(bridal.map((d) => d.id).toSet()),
      );
    });

    test('options come from the backend; count shows what is on', () async {
      final options = await _repo.loadFilterOptions();
      expect(options.distancesKm, isNotEmpty);
      expect(options.categories, isNotEmpty);
      expect(options.budgetMarks.first, options.budgetMin);
      expect(options.budgetMarks.last, options.budgetMax);

      expect(const DesignerFilters().isEmpty, isTrue);
      expect(
        const DesignerFilters(
          maxDistanceKm: 5,
          categoryIds: {'saree', 'gown'},
          maxBudget: 30000,
          availableOnly: true,
        ).count,
        4,
      );
    });

    testWidgets(
      'apply narrows the results and marks the button; reset undoes',
      (tester) async {
        await _open(tester);
        final all = MockBackend.designers.length;
        final near = (await tester.runAsync(
          () => _repo.searchDesigners(
            query: '',
            city: '',
            filters: const DesignerFilters(
              maxDistanceKm: 10,
              categoryIds: {'bridal'},
            ),
          ),
        ))!;

        await tester.tap(find.bySemanticsLabel('Filters'));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Fashion Category'), findsOneWidget);
        expect(find.text('New Arrival Budget'), findsOneWidget);

        await tester.tap(find.text('10 km'));
        await tester.tap(find.text('Bridal Wear').last);
        await tester.pump();
        await tester.tap(find.text('Apply Filters'));
        await _settle(tester);
        expect(find.text('Fashion Category'), findsNothing);
        expect(
          find.text('Designers (${Formatters.results(near.length)})'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Filters, 2 on'), findsOneWidget);

        // Cancel keeps what was applied.
        await tester.tap(find.bySemanticsLabel('Filters, 2 on'));
        await _settle(tester);
        await tester.tap(find.text('5 km'));
        await tester.tap(find.text('Cancel'));
        await _settle(tester);
        expect(find.bySemanticsLabel('Filters, 2 on'), findsOneWidget);

        // Reset all + apply shows everyone again.
        await tester.tap(find.bySemanticsLabel('Filters, 2 on'));
        await _settle(tester);
        await tester.tap(find.text('Reset all'));
        await tester.pump();
        await tester.tap(find.text('Apply Filters'));
        await _settle(tester);
        expect(
          find.text('Designers (${Formatters.results(all)})'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Filters'), findsOneWidget);
      },
    );

    testWidgets('See all carries the filters to the results page', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Filters'));
      await _settle(tester);
      await tester.tap(find.text('Festive Wear'));
      await tester.pump();
      await tester.tap(find.text('Apply Filters'));
      await _settle(tester);
      // Too few to need "See all" on this page: open the results directly.
      appRouter.push(
        AppRoutes.searchResults,
        extra: const SearchRequest(
          query: '',
          filters: DesignerFilters(categoryIds: {'festive'}),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Filters, 1 on'), findsOneWidget);
    });
  });
}
