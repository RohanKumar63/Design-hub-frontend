import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/config/api_config.dart';
import 'package:flaunze/core/config/app_features.dart';
import 'package:flaunze/core/config/app_links.dart';
import 'package:flaunze/core/mock/mock_accounts.dart';
import 'package:flaunze/core/moderation/content_filter.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/utils/link_launcher.dart';
import 'package:flaunze/features/designer/account/presentation/screens/delete_account_screen.dart';
import 'package:flaunze/features/designer/content/presentation/screens/reel_editor_screen.dart';
import 'package:flaunze/features/legal/domain/legal.dart';
import 'package:flaunze/features/legal/presentation/legal_screen.dart';
import 'package:flaunze/features/reporting/data/api_report_repository.dart';
import 'package:flaunze/features/reporting/data/mock_report_repository.dart';
import 'package:flaunze/features/reporting/domain/content_report.dart';
import 'package:flaunze/features/reporting/presentation/block_store.dart';
import 'package:flaunze/features/reporting/presentation/screens/blocked_stores_screen.dart';
import 'package:flaunze/features/user/account/presentation/screens/user_account_settings_screen.dart';
import 'package:flaunze/features/user/account/presentation/screens/user_help_screen.dart';

class _SpyLinkLauncher implements LinkLauncher {
  final List<String> opened = [];

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return true;
  }
}

void main() {
  group('ContentFilter', () {
    test('flags objectionable words and simple leetspeak', () {
      expect(ContentFilter.containsObjectionable('This is shit'), isTrue);
      expect(ContentFilter.containsObjectionable('Total @sshole'), isTrue);
      expect(ContentFilter.containsObjectionable('Total b1tch'), isTrue);
      expect(ContentFilter.containsObjectionable('Buy xxx nudes'), isTrue);
      expect(
        ContentFilter.validate('Bad bitch dress', fieldName: 'Caption'),
        'Caption contains inappropriate language that is not allowed.',
      );
    });

    test('allows normal fashion terminology without false positives', () {
      const cleanCopy = [
        'Bridal lehenga with silk embroidery',
        'Cocktail saree and classic fitted blouse',
        'Assorted festive wear collection',
        'Scunthorpe woollen drape',
      ];
      for (final text in cleanCopy) {
        expect(ContentFilter.containsObjectionable(text), isFalse, reason: text);
        expect(ContentFilter.validate(text), isNull);
      }
    });
  });

  group('Store reporting & block moderation alert', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      BlockedStoresStore.instance.clearMemory();
      Session.signIn(
        MockAccounts.user.user,
        tokens: const AuthTokens(accessToken: 'tok', refreshToken: 'ref'),
      );
    });

    tearDown(Session.signOut);

    test('ApiReportRepository submits store reports to /api/stores/:id/report', () async {
      late String path;
      final api = ApiClient(
        baseUrl: 'https://api.example.com',
        client: MockClient((req) async {
          path = req.url.path;
          return http.Response(
            jsonEncode({
              'report': {
                'id': 'rep-store-1',
                'designerId': 7,
                'postId': 7,
                'contentType': 'store',
                'reason': 'INAPPROPRIATE',
                'status': 'PENDING',
                'createdAt': '2026-12-14T10:00:00.000Z',
              },
            }),
            201,
          );
        }),
      );

      final report = await ApiReportRepository(api).submitReport(
        designerId: '7',
        postId: '7',
        contentType: ReportContentType.store,
        request: const ReportRequest(reason: 'INAPPROPRIATE'),
      );
      expect(path, '/api/stores/7/report');
      expect(report.contentType, ReportContentType.store);
    });

    testWidgets('blocking a store notifies the report repository', (tester) async {
      final repo = MockReportRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => confirmAndBlockDesigner(
                  context,
                  designerId: '9',
                  designerName: 'Sample Studio',
                  reportRepository: repo,
                ),
                child: const Text('Block'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block').last);
      await tester.pumpAndSettle();

      expect(BlockedStoresStore.instance.isBlocked('9'), isTrue);
      expect(repo.submittedReports, hasLength(1));
      expect(repo.submittedReports.single.designerId, '9');
      expect(repo.submittedReports.single.contentType, ReportContentType.store);
    });

    testWidgets('UserAccountSettingsScreen opens Blocked Designers list', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await BlockedStoresStore.instance.block('19', name: 'Aarna Couture');
      });
      appRouter.go('/profile/account');
      await tester.pumpWidget(
        MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(UserAccountSettingsScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Blocked Designers'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Blocked Designers'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(BlockedStoresScreen), findsOneWidget);
      expect(find.text('Aarna Couture'), findsOneWidget);
      await tester.tap(find.text('Unblock'));
      await tester.pumpAndSettle();
      expect(BlockedStoresStore.instance.isBlocked('19'), isFalse);
      expect(find.text('You have not blocked any stores.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('Legal links & production placeholder removal', () {
    tearDown(() {
      ApiConfig.testUseMockDataOverride = null;
      Services.instance = Services.mock();
    });

    testWidgets('LegalScreen opens external privacy and support links', (tester) async {
      final links = _SpyLinkLauncher();
      Services.instance = Services.mock(links: links);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const LegalScreen(doc: LegalDoc.privacy),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('View Online'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Online'));
      await tester.pumpAndSettle();
      expect(links.opened, contains(AppLinks.privacyPolicyUrl));

      await tester.ensureVisible(find.text('Help & Support'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Help & Support'));
      await tester.pumpAndSettle();
      expect(links.opened, contains(AppLinks.supportUrl));

      expect(
        AppLinks.legalUrl(LegalDoc.designerTerms),
        'https://flaunze.com/terms-and-conditions?for=designers',
      );
      expect(
        AppLinks.legalUrl(LegalDoc.designerPrivacy),
        'https://flaunze.com/privacy-policy/?for=designers',
      );
    });

    testWidgets('production mode hides mocked feedback, data export, and music tool', (
      tester,
    ) async {
      ApiConfig.testUseMockDataOverride = false;
      AppFeatures.instance.debugSet(const FeatureFlags(booking: false));
      Services.instance = Services.mock();

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: UserHelpScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Share Your Feedback'), findsNothing);
      expect(
        find.text('Search for help (e.g. designers, coins, account)'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Support Website'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Support Website'), findsOneWidget);
      expect(find.text('Share Your Feedback'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: DeleteAccountScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Download Your Data'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const ReelEditorScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Music'), findsNothing);
      expect(find.text('Cover'), findsOneWidget);
    });
  });
}
