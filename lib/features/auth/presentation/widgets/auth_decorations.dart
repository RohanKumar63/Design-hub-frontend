import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_images.dart';

/// Gold/green wave artwork pinned to the bottom of auth screens.
/// Shows the lower part of the image at full width, [height] tall.
/// A negative [bottom] lets the artwork bleed below the screen edge.
class AuthWaveFooter extends StatelessWidget {
  const AuthWaveFooter({super.key, required this.height, this.bottom = 0});

  /// Smallest strip shown; on wider screens it grows so the whole flower
  /// and wave show (see [_artHeightPerWidth]).
  final double height;
  final double bottom;

  /// The artwork fills the lowest 42 % of `auth_wave.png` (from row ~830
  /// of 1442, image 1091 wide): its height per pixel of screen width.
  static const double _artHeightPerWidth = (1442 - 830) / 1091;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    // Sits flush at the screen bottom so there is no gap on iOS, while
    // extending the height by the navigation bar so the leaf/flower artwork
    // is never hidden under it.
    final navBar = MediaQuery.paddingOf(context).bottom;
    if (width <= 600) {
      return Positioned(
        left: 0,
        right: 0,
        bottom: bottom,
        height: math.max(height, width * _artHeightPerWidth) + navBar,
        child: IgnorePointer(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Image.asset(
                AppImages.authWave,
                width: double.infinity,
                fit: BoxFit.fitWidth,
              ),
            ),
          ),
        ),
      );
    }

    // On tablets, allow the full leaf height up to 44% of screen height and
    // fade the top edge so there is never a hard horizontal cut line.
    final waveHeight = math.max(
      height,
      math.min(width * _artHeightPerWidth, size.height * 0.44),
    );
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      height: waveHeight + navBar,
      child: IgnorePointer(
        child: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.14],
            colors: [Colors.transparent, Colors.white],
          ).createShader(bounds),
          blendMode: BlendMode.dstIn,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Image.asset(
                AppImages.authWave,
                width: double.infinity,
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botanical line-art leaf, placed and rotated as in the Figma frame.
///
/// [cx]/[cy] are the artwork centre in the 402 px wide design frame. When
/// [anchorRight] is true [cx] is measured from the right edge, so the leaf
/// stays in the corner on wider screens.
class LeafDecoration extends StatelessWidget {
  const LeafDecoration({
    super.key,
    required this.asset,
    required this.cx,
    required this.cy,
    required this.width,
    required this.height,
    required this.angleDeg,
    this.anchorRight = true,
  });

  static const double _designWidth = 402;

  final String asset;
  final double cx;
  final double cy;
  final double width;
  final double height;
  final double angleDeg;
  final bool anchorRight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final x = anchorRight ? screenW - (_designWidth - cx) : cx;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: x - width / 2,
              top: cy - height / 2,
              width: width,
              height: height,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: angleDeg * math.pi / 180,
                  child: SvgPicture.asset(asset, fit: BoxFit.fill),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
