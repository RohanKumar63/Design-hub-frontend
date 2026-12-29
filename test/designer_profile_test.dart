import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/mock/mock_backend.dart';
import 'package:flaunze/core/mock/mock_accounts.dart';
import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/theme/app_colors.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/media/media_picker.dart';
import 'package:flaunze/features/designer/profile/data/api_designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/domain/designer_profile.dart';
import 'package:flaunze/features/designer/profile/domain/designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/presentation/screens/edit_profile_screen.dart';
import 'package:flaunze/features/designer/profile/presentation/screens/expertise_screens.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _precache(WidgetTester tester) => tester.runAsync(() async {
  final element = tester.element(find.byType(Scaffold).first);
  for (final f in [
    ...Directory('assets/images').listSync(),
  ].whereType<File>().where((f) => !f.path.endsWith('.gif'))) {
    // The animated splash GIF never finishes precaching in tests.
    await precacheImage(
      AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
      element,
    );
  }
});

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _precache(tester);
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

Future<void> _openEdit(
  WidgetTester tester, {
  DesignerProfileRepository repository = const MockDesignerProfileRepository(),
  MediaPicker picker = const GalleryMediaPicker(),
}) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: EditProfileScreen(repository: repository, picker: picker),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) => tester
    .scrollUntilVisible(target, 300, scrollable: find.byType(Scrollable).first);

class _FakePicker implements MediaPicker {
  @override
  Future<PickedVideo?> pickVideo() async => null;

  _FakePicker(this.size);

  final int size;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async => [
    PickedImage(name: 'p.jpg', bytes: Uint8List(size)),
  ];
}

/// Loads fine, fails on save.
class _FailingSave extends MockDesignerProfileRepository {
  const _FailingSave();

  @override
  Future<DesignerProfile> saveProfile(
    DesignerProfile profile, {
    PickedImage? newAvatar,
    PickedImage? newBanner,
  }) async =>
      throw const ProfileException('Could not save your profile. Try again.');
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
    MockDesignerProfileRepository.reset();
    MockBackend.resetContent();
    Session.signIn(MockAccounts.designer.user);
  });

  // My Profile shows the test designer account and their store.
  final account = MockAccounts.designer.user;
  final store = MockBackend.designer(account.designerId!)!;

  testWidgets('profile page shows the backend profile', (tester) async {
    await _openRoute(tester, '/designer/profile');
    expect(tester.takeException(), isNull);
    expect(find.text(account.fullName), findsOneWidget);
    expect(find.text('VERIFIED'), findsOneWidget);
    expect(find.text(account.email), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Delete Account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Delete Account'), findsOneWidget);
    // The one designer nav bar is on this page too.
    expect(find.text('Collection'), findsOneWidget);
  });

  testWidgets('edit, save and see the change on the profile page', (
    tester,
  ) async {
    await _openRoute(tester, '/designer/profile');
    await tester.tap(find.text('Edit Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('${store.bio.length}/500'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, account.fullName),
      'Aarna M',
    );
    final save = find.text('Save Changes');
    await _scrollTo(tester, save);
    await tester.tap(save);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Aarna M'), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('required fields and bad email block saving', (tester) async {
    await _openEdit(tester);
    await tester.enterText(
      find.widgetWithText(TextField, account.fullName),
      '',
    );
    await tester.enterText(
      find.widgetWithText(TextField, account.email),
      'nope',
    );
    final save = find.text('Save Changes');
    await _scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Please fix the highlighted fields.'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  testWidgets('save failure shows the message and keeps the form', (
    tester,
  ) async {
    await _openEdit(tester, repository: const _FailingSave());
    final save = find.text('Save Changes');
    await _scrollTo(tester, save);
    await tester.tap(save);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save your profile. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Save Changes'), findsOneWidget);
  });

  testWidgets('a photo over 5 MB is rejected', (tester) async {
    await _openEdit(tester, picker: _FakePicker(6 * 1024 * 1024));
    await tester.tap(find.text('Change Photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('over 5 MB'), findsOneWidget);
  });

  group('About Me & Skills/Specializations in production mode', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() {
      MockBackend.sampleData = true;
      Services.instance = Services.mock();
    });

    test('ApiDesignerProfileRepository falls back cleanly on 404 and persists locally', () async {
      final api = ApiClient(
        baseUrl: 'https://api.example.com',
        client: MockClient((req) async {
          if (req.url.path == '/api/designer/profile') {
            return http.Response(
              jsonEncode({
                'profile': {
                  'fullName': 'Aarna Singh',
                  'bio': 'Custom bridal studio',
                  'yearsOfExperience': 6,
                },
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        }),
      );
      final repo = ApiDesignerProfileRepository(api);

      final initial = await repo.loadExpertise();
      expect(initial.about, 'Custom bridal studio');
      expect(initial.experienceYears, 6);

      await repo.saveExpertise(
        initial.copyWith(
          skills: ['Zardozi'],
          specializations: ['Bridal lehengas'],
        ),
      );
      final reloaded = await repo.loadExpertise();
      expect(reloaded.skills, ['Zardozi']);
      expect(reloaded.specializations, ['Bridal lehengas']);

      final options = await repo.loadSkillOptions();
      expect(options, contains('Zardozi'));
    });

    testWidgets('AboutMeScreen and SkillsScreen open and save without Could not load error', (
      tester,
    ) async {
      MockBackend.sampleData = false;
      MockDesignerProfileRepository.reset();
      Services.instance = Services.mock();

      await _openRoute(tester, '/designer/profile/skills');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byType(SkillsScreen), findsOneWidget);
      expect(find.text('Could not load. Tap to retry.'), findsNothing);
      // No predefined skill chips; strictly user-entered input.
      expect(find.text('Zardozi'), findsNothing);
      expect(find.byType(FilterChip), findsNothing);

      final skillField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Add a skill',
      );
      await tester.enterText(skillField, 'Chikankari');
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Chikankari'), findsOneWidget);
      final chipStyle = DefaultTextStyle.of(
        tester.element(find.text('Chikankari')),
      ).style;
      expect(chipStyle.color, AppColors.textPrimary);

      final specField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Add a specialization',
      );
      await tester.enterText(specField, 'Festive kurta');

      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        find.text('Write at least 30 characters about your work.'),
        findsNothing,
      );

      final reloaded = await tester.runAsync(
        () => Services.instance.designerProfile.loadExpertise(),
      );
      expect(reloaded!.skills, ['Chikankari']);
      expect(reloaded.specializations, ['Festive kurta']);

      await _openRoute(tester, '/designer/profile/about');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(AboutMeScreen), findsOneWidget);
      expect(find.text('Could not load. Tap to retry.'), findsNothing);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Write at least 30 characters about your work.'),
        findsOneWidget,
      );
    });
  });
}
