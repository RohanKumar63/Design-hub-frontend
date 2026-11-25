import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decor.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// A white raised card (Material [Card] look: soft shadow, no outline),
/// with an optional tap ripple clipped to its corners.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppDecor.radius,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Read out for the whole card when it is tappable.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: shape, child: content);
      if (semanticLabel != null) {
        content = Semantics(
          button: true,
          label: semanticLabel,
          excludeSemantics: true,
          child: content,
        );
      }
    }
    return DecoratedBox(
      decoration: AppDecor.card(radius: radius),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}

/// Small caps label above a group of cards or settings ("ACCOUNT").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Text(
        text.toUpperCase(),
        style: AppText.body(
          size: 11.5,
          weight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// Rows in one rounded card, split by inset dividers (iOS / Material
/// "grouped list" style), e.g. a profile menu or a settings page.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children, this.label});

  final List<Widget> children;

  /// Optional [SectionLabel] above the card.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) SectionLabel(label!),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(indent: 70, endIndent: 16, height: 1),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A settings / menu row: icon in a tinted circle, title, optional
/// subtitle, chevron (or [trailing]).
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  /// Replaces the chevron (a switch, a count, …).
  final Widget? trailing;

  /// Red icon and title (Logout, Delete account).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final fg = destructive ? AppColors.error : AppColors.primary;
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: destructive ? AppColors.errorBg : AppColors.primaryLight,
          shape: BoxShape.circle,
        ),
        child: AppIcon(icon, size: 20, color: fg),
      ),
      title: Text(
        title,
        style: destructive
            ? AppText.body(
                size: 15,
                weight: FontWeight.w600,
                color: AppColors.error,
              )
            : null,
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : const AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.textSecondary,
                )),
    );
  }
}
