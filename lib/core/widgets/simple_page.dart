import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';
import 'responsive.dart';
import 'state_views.dart';

/// Frame shared by the smaller pages of both sides (gift cards, login
/// activity, analytics, messages, store location…): cream page, Back, a
/// Playfair title with a grey subtitle, scrolling [children] and an optional
/// pinned [bottom] button. [inDesignerShell] keeps the content clear of the
/// designer bottom bar.
class SimplePage extends StatelessWidget {
  const SimplePage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.bottom,
    this.inDesignerShell = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Defaults to popping, else nothing.
  final VoidCallback? onBack;

  /// Shown on the right of the Back row (e.g. an action icon).
  final Widget? trailing;

  /// Pinned under the scrolling content (e.g. Save).
  final Widget? bottom;
  final bool inDesignerShell;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    // Inside the designer shell the bottom bar is already part of `inset`
    // (its Scaffold uses `extendBody`), so the gaps are the same as on a
    // page without the bar. [inDesignerShell] stays for clarity.
    final inset = MediaQuery.paddingOf(context).bottom;
    final clear = inset + 24;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed:
                        onBack ??
                        () {
                          if (context.canPop()) context.pop();
                        },
                    icon: const AppIcon(
                      AppIcons.chevronLeft,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  ?trailing,
                ],
              ),
            ),
            Expanded(
              child: ResponsiveCenter(
                maxWidth: 840,
                child: ListView(
                  padding: padding.copyWith(
                    top: 0,
                    bottom: bottom == null ? clear : 16,
                  ),
                  children: [
                    PageTitle(title: title, subtitle: subtitle),
                    const SizedBox(height: 20),
                    ...children,
                  ],
                ),
              ),
            ),
            if (bottom != null)
              ResponsiveCenter(
                maxWidth: 840,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, inset + 12),
                  child: bottom,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Big Playfair title with an optional grey subtitle.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.heading(
            size: 26,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 1.25,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: AppText.body(
              size: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Section heading inside a page, with an optional action on the right.
class PageSection extends StatelessWidget {
  const PageSection(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.heading(
                size: 18,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// White rounded card with the standard border.
class PageCard extends StatelessWidget {
  const PageCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.card,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    // A Material (not a coloured box) so list tiles and ink splashes on the
    // card show.
    return Padding(
      padding: margin,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Tiles in rows of [columns]; each row is as tall as its tallest tile, so
/// large text never overflows.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children, this.columns = 2});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final row = children.sublist(i, (i + columns).clamp(0, children.length));
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) const SizedBox(width: 10),
                  Expanded(
                    child: j < row.length ? row[j] : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// Number tile: big value, label under it, optional icon and change line.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.note,
  });

  final String label;
  final String value;
  final String? icon;

  /// Small line under the label, e.g. "+12% vs last period".
  final String? note;

  @override
  Widget build(BuildContext context) {
    return PageCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: 20, color: AppColors.primary),
            const SizedBox(height: 8),
          ],
          Text(
            value,
            style: AppText.heading(
              size: 22,
              weight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(
              note!,
              style: AppText.body(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.success,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Icon · title / detail · optional trailing, tappable when [onTap] is set.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final String icon;
  final String title;
  final String? detail;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: danger ? AppColors.errorBg : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppIcon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: danger ? AppColors.error : AppColors.textPrimary,
                      ),
                    ),
                    if (detail != null && detail!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail!,
                        style: AppText.body(
                          size: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (onTap != null)
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loads [future] and shows a spinner, an error with Retry, an empty
/// message ([isEmpty]), or [builder] with the data.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
    this.isEmpty,
    this.emptyMessage = 'Nothing here yet.',
    this.emptyIcon = AppIcons.inbox,
    this.errorMessage = 'Could not load this page.',
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;
  final bool Function(T data)? isEmpty;
  final String emptyMessage;
  final String emptyIcon;
  final String errorMessage;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return ErrorState(message: errorMessage, onRetry: onRetry);
        }
        final data = snap.data as T;
        if (isEmpty?.call(data) ?? false) {
          return EmptyState(message: emptyMessage, icon: emptyIcon);
        }
        return builder(context, data);
      },
    );
  }
}

/// Full-width primary button with an optional spinner (pinned actions).
class PageButton extends StatelessWidget {
  const PageButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.outlined = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final String? icon;
  final bool outlined;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = outlined
        ? (danger ? AppColors.error : AppColors.primary)
        : AppColors.onPrimary;
    final child = busy
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    if (outlined) {
      return OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          foregroundColor: fg,
          side: BorderSide(color: fg),
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        backgroundColor: danger ? AppColors.error : AppColors.primary,
      ),
      child: child,
    );
  }
}

/// Floating message at the bottom of the screen.
void showPageToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
