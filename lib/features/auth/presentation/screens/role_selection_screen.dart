import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/session/session.dart';
import '../../../../core/session/user_role.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/fit_scroll.dart';
import '../../../../core/widgets/responsive.dart';
import '../widgets/auth_decorations.dart';
import '../widgets/auth_form_widgets.dart';

/// Step 1: choose User or Designer (Figma 62:7).
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole _role = UserRole.user;

  @override
  Widget build(BuildContext context) {
    final tablet = Responsive.isTablet(context);
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 181),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: FitScroll(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      tablet ? 48 : 32,
                      20,
                      24,
                    ),
                    child: ResponsiveCenter(
                      maxWidth: 680,
                      child: Column(
                        children: [
                          const StepLabel('Step 1 of 4', size: 12),
                          const SizedBox(height: 20),
                          Text(
                            'Continue as a\nUser or Designer',
                            textAlign: TextAlign.center,
                            style: AppText.heading(
                              size: 35,
                              weight: FontWeight.w600,
                              color: AppColors.primaryDark,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Choose how you want to be a part of Flaunze',
                            textAlign: TextAlign.center,
                            style: AppText.body(
                              size: 14,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: tablet ? 24 : 16),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _RoleCard(
                                    title: 'User',
                                    description: 'Discover amazing designers and their new arrivals',
                                    image: AppImages.roleUser,
                                    iconAsset: AppIcons.user,
                                    selected: _role == UserRole.user,
                                    onTap: () =>
                                        setState(() => _role = UserRole.user),
                                  ),
                                ),
                                SizedBox(width: tablet ? 20 : 12),
                                Expanded(
                                  child: _RoleCard(
                                    title: 'Designer',
                                    description: 'Showcase your work and grow your business',
                                    image: AppImages.roleDesigner,
                                    iconAsset: AppIcons.store,
                                    selected: _role == UserRole.designer,
                                    onTap: () =>
                                        setState(() => _role = UserRole.designer),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: tablet ? 24 : 16),
                          AppButton(
                            label: 'Continue',
                            iconAsset: AppIcons.arrowRight,
                            height: 52,
                            radius: 26,
                            labelStyle: AppText.body(
                              size: 16,
                              weight: FontWeight.w600,
                              color: AppColors.surface,
                            ),
                            onPressed: () {
                              Session.role = _role;
                              context.go(AppRoutes.loginFor(_role));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.description,
    required this.image,
    required this.iconAsset,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;

  /// Bundled photo shown in the card.
  final String image;
  final String iconAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tablet = Responsive.isTablet(context);
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: selected ? 1 : 0.9,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              tablet ? 10 : 6,
              tablet ? 10 : 6,
              tablet ? 10 : 6,
              tablet ? 28 : 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.authBackground,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: tablet ? 260 : 181,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AppImage(image),
                        ),
                      ),
                      Positioned(
                        bottom: -24,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primaryDark,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.onPrimary,
                                width: 2,
                              ),
                            ),
                            child: AppIcon(
                              iconAsset,
                              size: 20,
                              color: AppColors.surface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  title,
                  style: AppText.heading(
                    size: 26,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    description,
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
