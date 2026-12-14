import 'package:flutter/material.dart';

import '../../../../app/di/services.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/simple_page.dart';
import '../../domain/content_report.dart';

/// Customer: reports submitted against posts and reels (`GET /api/me/reports`),
/// opened from Account Settings → Data & Privacy → Submitted Reports.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final ReportRepository? repository;

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  ReportRepository get _repo => widget.repository ?? Services.instance.reports;
  late Future<List<SubmittedReport>> _reports = _load();

  Future<List<SubmittedReport>> _load() => _repo.loadMyReports()..ignore();

  void _retry() => setState(() => _reports = _load());

  static String _reasonLabel(String code) {
    for (final r in defaultReportReasons) {
      if (r.code == code) return r.label;
    }
    return code;
  }

  static String _statusLabel(String raw) {
    final s = raw.trim().toUpperCase();
    return switch (s) {
      'PENDING' => 'Pending review',
      'REVIEWED' || 'IN_REVIEW' || 'UNDER_REVIEW' => 'Under review',
      'RESOLVED' || 'ACTION_TAKEN' => 'Resolved',
      'DISMISSED' || 'REJECTED' => 'Reviewed',
      _ => raw.isEmpty ? 'Pending review' : raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Submitted Reports',
      subtitle: 'Posts and reels you have reported for our moderation team.',
      children: [
        AsyncView<List<SubmittedReport>>(
          future: _reports,
          onRetry: _retry,
          isEmpty: (list) => list.isEmpty,
          emptyIcon: AppIcons.flag,
          emptyMessage: 'You have not submitted any reports.',
          errorMessage: 'Could not load your reports.',
          builder: (context, items) => Column(
            children: [
              for (final report in items)
                PageCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: AppIcon(
                              switch (report.contentType) {
                                ReportContentType.reel => AppIcons.circlePlay,
                                ReportContentType.post => AppIcons.image,
                                ReportContentType.store => AppIcons.store,
                              },
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _reasonLabel(report.reason),
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    switch (report.contentType) {
                                      ReportContentType.reel => 'Reel',
                                      ReportContentType.post => 'Post',
                                      ReportContentType.store => 'Store',
                                    },
                                    if (report.designerName != null &&
                                        report.designerName!.isNotEmpty)
                                      report.designerName!,
                                    Formatters.timeAgo(report.createdAt),
                                  ].join(' · '),
                                  style: AppText.body(
                                    size: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _statusLabel(report.status),
                              style: AppText.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (report.details != null &&
                          report.details!.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          report.details!.trim(),
                          style: AppText.body(
                            size: 12.5,
                            color: AppColors.textBody,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
