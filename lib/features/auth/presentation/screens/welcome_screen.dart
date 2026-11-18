import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../user/auth/presentation/require_account.dart';

/// Welcome / Get Started screen: dark editorial photo with "Designed Just
/// for You", three promises and the Get Started button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color _cream = Color(0xFFF4EBDD);
  static const Color _gold = Color(0xFFD9B070);
  static const Color _deep = Color(0xFF08170F);

  /// The artwork was drawn on a 898 px wide canvas; the phone frame is 402.
  static const double _artScale = 402 / 898;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height = size.height;

    return Scaffold(
      backgroundColor: _deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppImages.welcomeBackground,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          // Right side falls into shadow.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0x00000000), Color(0x73000000)],
              ),
            ),
          ),
          // Photo fades into deep green for the text block.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.3, 0.5, 0.68, 0.82, 1],
                colors: [
                  Color(0x59000000),
                  Color(0x330A2219),
                  Color(0x730A2219),
                  Color(0xE60A2219),
                  Color(0xFA08170F),
                  _deep,
                ],
              ),
            ),
          ),
          // Gold line leaves, cut from the approved artwork. Sizes follow the
          // 402 px design width; vertical places follow the screen height.
          Positioned(
            right: 0,
            top: height * 0.28,
            child: IgnorePointer(
              child: Image.asset(
                AppImages.welcomeLeafRight,
                width: 160 * _artScale,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: height * 0.7675,
            child: IgnorePointer(
              child: Image.asset(
                AppImages.welcomeLeafLeft,
                width: 138 * _artScale,
              ),
            ),
          ),
          // "Fashion Lives Here" editorial label.
          Positioned(
            left: size.width * 0.813,
            top: height * 0.184,
            child: const _FashionLabel(),
          ),
          SafeArea(
            // Scrolls only when the screen is too short for the content
            // (landscape, very small phones).
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'YOUR PERFECT LOOK',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w300,
                              color: _cream.withValues(alpha: 0.85),
                            ).copyWith(letterSpacing: 3.4),
                          ),
                          const SizedBox(height: 8),
                          const _Headline(),
                          const SizedBox(height: 14),
                          Container(width: 69, height: 1, color: _gold),
                          const SizedBox(height: 16),
                          Text(
                            'From traditional to modern,\n'
                            'find the outfit that matches your story.',
                            textAlign: TextAlign.center,
                            style: AppText.body(
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.92),
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const _Promises(),
                          const SizedBox(height: 24),
                          _GetStartedButton(
                            onTap: () => context.go(AppRoutes.role),
                          ),
                          const SizedBox(height: 18),
                          const _Tagline(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Skip (last, so nothing covers it): look around as a customer
          // without an account.
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: TextButton(
                  onPressed: () => browseAsGuest(context),
                  child: Text(
                    'Skip',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w600,
                      color: _cream,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FashionLabel extends StatelessWidget {
  const _FashionLabel();

  @override
  Widget build(BuildContext context) {
    final style = AppText.heading(size: 17, color: Colors.white, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Fashion', style: style),
        Text('Lives', style: style),
        Text('Here', style: style),
        const SizedBox(height: 7),
        Container(width: 43, height: 1.5, color: WelcomeScreen._gold),
      ],
    );
  }
}

/// "Designed" in cream, "Just for You" fading to gold, both italic serif.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    TextStyle style(Color color) => AppText.heading(
      size: 42,
      color: color,
      height: 1.1,
    ).copyWith(fontStyle: FontStyle.italic);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Designed', style: style(WelcomeScreen._cream)),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              WelcomeScreen._cream,
              Color(0xFFE9C98B),
              Color(0xFFD9A94F),
            ],
            stops: [0.12, 0.45, 0.75],
          ).createShader(bounds),
          child: Text('Just for You', style: style(Colors.white)),
        ),
      ],
    );
  }
}

class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) {
    Widget divider() => Container(
      width: 1,
      height: 48,
      color: WelcomeScreen._gold.withValues(alpha: 0.55),
    );
    return Row(
      children: [
        const Expanded(
          child: _Promise(
            icon: AppIcons.categoryDress,
            label: 'Custom\nDesigns',
          ),
        ),
        divider(),
        const Expanded(
          child: _Promise(
            icon: AppIcons.categoryDiamond,
            label: 'Premium\nQuality',
          ),
        ),
        divider(),
        const Expanded(
          child: _Promise(
            icon: AppIcons.heart,
            label: 'Your Style\nOur Priority',
          ),
        ),
      ],
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 24, color: WelcomeScreen._gold),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.body(
            size: 12,
            color: Colors.white.withValues(alpha: 0.92),
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _GetStartedButton extends StatelessWidget {
  const _GetStartedButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      label: 'Get Started',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 200,
          height: 46,
          decoration: const ShapeDecoration(
            shape: shape,
            gradient: LinearGradient(
              colors: [Color(0xFFE7C78C), Color(0xFFF1DBA8), Color(0xFFD2AC69)],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Get Started',
                  style: AppText.heading(
                    size: 16,
                    weight: FontWeight.w500,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 12),
                AppIcon(
                  AppIcons.arrowRight,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) {
    final line = Container(
      width: 28,
      height: 1,
      color: WelcomeScreen._gold.withValues(alpha: 0.8),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        line,
        const SizedBox(width: 14),
        Flexible(
          child: Text(
            'Because every dress tells a story.',
            style: AppText.heading(
              size: 12,
              color: WelcomeScreen._cream.withValues(alpha: 0.9),
            ).copyWith(fontStyle: FontStyle.italic),
          ),
        ),
        const SizedBox(width: 14),
        line,
      ],
    );
  }
}
