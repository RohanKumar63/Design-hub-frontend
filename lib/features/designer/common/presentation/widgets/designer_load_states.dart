import 'package:flutter/material.dart';

import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../../../app/theme/app_colors.dart';

/// Centered spinner for designer pages while data loads.
class DesignerLoading extends StatelessWidget {
  const DesignerLoading({super.key, this.color = AppColors.panelTeal});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(child: CircularProgressIndicator(color: color)),
    );
  }
}

/// Message with an optional action ("Retry"), used for error and empty states.
class DesignerMessage extends StatelessWidget {
  const DesignerMessage({
    super.key,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.color = AppColors.panelTeal,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Same look as the customer side's empty / error states.
    final retry = actionLabel == 'Retry';
    return EmptyState(
      icon: retry ? AppIcons.circleAlert : AppIcons.inbox,
      message: text,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// Bottom padding so the last item clears the floating designer nav bar.
double designerNavClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 96;

/// Placeholder for actions whose screen is not designed yet.
void showDesignerComingSoon(BuildContext context, String what) {
  // TODO(confirm): wire to the real flow once its screen exists.
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what is coming soon')));
}
