import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Single widget for every content picture (reel thumbnails, designer photos,
/// avatars…). [source] is whatever the data layer provides:
/// - `http(s)://…` → loaded from the network (backend) and cached on disk,
/// - `assets/…`    → bundled file (used by the mock repositories only).
///
/// Screens never decide which one; they just pass `model.imageUrl`.
/// While loading it shows a soft placeholder, and a neutral icon on failure.
class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String? semanticLabel;

  static bool _isNetwork(String s) =>
      s.startsWith('http://') || s.startsWith('https://');

  @override
  Widget build(BuildContext context) {
    final src = source;
    if (src == null || src.isEmpty) return _fallback();
    final image = _isNetwork(src)
        ? CachedNetworkImage(
            imageUrl: src,
            width: width,
            height: height,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 150),
            placeholder: (_, _) => _placeholder(),
            errorWidget: (_, _, _) => _fallback(),
          )
        : Image.asset(
            src,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) => _fallback(),
          );
    return Semantics(image: true, label: semanticLabel, child: image);
  }

  Widget _placeholder() =>
      Container(width: width, height: height, color: const Color(0xFFE9E2D8));

  Widget _fallback() => Container(
    width: width,
    height: height,
    color: const Color(0xFFE9E2D8),
    alignment: Alignment.center,
    child: const Icon(
      Icons.image_not_supported_outlined,
      size: 20,
      color: AppColors.taupe,
    ),
  );
}
