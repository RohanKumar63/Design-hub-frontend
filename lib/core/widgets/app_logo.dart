import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// The single DesignHub logo: gold "D" emblem + wordmark + tagline.
/// Use [AppLogo.large] on the welcome screen and [AppLogo.compact] in headers.
class AppLogo extends StatelessWidget {
  const AppLogo._({
    required this.emblemSize,
    required this.titleStyle,
    required this.taglineStyle,
    required this.gap,
    this.horizontal = false,
  });

  /// Welcome-screen version (dark photo background).
  factory AppLogo.large() => AppLogo._(
    emblemSize: 80,
    gap: 4,
    titleStyle: AppText.heading(
      size: 40,
      weight: FontWeight.w500,
      color: const Color(0xFFFAF5EB),
    ),
    taglineStyle: AppText.body(
      size: 15,
      weight: FontWeight.w500,
      color: const Color(0xFFF4F1E6),
    ),
  );

  /// Header version (light background).
  factory AppLogo.compact() => AppLogo._(
    emblemSize: 50,
    gap: 0,
    titleStyle: AppText.heading(size: 20, color: AppColors.forestDeep),
    taglineStyle: AppText.body(size: 9, color: AppColors.mutedSage),
  );

  /// Mid-size version used on the password-recovery screens.
  factory AppLogo.medium() => AppLogo._(
    emblemSize: 52,
    gap: 4,
    titleStyle: AppText.heading(size: 25, color: AppColors.forestDeep),
    taglineStyle: AppText.body(size: 9, color: AppColors.mutedSage),
  );

  /// Horizontal version for header bars (emblem left, words right).
  factory AppLogo.inline() => AppLogo._(
    emblemSize: 38,
    gap: 6,
    horizontal: true,
    titleStyle: AppText.heading(
      size: 19,
      weight: FontWeight.w600,
      color: AppColors.greenInk,
      height: 22 / 19,
    ),
    taglineStyle: AppText.body(size: 8, color: AppColors.mutedSage),
  );

  final double emblemSize;
  final TextStyle titleStyle;
  final TextStyle taglineStyle;
  final double gap;

  /// Emblem left of the words instead of above them (header bars).
  final bool horizontal;

  static const String emblemAsset = 'assets/images/logo_emblem.png';
  static const String name = 'DesignHub';
  static const String tagline = 'Discover. Connect. Design.';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: name,
      child: horizontal
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(emblemAsset, width: emblemSize, height: emblemSize),
                SizedBox(width: gap),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: titleStyle),
                    Text(tagline, style: taglineStyle),
                  ],
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(emblemAsset, width: emblemSize, height: emblemSize),
                SizedBox(height: gap),
                Text(name, style: titleStyle),
                Text(tagline.toUpperCase(), style: taglineStyle),
              ],
            ),
    );
  }
}
