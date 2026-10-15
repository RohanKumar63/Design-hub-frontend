import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/soon_badge.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';

/// Back to the Profile tab (or wherever the page was opened from).
void accountBack(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(AppRoutes.profile);

void accountToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Frame of the user account pages: cream page, back chevron, scrolling
/// content that clears the bottom nav, and optional corner [art] behind it.
class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.children,
    this.art,
    this.onBack,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final List<Widget> children;

  /// Decoration in the top-right corner (a `Positioned`).
  final Widget? art;

  /// Defaults to [accountBack].
  final VoidCallback? onBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.acctBg,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            ?art,
            ListView(
              padding: padding.copyWith(top: 0, bottom: bottom + 24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: const Offset(-12, 0),
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: onBack ?? () => accountBack(context),
                      icon: const AppIcon(
                        AppIcons.chevronLeft,
                        size: 24,
                        color: AppColors.acctGreen,
                      ),
                    ),
                  ),
                ),
                ...children,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Big page title with a grey subtitle.
class AccountTitle extends StatelessWidget {
  const AccountTitle({
    super.key,
    required this.title,
    required this.subtitle,
    this.rightInset = 0,
  });

  final String title;
  final String subtitle;

  /// Space kept free on the right for corner art.
  final double rightInset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: rightInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.heading(
              size: 26,
              weight: FontWeight.w600,
              color: AppColors.acctInk,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppText.body(
              size: 13,
              color: AppColors.acctMuted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class AccountSection extends StatelessWidget {
  const AccountSection(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w600,
              color: AppColors.acctSection,
              height: 1.3,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: AppText.body(size: 11.5, color: AppColors.acctMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rounded tinted square with an icon.
class IconBox extends StatelessWidget {
  const IconBox(
    this.icon, {
    super.key,
    this.size = 40,
    this.iconSize = 21,
    this.background = AppColors.acctTint,
    this.color = AppColors.acctGreen,
  });

  final String icon;
  final double size;
  final double iconSize;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: AppIcon(icon, size: iconSize, color: color),
    );
  }
}

/// Bordered card holding [AccountRow]s with dividers between them.
class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.children,
    this.color = AppColors.acctBg,
    this.border = true,
  });

  final List<Widget> children;
  final Color color;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: border
            ? const BorderSide(color: AppColors.acctLine)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: 10,
                endIndent: 10,
                color: AppColors.acctLine,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Icon · title + subtitle · [trailing] (a chevron by default).
class AccountRow extends StatelessWidget {
  const AccountRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.danger = false,
    this.headingTitle = false,
    this.soon = false,
  });

  /// Feature not built yet: shows a "Soon" tag after the title.
  final bool soon;

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Red styling (Delete Account).
  final bool danger;

  /// Title in the heading font (feature rows).
  final bool headingTitle;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? AppColors.acctDanger : AppColors.acctInk;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          children: [
            IconBox(
              icon,
              background: danger
                  ? AppColors.acctDangerTint
                  : AppColors.acctTint,
              color: danger ? AppColors.acctDanger : AppColors.acctGreen,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: headingTitle
                              ? AppText.heading(
                                  size: 14.5,
                                  weight: FontWeight.w600,
                                  color: ink,
                                )
                              : AppText.body(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: ink,
                                ),
                        ),
                      ),
                      if (soon) ...[
                        const SizedBox(width: 8),
                        const SoonBadge(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.acctMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: danger ? AppColors.acctDanger : AppColors.acctMuted,
                ),
          ],
        ),
      ),
    );
  }
}

/// Green pill switch (40 × 22); dimmed and inert when [onChanged] is null.
class AccountSwitch extends StatelessWidget {
  const AccountSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        behavior: HitTestBehavior.opaque,
        // 44 px tall tap area around the small switch.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 40,
              height: 22,
              padding: const EdgeInsets.all(2.5),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? AppColors.acctGreen : AppColors.acctLine,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tinted note with an info icon.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.green = false});

  final String text;

  /// Green text (location note) instead of grey.
  final bool green;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.acctTint,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.info, size: 22, color: AppColors.acctGreen),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: AppText.body(
                size: 11.5,
                color: green ? AppColors.acctGreen : AppColors.acctMuted,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width dark green button with an optional trailing arrow.
class AccountButton extends StatelessWidget {
  const AccountButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
    this.icon,
    this.arrow = false,
    this.pill = false,
    this.color = AppColors.acctSave,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  /// Leading icon.
  final String? icon;
  final bool arrow;
  final bool pill;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: pill
            ? const StadiumBorder()
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          AppIcon(icon!, size: 19, color: Colors.white),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: AppText.body(
                            size: 13.5,
                            weight: icon != null
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                        if (arrow) ...[
                          const SizedBox(width: 14),
                          const AppIcon(
                            AppIcons.arrowRight,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centered spinner / retry message while a page's data loads.
class AccountLoad extends StatelessWidget {
  const AccountLoad({super.key, this.failed = false, this.onRetry});

  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: failed
            ? TextButton(
                onPressed: onRetry,
                child: Text(
                  'Could not load. Retry',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.acctGreen,
                  ),
                ),
              )
            : const CircularProgressIndicator(color: AppColors.acctGreen),
      ),
    );
  }
}
