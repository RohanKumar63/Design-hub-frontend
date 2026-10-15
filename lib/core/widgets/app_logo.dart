import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_images.dart';

/// The single DesignHub logo: gold "D" emblem + wordmark + tagline.
/// Use [AppLogo.large] on the welcome screen and [AppLogo.compact] in headers;
/// [AppLogo.inline] is the one-row version (emblem left of the wordmark).
class AppLogo extends StatelessWidget {
  const AppLogo._({
    required this.emblemSize,
    required this.titleStyle,
    required this.taglineStyle,
    required this.gap,
    this.horizontal = false,
    this.emblemWidth,
    this.taglineText = tagline,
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
    taglineStyle: AppText.body(size: 10, color: AppColors.mutedSage),
  );

  /// Mid-size version used on the password-recovery screens.
  factory AppLogo.medium() => AppLogo._(
    emblemSize: 52,
    gap: 4,
    titleStyle: AppText.heading(size: 25, color: AppColors.forestDeep),
    taglineStyle: AppText.body(size: 10, color: AppColors.mutedSage),
  );

  /// One-row header version (user search screen, designer pages).
  /// [subtitle] replaces the tagline (designer dashboard: "Designer Panel").
  factory AppLogo.inline({String subtitle = tagline}) => AppLogo._(
    taglineText: subtitle,
    emblemSize: 34,
    emblemWidth: 38,
    gap: 6,
    horizontal: true,
    titleStyle: AppText.heading(
      size: 19,
      weight: FontWeight.w600,
      color: AppColors.greenInk,
      height: 22 / 19,
    ),
    taglineStyle: AppText.body(
      size: 10,
      color: AppColors.ironside,
      height: 10 / 8,
    ),
  );

  final double emblemSize;
  final double? emblemWidth;
  final bool horizontal;
  final TextStyle titleStyle;
  final TextStyle taglineStyle;
  final double gap;

  /// Line under the wordmark in the one-row layout.
  final String taglineText;

  static const String emblemAsset = AppImages.logoEmblem;
  static const String name = 'DesignHub';
  static const String tagline = 'Discover. Connect. Design.';

  @override
  Widget build(BuildContext context) {
    // The logo is artwork: it follows the system text size only a little,
    // so headers keep room for their buttons.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    if (horizontal) {
      return Semantics(
        label: name,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              emblemAsset,
              width: emblemWidth ?? emblemSize,
              height: emblemSize,
            ),
            SizedBox(width: gap),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: titleStyle),
                const SizedBox(height: 1),
                Text(taglineText, style: taglineStyle),
              ],
            ),
          ],
        ),
      );
    }
    return Semantics(
      label: name,
      child: Column(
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
