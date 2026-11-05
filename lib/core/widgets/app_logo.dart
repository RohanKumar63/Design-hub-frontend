import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_images.dart';

/// The single Flaunze logo: the wordmark artwork (needle "l", thread and
/// globe) with an optional line of text under it.
/// Use [AppLogo.large] on the welcome screen (dark photo, light artwork),
/// [AppLogo.medium] / [AppLogo.compact] on light pages and [AppLogo.inline]
/// in headers (with a subtitle such as "Designer Panel").
class AppLogo extends StatelessWidget {
  const AppLogo._({
    required this.width,
    required this.taglineStyle,
    required this.gap,
    this.asset = AppImages.logoWordmark,
    this.taglineText = tagline,
    this.uppercase = false,
    this.alignStart = false,
  });

  /// Welcome-screen version (dark photo background).
  factory AppLogo.large() => AppLogo._(
    width: 240,
    gap: 6,
    asset: AppImages.logoWordmarkLight,
    uppercase: true,
    taglineStyle: AppText.body(
      size: 14,
      weight: FontWeight.w500,
      color: AppColors.logoInner,
    ),
  );

  /// Header version (light background).
  factory AppLogo.compact() => AppLogo._(
    width: 140,
    gap: 2,
    taglineStyle: AppText.body(size: 10, color: AppColors.textSecondary),
  );

  /// Mid-size version used on the password-recovery and designer sign-in
  /// screens.
  factory AppLogo.medium() => AppLogo._(
    width: 170,
    gap: 4,
    taglineStyle: AppText.body(size: 10, color: AppColors.textSecondary),
  );

  /// Header version: small wordmark with [subtitle] under it, left-aligned
  /// (home: "Designer Marketplace", designer pages: "Designer Panel").
  /// [centered] centres the subtitle under the wordmark instead.
  factory AppLogo.inline({String subtitle = tagline, bool centered = false}) =>
      AppLogo._(
        width: 92,
        gap: 1,
        alignStart: !centered,
        taglineText: subtitle,
        taglineStyle: AppText.body(
          size: 10,
          color: AppColors.textSecondary,
          height: 12 / 10,
        ),
      );

  /// Wordmark width; the height follows the artwork's shape.
  final double width;
  final String asset;
  final TextStyle taglineStyle;
  final double gap;
  final String taglineText;
  final bool uppercase;
  final bool alignStart;

  static const String name = 'Flaunze';
  static const String tagline = 'Discover. Connect. Design.';

  /// Width / height of the wordmark artwork.
  static const double aspectRatio = 817 / 399;

  @override
  Widget build(BuildContext context) {
    // The logo is artwork: it follows the system text size only a little,
    // so headers keep room for their buttons.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Semantics(
        label: name,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: alignStart
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                asset,
                width: width,
                height: width / aspectRatio,
                fit: BoxFit.contain,
              ),
            ),
            if (taglineText.isNotEmpty) ...[
              SizedBox(height: gap),
              Text(
                uppercase ? taglineText.toUpperCase() : taglineText,
                style: taglineStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
