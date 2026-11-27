import '../../../core/mock/fake_delay.dart';
import '../domain/content_report.dart';

/// In-memory content reporting for mock builds and widget tests.
class MockReportRepository implements ReportRepository {
  MockReportRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
    List<SubmittedReport> initial = const [],
  }) {
    for (final r in initial) {
      _reports.add(r);
      _keys.add('${r.contentType.name}:${r.designerId}:${r.postId}');
    }
  }

  final bool simulateError;
  final bool simulateEmpty;

  final List<SubmittedReport> _reports = [];
  final Set<String> _keys = {};

  List<SubmittedReport> get submittedReports => List.unmodifiable(_reports);

  @override
  Future<List<ReportReason>> loadReasons() async {
    await fakeDelay(150);
    if (simulateError) throw const ReportException('Could not load reasons.');
    return defaultReportReasons;
  }

  @override
  Future<SubmittedReport> submitReport({
    required String designerId,
    required String postId,
    required ReportContentType contentType,
    required ReportRequest request,
  }) async {
    await fakeDelay(250);
    if (simulateError) {
      throw const ReportException('Could not send report. Try again.');
    }
    if (request.reason.trim().isEmpty) {
      throw const ReportException('Please choose a reason.', status: 400);
    }
    final trimmedDetails = request.details?.trim();
    if (request.reason == 'OTHER' &&
        (trimmedDetails == null || trimmedDetails.isEmpty)) {
      throw const ReportException(
        'Please provide details when selecting Other.',
        status: 400,
      );
    }
    final key = '${contentType.name}:$designerId:$postId';
    if (_keys.contains(key)) {
      throw ReportException(
        'You have already reported this ${contentType.label}.',
        status: 409,
      );
    }
    _keys.add(key);
    final report = SubmittedReport(
      id: 'mock-report-${_reports.length + 1}',
      postId: postId,
      designerId: designerId,
      contentType: contentType,
      reason: request.reason,
      details: trimmedDetails,
      status: 'PENDING',
      createdAt: DateTime.now(),
    );
    _reports.add(report);
    return report;
  }

  @override
  Future<List<SubmittedReport>> loadMyReports() async {
    await fakeDelay(200);
    if (simulateError) {
      throw const ReportException('Could not load your reports.');
    }
    if (simulateEmpty) return const [];
    return _reports.reversed.toList(growable: false);
  }
}
