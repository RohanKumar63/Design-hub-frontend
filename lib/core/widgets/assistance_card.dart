import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/di/services.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decor.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';
import 'simple_page.dart';

/// "Store Assistance": the store's optional assistant number with a copy
/// button and a Call pill. Shown on the store page and on the customer's
/// booking details.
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

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) showPageToast(context, 'Number copied');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: AppDecor.card(radius: 18),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const AppIcon(
              AppIcons.headset,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Store Assistance',
                  style: AppText.body(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Copy number $phone',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => _copy(context),
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const AppIcon(
                            AppIcons.copy,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label:
                'Call store assistance${storeName == null ? '' : ' at $storeName'}, $phone',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => _call(context),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      AppIcons.phone,
                      size: 15,
                      color: AppColors.onPrimary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Call',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
