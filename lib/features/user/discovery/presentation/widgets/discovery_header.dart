import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/notification_bell.dart';

/// Discovery header (search + results): back, one-row logo, city, bell.
class DiscoveryHeader extends StatelessWidget {
  const DiscoveryHeader({
    super.key,
    required this.onBack,
    required this.onCity,
    this.padding = const EdgeInsets.only(right: 18),
  });

  final VoidCallback onBack;
  final VoidCallback onCity;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: GestureDetector(
              onTap: onBack,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 36,
                height: 44,
                child: Center(
                  child: AppIcon(
                    AppIcons.arrowLeft,
                    size: 24,
                    color: AppColors.greenInk,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AppLogo.inline(),
            ),
          ),
          const Spacer(),
          // The customer's current city (Session), same as on Home.
          ListenableBuilder(
            listenable: Session.changes,
            builder: (context, _) => Semantics(
              button: true,
              label: 'Change city, ${Session.city}',
              child: GestureDetector(
                onTap: onCity,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.mapPin,
                        size: 18,
                        color: AppColors.greenInk,
                      ),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 66),
                        child: Text(
                          Session.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AppColors.greenInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AppIcon(
                        AppIcons.chevronDown,
                        size: 12,
                        color: AppColors.greenInk,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // TODO(confirm): open notifications once that screen is designed.
          NotificationBell(
            unreadCount: Session.unreadNotifications,
            outlined: false,
            size: 44,
            iconSize: 24,
            iconColor: AppColors.greenInk,
            dotColor: AppColors.cinnabar,
            dotSize: 11,
            dotBorderColor: AppColors.springWood,
          ),
        ],
      ),
    );
  }
}
