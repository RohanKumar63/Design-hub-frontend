/// Content reporting models and repository contract (`/api/stores/report-reasons`,
/// `/api/stores/:designerId/{posts|reels}/:postId/report`, `/api/me/reports`).
enum ReportContentType {
  post('post'),
  reel('reel'),
  store('store');

  const ReportContentType(this.label);

  final String label;
}

class ReportReason {
  const ReportReason({required this.code, required this.label});

  factory ReportReason.fromJson(Map<String, dynamic> json) => ReportReason(
    code: json['code'] as String? ?? '',
    label: json['label'] as String? ?? '',
  );

  final String code;
  final String label;
}

/// Official fallback list when `GET /api/stores/report-reasons` is offline
/// or unreachable.
const List<ReportReason> defaultReportReasons = [
  ReportReason(code: 'SPAM', label: 'Spam or scam'),
  ReportReason(
    code: 'INAPPROPRIATE',
    label: 'Inappropriate or offensive content',
  ),
  ReportReason(
    code: 'FAKE_OR_MISLEADING',
    label: 'Fake, copied, or misleading design',
  ),
  ReportReason(
    code: 'COPYRIGHT',
    label: 'Copyright or intellectual property violation',
  ),
  ReportReason(code: 'HARASSMENT', label: 'Harassment or hate speech'),
  ReportReason(code: 'OTHER', label: 'Other'),
];

class ReportRequest {
  const ReportRequest({required this.reason, this.details});

  final String reason;
  final String? details;

  Map<String, dynamic> toJson() => {
    'reason': reason,
    if (details != null && details!.trim().isNotEmpty) 'details': details!.trim(),
  };
}

class SubmittedReport {
  const SubmittedReport({
    required this.id,
    required this.postId,
    required this.designerId,
    required this.contentType,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.details,
    this.designerName,
    this.caption,
  });

  final String id;
  final String postId;
  final String designerId;
  final ReportContentType contentType;
  final String reason;
  final String? details;
  final String status;
  final DateTime createdAt;
  final String? designerName;
  final String? caption;
}

class ReportException implements Exception {
  const ReportException(this.message, {this.status});

  final int? status;
  final String message;

  bool get isBadRequest => status == 400;
  bool get isUnauthorized => status == 401;
  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;
  bool get isConflict => status == 409;

  @override
  String toString() => message;
}

abstract interface class ReportRepository {
  Future<List<ReportReason>> loadReasons();

  Future<SubmittedReport> submitReport({
    required String designerId,
    required String postId,
    required ReportContentType contentType,
    required ReportRequest request,
  });

  Future<List<SubmittedReport>> loadMyReports();
}
