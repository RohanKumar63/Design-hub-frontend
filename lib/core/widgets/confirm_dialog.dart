import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Yes/no dialog. Returns true when the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Not now',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: AppText.heading(
          size: 20,
          weight: FontWeight.w700,
          color: AppColors.pine,
        ),
      ),
      content: Text(
        message,
        style: AppText.body(size: 13, color: AppColors.slate, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            cancelLabel,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w600,
              color: AppColors.slate,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            confirmLabel,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w600,
              color: destructive ? AppColors.danger : AppColors.pine,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
