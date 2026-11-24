import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/user/account/data/api_user_account_repository.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';
import 'package:design_hub/features/user/account/domain/user_account.dart';
import 'package:design_hub/features/user/account/presentation/screens/user_edit_profile_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/widgets/location_picker_sheet.dart';
import 'package:design_hub/core/media/media_picker.dart';

/// Like the live server: ~1,400 cities, found by name or alias; with no
/// text only the popular few come back.
class _ServerCities extends MockUserAccountRepository {
  _ServerCities();

  final queries = <String>[];
  UserDetails? saved;

  static const _popular = ['Delhi', 'Mumbai', 'Pune'];
  static const _all = {
    'Patiala': ['royal city'],
    'Patna': <String>[],
    'Gorakhpur': <String>[],
    'Delhi': <String>[],
    'Mumbai': <String>[],
    'Pune': <String>[],
  };

  @override
  Future<List<String>> loadCities({String query = ''}) async {
    queries.add(query);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _popular;
    return [
      for (final e in _all.entries)
        if (e.key.toLowerCase().contains(q) || e.value.any((a) => a.contains(q)))
          e.key,
    ];
  }

  @override
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  }) async {
    saved = details;
    return super.saveDetails(details, newAvatar: newAvatar);
  }
}

Future<void> _typed(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump(const Duration(milliseconds: 350)); // search delay
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    MockUserAccountRepository.reset();
    Services.instance = Services.mock();
    Session.signIn(MockAccounts.user.user);
  });

  test('API: the typed text is searched on the server', () async {
    final asked = <Uri>[];
    final repo = ApiUserAccountRepository(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((r) async {
          asked.add(r.url);
          return http.Response(
            '{"cities":[{"name":"Patiala","state":"Punjab"},{"name":"Patna"}]}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    expect(await repo.loadCities(query: ' pat '), ['Patiala', 'Patna']);
    expect(asked.last.path, '/api/cities');
    expect(asked.last.queryParameters, {'q': 'pat', 'limit': '50'});
    await repo.loadCities();
    expect(asked.last.queryParameters.containsKey('q'), isFalse);
  });

  testWidgets('location popup: type a city that is not popular, pick it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _ServerCities();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showLocationPicker(context, repository: repo),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Gorakhpur'), findsNothing);

    // Typing quickly asks the server once, for the final text.
    await tester.enterText(find.byType(TextField), 'g');
    await tester.pump(const Duration(milliseconds: 100));
    await _typed(tester, 'gorakh');
    expect(repo.queries, ['', 'gorakh']);
    expect(find.text('SEARCH RESULTS'), findsOneWidget);

    // An alias works too (the server matches it).
    await _typed(tester, 'royal city');
    expect(find.bySemanticsLabel('Patiala'), findsOneWidget);

    await _typed(tester, 'zzzz');
    expect(find.textContaining('No city found for “zzzz”'), findsOneWidget);

    await _typed(tester, 'gorakh');
    await tester.tap(find.bySemanticsLabel('Gorakhpur'));
    await tester.pumpAndSettle();
    expect(Session.city, 'Gorakhpur');
  });

  testWidgets('Edit Profile: City opens a search box; the pick is saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _ServerCities();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: UserEditProfileScreen(repository: repo)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    final city = find.bySemanticsLabel(RegExp('^City'));
    await tester.ensureVisible(city.first);
    await tester.tap(city.first);
    await tester.pumpAndSettle();
    expect(find.text('Choose your city'), findsOneWidget);
    expect(find.text('Type your city'), findsOneWidget);

    await _typed(tester, 'patn');
    await tester.tap(find.text('Patna'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your city'), findsNothing);

    final save = find.text('Save Changes');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(repo.saved?.city, 'Patna');
  });
}
