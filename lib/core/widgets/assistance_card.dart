import 'package:flutter/material.dart';

import '../../app/di/services.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';
import 'simple_page.dart';

/// "Store Assistance": the store's optional assistant number with a Call
/// button. Shown on the store page and on the customer's booking details.
class AssistanceCard extends StatelessWidget {
  const AssistanceCard({super.key, required this.phone, this.storeName});

  final String phone;
  final String? storeName;

  Future<void> _call(BuildContext context) async {
    final ok = await Services.instance.contacts.call(phone);
    if (!ok && context.mounted) {
      showPageToast(context, 'Could not open the phone app.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
      child: Semantics(
        button: true,
        label:
            'Call store assistance${storeName == null ? '' : ' at $storeName'}, $phone',
        excludeSemantics: true,
        child: InfoRow(
          icon: AppIcons.headset,
          title: 'Store Assistance',
          detail: phone,
          onTap: () => _call(context),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIcons.phone,
                  size: 14,
                  color: AppColors.onPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Call',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
