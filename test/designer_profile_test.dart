import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:design_hub/features/designer/profile/domain/designer_profile.dart';
import 'package:design_hub/features/designer/profile/domain/designer_profile_repository.dart';
import 'package:design_hub/features/designer/profile/presentation/screens/edit_profile_screen.dart';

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
    ...Directory('assets/mock').listSync(),
  ].whereType<File>()) {
    await precacheImage(
      AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
      element,
    );
  }
});

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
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
  setUp(MockDesignerProfileRepository.reset);

  testWidgets('profile page shows the backend profile', (tester) async {
    await _openRoute(tester, '/designer/profile');
    expect(tester.takeException(), isNull);
    expect(find.text('Riya Sharma'), findsOneWidget);
    expect(find.text('VERIFIED'), findsOneWidget);
    expect(find.text('riya.sharma@gmail.com'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Delete Account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Delete Account'), findsOneWidget);
    // The one designer nav bar is on this page too.
    expect(find.text('Portfolio'), findsOneWidget);
  });

  testWidgets('edit, save and see the change on the profile page', (
    tester,
  ) async {
    await _openRoute(tester, '/designer/profile');
    await tester.tap(find.text('Edit Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('151/500'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Riya Sharma'),
      'Riya S',
    );
    final save = find.text('Save Changes');
    await _scrollTo(tester, save);
    await tester.tap(save);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Riya S'), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('required fields and bad email block saving', (tester) async {
    await _openEdit(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Riya Sharma'), '');
    await tester.enterText(
      find.widgetWithText(TextField, 'riya.sharma@gmail.com'),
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
}
