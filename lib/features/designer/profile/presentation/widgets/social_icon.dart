import '../../../../../app/theme/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/constants/app_icons.dart';
import '../../domain/designer_profile.dart';

/// Brand mark and tint colour per social network, shared by the profile page
/// and the edit form.
extension SocialNetworkStyle on SocialNetwork {
  String get iconAsset => switch (this) {
    SocialNetwork.instagram => AppIcons.socialInstagram,
    SocialNetwork.facebook => AppIcons.socialFacebook,
    SocialNetwork.pinterest => AppIcons.socialPinterest,
    SocialNetwork.other => AppIcons.socialWebsite,
  };

  Color get brandColor => switch (this) {
    SocialNetwork.instagram => AppColors.instagram,
    SocialNetwork.facebook => AppColors.facebook,
    SocialNetwork.pinterest => AppColors.pinterest,
    SocialNetwork.other => AppColors.socialOther,
  };
}

/// Round tinted badge with the network's mark.
class SocialBadge extends StatelessWidget {
  const SocialBadge({
    super.key,
    required this.network,
    required this.size,
    required this.iconSize,
    required this.tintAlpha,
  });

  final SocialNetwork network;
  final double size;
  final double iconSize;
  final double tintAlpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: network.brandColor.withValues(alpha: tintAlpha),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: SvgPicture.asset(
          network.iconAsset,
          width: iconSize,
          height: iconSize,
        ),
      ),
    );
  }
}
