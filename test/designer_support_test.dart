import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/constants/app_icons.dart';
import 'package:design_hub/core/utils/contact_launcher.dart';
import 'package:design_hub/features/designer/support/data/mock_support_repository.dart';
import 'package:design_hub/features/designer/support/domain/support_content.dart';
import 'package:design_hub/features/designer/support/presentation/screens/contact_support_screen.dart';
import 'package:design_hub/features/designer/support/presentation/widgets/support_widgets.dart';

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

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await tester.runAsync(() async {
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
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Finder get _list => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// Scrolls [target] into view, then lifts it clear of the floating nav bar.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 300, scrollable: _list);
  await tester.drag(_list, const Offset(0, -200));
  await tester.pumpAndSettle();
}

/// Records what would have been dialled / mailed.
class _FakeLauncher implements ContactLauncher {
  _FakeLauncher({this.works = true});

  final bool works;
  String? called;
  String? mailed;

  @override
  Future<bool> call(String phone) async {
    called = phone;
    return works;
  }

  @override
  Future<bool> email(String address, {String? subject}) async {
    mailed = address;
    return works;
  }
}

/// Admin returned an almost empty config.
class _SparseRepo extends MockSupportRepository {
  const _SparseRepo();

  @override
  Future<SupportContent> loadSupportContent() async => const SupportContent(
    phone: '',
    phoneLabel: '',
    hours: '',
    hoursNote: '',
    email: '',
    checklistIntro: '',
    checklist: [],
    topics: [
      SupportTopic(id: 'x', title: 'Payouts', subtitle: '', icon: 'new-key'),
    ],
    featuredArticles: [],
  );
}

Future<void> _pumpScreen(WidgetTester tester, Widget screen) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: screen),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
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
    MockSupportRepository.feedback.clear();
    // Clipboard is a platform call; answer it in tests.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  test('unknown admin icon keys fall back to the help icon', () {
    expect(supportTopicIcon('calendar'), AppIcons.calendar);
    expect(supportTopicIcon('something-new'), AppIcons.circleHelp);
  });

  testWidgets('support page renders the admin content', (tester) async {
    await _openRoute(tester, '/designer/profile/support');
    expect(tester.takeException(), isNull);
    expect(find.text('Contact Support'), findsWidgets);
    expect(find.text('+91 1800 123 4567'), findsOneWidget);
    expect(find.text('Booking Issues'), findsOneWidget);
    expect(find.text('Collection'), findsWidgets); // topic + nav tab
  });

  testWidgets('profile Help & Support row opens the page', (tester) async {
    await _openRoute(tester, '/designer/profile');
    final row = find.text('Help & Support');
    await _reveal(tester, row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Call Our Support Team'), findsOneWidget);
  });

  testWidgets('number dials, Contact Support mails, fallback copies', (
    tester,
  ) async {
    final launcher = _FakeLauncher();
    await _pumpScreen(tester, ContactSupportScreen(launcher: launcher));
    await tester.tap(find.text('+91 1800 123 4567'));
    expect(launcher.called, '+91 1800 123 4567');

    final contact = find.text('Contact Support').last;
    await tester.ensureVisible(contact);
    await tester.pumpAndSettle();
    await tester.tap(contact);
    expect(launcher.mailed, 'support@flaunze.in');
  });

  testWidgets('no dialer → number copied', (tester) async {
    await _pumpScreen(
      tester,
      ContactSupportScreen(launcher: _FakeLauncher(works: false)),
    );
    await tester.tap(find.text('+91 1800 123 4567'));
    await tester.pumpAndSettle();
    expect(find.text('Number copied: +91 1800 123 4567'), findsOneWidget);
  });

  testWidgets('sparse admin config hides empty sections', (tester) async {
    await _pumpScreen(
      tester,
      const ContactSupportScreen(repository: _SparseRepo()),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Call Our Support Team'), findsNothing);
    expect(find.text('Helpful Information'), findsNothing);
    expect(find.text('Related Articles'), findsNothing);
    expect(find.text('Still need help?'), findsNothing);
    expect(find.text('Payouts'), findsOneWidget);
  });

  testWidgets('article opens as a card and records feedback', (tester) async {
    await _openRoute(tester, '/designer/profile/support');
    final row = find.text('How do I manage a booking?');
    await _reveal(tester, row);
    await tester.tap(row);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Step-by-Step Guide'), findsOneWidget);
    expect(find.text('Last updated: 10 Sep 2025'), findsOneWidget);
    expect(find.text('Good to Know'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final no = find.bySemanticsLabel('No');
    await tester.ensureVisible(no);
    await tester.tap(no);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(MockSupportRepository.feedback['manage-booking'], isFalse);
    expect(find.text('Thanks for your feedback!'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Step-by-Step Guide'), findsNothing);
  });

  testWidgets('topic row lists that topic, View All lists all', (tester) async {
    await _openRoute(tester, '/designer/profile/support/faqs?topic=services');
    expect(tester.takeException(), isNull);
    expect(find.text('New Arrivals'), findsWidgets);
    expect(find.text('How do I add a new collection?'), findsOneWidget);
    expect(find.text('How do I cancel a booking?'), findsNothing);

    await _openRoute(tester, '/designer/profile/support/faqs');
    expect(find.text('Frequently Asked Questions'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'password');
    await tester.pumpAndSettle();
    expect(find.text('How do I change my password?'), findsOneWidget);
    expect(find.text('How do I cancel a booking?'), findsNothing);
  });
}
