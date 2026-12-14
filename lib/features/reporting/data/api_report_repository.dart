import '../../../core/network/api_client.dart';
import '../../../core/network/api_json.dart';
import '../domain/content_report.dart';

/// Content reporting against the backend API.
class ApiReportRepository implements ReportRepository {
  ApiReportRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ReportReason>> loadReasons() async {
    final json = await _api.get('/api/stores/report-reasons', auth: false);
    final root = ApiMap(
      json is Map<String, dynamic> ? json : const <String, dynamic>{},
    ).unwrap('data');
    final reasons = [
      for (final item in root.list(['reasons']))
        ReportReason.fromJson(item.json),
    ].where((r) => r.code.isNotEmpty && r.label.isNotEmpty).toList();
    return reasons.isEmpty ? defaultReportReasons : reasons;
  }

  @override
  Future<SubmittedReport> submitReport({
    required String designerId,
    required String postId,
    required ReportContentType contentType,
    required ReportRequest request,
  }) async {
    final path = switch (contentType) {
      ReportContentType.reel => '/api/stores/$designerId/reels/$postId/report',
      ReportContentType.post => '/api/stores/$designerId/posts/$postId/report',
      ReportContentType.store => '/api/stores/$designerId/report',
    };
    try {
      final json = await _api.post(path, body: request.toJson());
      final root = ApiMap(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ).unwrap('data');
      final report = root.unwrap('report');
      return _parseReport(
        report,
        fallbackDesignerId: designerId,
        fallbackPostId: postId,
        fallbackType: contentType,
        fallbackReason: request.reason,
        fallbackDetails: request.details,
      );
    } on ApiException catch (e) {
      throw _mapError(e, contentType: contentType, request: request);
    }
  }

  @override
  Future<List<SubmittedReport>> loadMyReports() async {
    try {
      final json = await _api.get('/api/me/reports');
      final items = _extractList(json);
      return [for (final item in items) _parseReport(item)];
    } on ApiException catch (e) {
      throw ReportException(e.message, status: e.status);
    }
  }

  static List<ApiMap> _extractList(Object? json) {
    if (json is List) {
      return [
        for (final e in json)
          if (e is Map<String, dynamic>) ApiMap(e),
      ];
    }
    if (json is! Map<String, dynamic>) return const [];
    final raw = ApiMap(json);
    if (raw.any(['data']) is List) return raw.list(['data']);
    return raw.unwrap('data').list(['reports', 'items']);
  }

  static SubmittedReport _parseReport(
    ApiMap r, {
    String fallbackDesignerId = '',
    String fallbackPostId = '',
    ReportContentType fallbackType = ReportContentType.post,
    String fallbackReason = '',
    String? fallbackDetails,
  }) {
    final typeStr = r.str(['contentType', 'type']).toLowerCase();
    final contentType = switch (typeStr) {
      'reel' => ReportContentType.reel,
      'post' => ReportContentType.post,
      'store' => ReportContentType.store,
      _ => fallbackType,
    };
    final designer = r.unwrap('designer');
    final post = r.unwrap('post');
    return SubmittedReport(
      id: r.str(['id', 'reportId']),
      postId: r.str(['postId'], fallbackPostId),
      designerId: r.str(['designerId'], fallbackDesignerId),
      contentType: contentType,
      reason: r.str(['reason'], fallbackReason),
      details: r.strOrNull(['details']) ?? fallbackDetails,
      status: r.str(['status'], 'PENDING'),
      createdAt: r.date(['createdAt']) ?? DateTime.now(),
      designerName:
          r.strOrNull(['designerName']) ??
          designer.strOrNull(['businessName', 'displayName', 'name']),
      caption: r.strOrNull(['caption']) ?? post.strOrNull(['caption']),
    );
  }

  static ReportException _mapError(
    ApiException e, {
    required ReportContentType contentType,
    required ReportRequest request,
  }) {
    final missingOtherDetails =
        request.reason == 'OTHER' && (request.details?.trim().isEmpty ?? true);
    return switch (e.status) {
      400 => ReportException(
        missingOtherDetails
            ? 'Please provide details when selecting Other.'
            : e.message,
        status: 400,
      ),
      401 => ReportException(e.message, status: 401),
      403 => const ReportException(
        'A verified customer account is required to report content.',
        status: 403,
      ),
      404 => const ReportException(
        'Content no longer available.',
        status: 404,
      ),
      409 => ReportException(
        'You have already reported this ${contentType.label}.',
        status: 409,
      ),
      _ => ReportException(e.message, status: e.status),
    };
  }
}
