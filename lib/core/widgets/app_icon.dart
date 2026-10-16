import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';

/// Single-colour icon from [AppIcons], tinted with [color].
/// Give [size] for a square icon, or [width]/[height] individually.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.asset, {
    super.key,
    double? size,
    double? width,
    double? height,
    this.color = AppColors.primaryDark,
  }) : width = width ?? size ?? 24,
       height = height ?? size ?? 24;

  final String asset;
  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: width,
      height: height,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
