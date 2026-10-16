import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// Bottom sheet with a single-choice list. Returns the chosen option, or
/// `null` when dismissed.
Future<String?> showOptionPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                title,
                style: AppText.heading(
                  size: 20,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            if (options.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No options available.',
                  style: AppText.body(size: 14, color: AppColors.textSecondary),
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      ListTile(
                        title: Text(
                          option,
                          style: AppText.body(
                            size: 14,
                            weight: option == selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                        trailing: option == selected
                            ? const AppIcon(
                                AppIcons.check,
                                size: 18,
                                color: AppColors.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(option),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
