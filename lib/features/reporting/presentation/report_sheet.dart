import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/di/services.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/moderation/content_filter.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/app_messenger.dart';
import '../../user/auth/presentation/require_account.dart';
import '../domain/content_report.dart';

/// Prompts for a login if needed, then opens the report modal for a post or
/// reel (`GET /api/stores/report-reasons` + `POST .../report`).
///
/// Returns `true` when the report was submitted (HTTP 201).
Future<bool> showReportContentSheet(
  BuildContext context, {
  required String designerId,
  required String postId,
  required ReportContentType contentType,
  ReportRepository? repository,
}) async {
  if (!await requireAccount(
    context,
    reason: switch (contentType) {
      ReportContentType.reel => 'report reels',
      ReportContentType.post => 'report posts',
      ReportContentType.store => 'report stores',
    },
  )) {
    return false;
  }
  if (!context.mounted) return false;

  final repo = repository ?? Services.instance.reports;
  final result = await showModalBottomSheet<_ReportOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ReportContentSheet(
      designerId: designerId,
      postId: postId,
      contentType: contentType,
      repository: repo,
    ),
  );
  if (result == null || !context.mounted) return false;

  switch (result) {
    case _ReportSubmitted():
      _showSnack(
        context,
        'Report submitted. Thank you for keeping our community safe.',
        backgroundColor: Colors.green.shade700,
      );
      return true;
    case _ReportConflict(:final message):
      _showSnack(context, message);
      return false;
    case _ReportFailure(:final message):
      _showSnack(context, message, backgroundColor: Colors.red.shade800);
      return false;
    case _ReportUnauthorized():
      if (Session.isSignedIn) Session.signOut();
      _showSnack(
        context,
        'Your session has expired. Please log in again.',
        backgroundColor: Colors.red.shade800,
      );
      if (GoRouter.maybeOf(context) != null) {
        context.go(AppRoutes.login);
      }
      return false;
  }
}

void _showSnack(
  BuildContext context,
  String message, {
  Color? backgroundColor,
}) {
  final messenger =
      ScaffoldMessenger.maybeOf(context) ??
      rootScaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: backgroundColor,
      ),
    );
}

sealed class _ReportOutcome {
  const _ReportOutcome();
}

final class _ReportSubmitted extends _ReportOutcome {
  const _ReportSubmitted();
}

final class _ReportConflict extends _ReportOutcome {
  const _ReportConflict(this.message);
  final String message;
}

final class _ReportFailure extends _ReportOutcome {
  const _ReportFailure(this.message);
  final String message;
}

final class _ReportUnauthorized extends _ReportOutcome {
  const _ReportUnauthorized();
}

class _ReportContentSheet extends StatefulWidget {
  const _ReportContentSheet({
    required this.designerId,
    required this.postId,
    required this.contentType,
    required this.repository,
  });

  final String designerId;
  final String postId;
  final ReportContentType contentType;
  final ReportRepository repository;

  @override
  State<_ReportContentSheet> createState() => _ReportContentSheetState();
}

class _ReportContentSheetState extends State<_ReportContentSheet> {
  final _details = TextEditingController();
  List<ReportReason> _reasons = defaultReportReasons;
  bool _loadingReasons = true;
  String? _selectedCode;
  String? _inlineError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadReasons();
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _loadReasons() async {
    try {
      final fetched = await widget.repository.loadReasons();
      if (!mounted) return;
      setState(() {
        if (fetched.isNotEmpty) _reasons = fetched;
        _loadingReasons = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingReasons = false);
    }
  }

  Future<void> _submit() async {
    final code = _selectedCode;
    if (code == null || _submitting) return;
    final details = _details.text.trim();
    if (code == 'OTHER' && details.isEmpty) {
      setState(
        () => _inlineError = 'Please provide details when selecting Other.',
      );
      return;
    }
    if (details.length > 500) {
      setState(
        () => _inlineError = 'Details must be 500 characters or fewer.',
      );
      return;
    }
    final filterError = ContentFilter.validate(
      details,
      fieldName: 'Report details',
    );
    if (filterError != null) {
      setState(() => _inlineError = filterError);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _inlineError = null;
    });

    try {
      await widget.repository.submitReport(
        designerId: widget.designerId,
        postId: widget.postId,
        contentType: widget.contentType,
        request: ReportRequest(
          reason: code,
          details: details.isEmpty ? null : details,
        ),
      );
      if (mounted) Navigator.of(context).pop(const _ReportSubmitted());
    } on ReportException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        Navigator.of(context).pop(const _ReportUnauthorized());
        return;
      }
      if (e.isConflict) {
        Navigator.of(context).pop(_ReportConflict(e.message));
        return;
      }
      if (e.isForbidden || e.isNotFound) {
        Navigator.of(context).pop(_ReportFailure(e.message));
        return;
      }
      setState(() {
        _inlineError = e.message;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _inlineError = 'Could not send report. Try again.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOther = _selectedCode == 'OTHER';
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Report ${widget.contentType.label}',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Help us keep Flaunze safe. Select why you are reporting this '
              '${widget.contentType.label}.',
              style: AppText.body(
                size: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            if (_loadingReasons)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              RadioGroup<String>(
                groupValue: _selectedCode,
                onChanged: (value) {
                  if (_submitting) return;
                  setState(() {
                    _selectedCode = value;
                    _inlineError = null;
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final reason in _reasons)
                      RadioListTile<String>(
                        value: reason.code,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        activeColor: AppColors.primary,
                        title: Text(
                          reason.label,
                          style: AppText.body(
                            size: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (isOther) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _details,
                  enabled: !_submitting,
                  maxLines: 3,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_inlineError != null) {
                      setState(() => _inlineError = null);
                    }
                  },
                  style: AppText.body(size: 13.5, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Please share details (required for Other)...',
                    errorText: _inlineError,
                    errorMaxLines: 2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ] else if (_inlineError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _inlineError!,
                  style: AppText.body(size: 12.5, color: AppColors.error),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selectedCode == null || _submitting
                      ? null
                      : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: AppColors.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text('Submit Report'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
