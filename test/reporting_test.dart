import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/mock/mock_accounts.dart';
import 'package:flaunze/core/config/app_features.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/features/designer/support/data/live_support_repository.dart';
import 'package:flaunze/features/reporting/data/api_report_repository.dart';
import 'package:flaunze/features/reporting/data/mock_report_repository.dart';
import 'package:flaunze/features/reporting/domain/content_report.dart';
import 'package:flaunze/features/reporting/presentation/block_store.dart';
import 'package:flaunze/features/reporting/presentation/report_sheet.dart';
import 'package:flaunze/features/reporting/presentation/screens/blocked_stores_screen.dart';
import 'package:flaunze/features/reporting/presentation/screens/my_reports_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

ApiClient _client(
  Future<http.Response> Function(http.Request req) handler,
) => ApiClient(
  baseUrl: 'https://api.example.com',
  client: MockClient(handler),
);

void main() {
  setUp(() {
    Session.signIn(
      MockAccounts.user.user,
      tokens: const AuthTokens(accessToken: 'tok', refreshToken: 'ref'),
    );
  });

  tearDown(Session.signOut);

  group('ApiReportRepository', () {
    test('loads predefined report reasons without auth', () async {
      final api = _client((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/api/stores/report-reasons');
        expect(req.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode({
            'reasons': [
              {'code': 'SPAM', 'label': 'Spam or scam'},
              {'code': 'OTHER', 'label': 'Other'},
            ],
          }),
          200,
        );
      });

      final repo = ApiReportRepository(api);
      final reasons = await repo.loadReasons();
      expect(reasons.map((r) => r.code), ['SPAM', 'OTHER']);
    });

    test('submits post and reel reports to the right endpoints', () async {
      final calls = <(String method, String path, Map<String, dynamic> body)>[];
      final api = _client((req) async {
        final decoded = jsonDecode(req.body) as Map<String, dynamic>;
        calls.add((req.method, req.url.path, decoded));
        return http.Response(
          jsonEncode({
            'message': 'Report submitted. Our team will review it shortly.',
            'report': {
              'id': 'rep-1',
              'postId': 14,
              'designerId': 3,
              'contentType': req.url.path.contains('/reels/') ? 'reel' : 'post',
              'reason': decoded['reason'],
              'details': decoded['details'],
              'status': 'PENDING',
              'createdAt': '2026-11-27T10:30:00.000Z',
            },
          }),
          201,
        );
      });

      final repo = ApiReportRepository(api);
      final postReport = await repo.submitReport(
        designerId: '3',
        postId: '14',
        contentType: ReportContentType.post,
        request: const ReportRequest(reason: 'SPAM'),
      );
      expect(postReport.contentType, ReportContentType.post);
      expect(calls.last.$2, '/api/stores/3/posts/14/report');
      expect(calls.last.$3.containsKey('details'), isFalse);

      final reelReport = await repo.submitReport(
        designerId: '3',
        postId: '55',
        contentType: ReportContentType.reel,
        request: const ReportRequest(reason: 'OTHER', details: '  Copied work  '),
      );
      expect(reelReport.contentType, ReportContentType.reel);
      expect(calls.last.$2, '/api/stores/3/reels/55/report');
      expect(calls.last.$3['details'], 'Copied work');
    });

    test('maps 400, 403, 404, 409 responses cleanly', () async {
      for (final (code, expected) in [
        (400, 'Please provide details when selecting Other.'),
        (403, 'A verified customer account is required to report content.'),
        (404, 'Content no longer available.'),
        (409, 'You have already reported this reel.'),
      ]) {
        final api = _client(
          (_) async => http.Response(jsonEncode({'message': 'server msg'}), code),
        );
        final repo = ApiReportRepository(api);
        await expectLater(
          () => repo.submitReport(
            designerId: '3',
            postId: '14',
            contentType: ReportContentType.reel,
            request: const ReportRequest(reason: 'OTHER'),
          ),
          throwsA(
            isA<ReportException>()
                .having((e) => e.status, 'status', code)
                .having((e) => e.message, 'message', expected),
          ),
        );
      }
    });

    test('loads submitted reports from GET /api/me/reports', () async {
      final api = _client((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/api/me/reports');
        return http.Response(
          jsonEncode({
            'reports': [
              {
                'id': 'r1',
                'postId': 14,
                'designerId': 3,
                'contentType': 'reel',
                'reason': 'COPYRIGHT',
                'status': 'PENDING',
                'createdAt': '2026-11-27T10:30:00.000Z',
                'designerName': 'Aarna Couture',
              },
            ],
          }),
          200,
        );
      });

      final reports = await ApiReportRepository(api).loadMyReports();
      expect(reports, hasLength(1));
      expect(reports.single.contentType, ReportContentType.reel);
      expect(reports.single.designerName, 'Aarna Couture');
    });
  });

  group('Report sheet & MyReportsScreen', () {
    testWidgets('validates OTHER details, submits, and handles 409 duplicate', (
      tester,
    ) async {
      final repo = MockReportRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => showReportContentSheet(
                    context,
                    designerId: '3',
                    postId: '14',
                    contentType: ReportContentType.post,
                    repository: repo,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Selecting Other requires non-empty details.
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please provide details when selecting Other.'),
        findsOneWidget,
      );
      expect(repo.submittedReports, isEmpty);

      // Fill details and submit -> 201 snackbar.
      await tester.enterText(find.byType(TextField), 'Misleading photos');
      await tester.pump();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(
        find.text('Report submitted. Thank you for keeping our community safe.'),
        findsOneWidget,
      );
      expect(repo.submittedReports, hasLength(1));

      // Re-opening for same post -> 409 duplicate snackbar.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam or scam'));
      await tester.pump();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(
        find.text('You have already reported this post.'),
        findsOneWidget,
      );
    });

    testWidgets('MyReportsScreen lists submitted reports', (tester) async {
      final repo = MockReportRepository(
        initial: [
          SubmittedReport(
            id: 'r-1',
            designerId: '3',
            postId: '14',
            contentType: ReportContentType.reel,
            reason: 'INAPPROPRIATE',
            details: 'Offensive clip',
            status: 'PENDING',
            createdAt: DateTime.now(),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: MyReportsScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Submitted Reports'), findsOneWidget);
      expect(find.text('Inappropriate or offensive content'), findsOneWidget);
      expect(find.text('Offensive clip'), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
    });
  });

  group('BlockedStoresStore, BlockedStoresScreen & LiveSupportRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      BlockedStoresStore.instance.clearMemory();
    });

    testWidgets('blocks and unblocks stores via BlockedStoresScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await BlockedStoresStore.instance.block('19', name: 'Aarna Couture');
      });
      expect(BlockedStoresStore.instance.isBlocked('19'), isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const BlockedStoresScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aarna Couture'), findsOneWidget);
      await tester.tap(find.text('Unblock'));
      await tester.pumpAndSettle();

      expect(BlockedStoresStore.instance.isBlocked('19'), isFalse);
      expect(find.text('You have not blocked any stores.'), findsOneWidget);
    });

    test('LiveSupportRepository uses real contact and hides booking when off', () async {
      AppFeatures.instance.debugSet(const FeatureFlags(booking: false));
      const repo = LiveSupportRepository();
      final content = await repo.loadSupportContent();
      expect(content.email, 'help@flaunze.com');
      expect(content.phone, '+91-9818645382');
      expect(content.topics.any((t) => t.id == 'bookings'), isFalse);
    });
  });
}
