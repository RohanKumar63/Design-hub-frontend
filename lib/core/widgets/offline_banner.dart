import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import '../network/network_status.dart';
import 'app_icon.dart';

/// Small pill under the status bar while the phone is offline, so missing
/// photos are explained. It never blocks taps and slides away once the
/// connection is back (photos then reload by themselves).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final network = NetworkStatus.instance;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        child,
        Positioned(
          top: top + 6,
          left: 0,
          right: 0,
          // Sits above the app's pages, so it needs its own Material (text
          // style, no debug underline).
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: ListenableBuilder(
                listenable: network,
                builder: (context, _) => AnimatedSlide(
                  offset: network.isOnline ? const Offset(0, -2) : Offset.zero,
                  duration: AppAnimations.of(context, AppAnimations.chromeHide),
                  curve: AppAnimations.chromeCurve,
                  child: AnimatedOpacity(
                    opacity: network.isOnline ? 0 : 1,
                    duration: AppAnimations.of(
                      context,
                      AppAnimations.chromeHide,
                    ),
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        label: network.isOnline
                            ? ''
                            : 'You are offline. Photos will load when you '
                                  'reconnect.',
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(color: AppColors.shadow, blurRadius: 8),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon(
                                AppIcons.wifiOff,
                                size: 14,
                                color: AppColors.onPrimary,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  "You're offline. Photos will load when you "
                                  'reconnect.',
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  style: AppText.body(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
