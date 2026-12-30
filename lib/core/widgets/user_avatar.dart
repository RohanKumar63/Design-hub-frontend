import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import '../session/session.dart';
import 'app_icon.dart';
import 'app_image.dart';

/// Circular user or store avatar that renders [url] via [AppImage] and falls
/// back to initials (or a user icon) on [AppColors.primaryLight] whenever the
/// URL is missing, expired, or fails to load—never a broken-image tile.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.name = '',
    required this.size,
    this.followSession = false,
    this.sampleFallbackUrl,
    this.fontSize,
    this.iconSize,
    this.semanticLabel,
  });

  final String? url;
  final String name;
  final double size;

  /// When `true`, listens to [Session.changes] and falls back to
  /// [Session.avatarUrl] / [Session.fullName].
  final bool followSession;

  /// Optional sample URL used only when [url] and [Session.avatarUrl] are unset.
  final String? sampleFallbackUrl;

  final double? fontSize;
  final double? iconSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (!followSession) {
      return _build(url, name);
    }
    return ListenableBuilder(
      listenable: Session.changes,
      builder: (context, _) {
        final sessionUrl = Session.avatarUrl;
        final effectiveUrl = (url != null && url!.isNotEmpty)
            ? url
            : (sessionUrl != null && sessionUrl.isNotEmpty)
            ? sessionUrl
            : sampleFallbackUrl;
        final effectiveName = name.isNotEmpty ? name : Session.fullName;
        return _build(effectiveUrl, effectiveName);
      },
    );
  }

  Widget _build(String? effectiveUrl, String effectiveName) {
    final words = effectiveName.trim().split(RegExp(r'\s+'));
    final initials = [
      for (final w in words.take(2))
        if (w.isNotEmpty) w[0].toUpperCase(),
    ].join();
    final label =
        semanticLabel ??
        (effectiveName.trim().isNotEmpty
            ? effectiveName.trim()
            : 'Profile picture');
    final resolvedFontSize = fontSize ?? (size * 0.4).clamp(11.0, 36.0);
    final resolvedIconSize = iconSize ?? (size * 0.48).clamp(14.0, 40.0);

    final placeholder = Container(
      width: size,
      height: size,
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: initials.isEmpty
          ? AppIcon(
              AppIcons.user,
              size: resolvedIconSize,
              color: AppColors.primary,
            )
          : Text(
              initials,
              style: AppText.heading(
                size: resolvedFontSize,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
    );

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: AppImage(
          effectiveUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: label,
          fallback: placeholder,
        ),
      ),
    );
  }
}
