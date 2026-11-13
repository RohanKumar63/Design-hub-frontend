import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/assistance_card.dart';
import '../../domain/designer_profile.dart';

/// Store tab body: store information, store assistance (optional number),
/// about the designer, services,
/// portfolio highlights and social links.
class StoreTab extends StatelessWidget {
  const StoreTab({
    super.key,
    required this.profile,
    required this.onViewAll,
    required this.onService,
    required this.onPortfolio,
    required this.onFullProfile,
    required this.onSocial,
  });

  final DesignerProfile profile;

  /// Called with the section title ("Our Services", "Portfolio").
  final ValueChanged<String> onViewAll;
  final ValueChanged<DesignerService> onService;
  final ValueChanged<PortfolioItem> onPortfolio;

  /// "View Full Profile" under About the Designer.
  final ValueChanged<StoreOwner> onFullProfile;

  /// A "Connect with Designer" button.
  final ValueChanged<StoreSocialLink> onSocial;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const _SectionTitle('Store Information'),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _StoreInfo(profile: p),
        ),
        if (p.assistantPhone case final phone?) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AssistanceCard(phone: phone, storeName: p.name),
          ),
        ],
        if (p.owner case final owner?) ...[
          const SizedBox(height: 22),
          _SectionTitle(
            'About the Designer',
            action: 'View Full Profile',
            onViewAll: () => onFullProfile(owner),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _AboutDesigner(owner: owner),
          ),
        ],
        if (p.services.isNotEmpty) ...[
          const SizedBox(height: 22),
          _SectionTitle(
            'Our New Arrivals',
            onViewAll: () => onViewAll('Our New Arrivals'),
          ),
          const SizedBox(height: 10),
          _Strip(
            children: [
              for (final s in p.services)
                _ServiceCard(service: s, onTap: () => onService(s)),
            ],
          ),
        ],
        if (p.portfolio.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionTitle(
            'Collection Highlights',
            onViewAll: () => onViewAll('Collection'),
          ),
          const SizedBox(height: 10),
          _Strip(
            children: [
              for (final item in p.portfolio)
                _PortfolioTile(item: item, onTap: () => onPortfolio(item)),
            ],
          ),
        ],
        if (p.socialLinks.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionTitle('Connect with Designer'),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ConnectRow(links: p.socialLinks, onTap: onSocial),
          ),
        ],
      ],
    );
  }
}

/// Section title with an optional "View All →" link.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.onViewAll, this.action = 'View All'});

  final String title;
  final String action;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final onViewAll = this.onViewAll;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.heading(
                size: 18,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          if (onViewAll != null)
            Semantics(
              button: true,
              label: action == 'View All' ? 'View all $title' : action,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onViewAll,
                behavior: HitTestBehavior.opaque,
                // 48 px tap height.
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Text(
                        action,
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const AppIcon(
                        AppIcons.arrowRight,
                        size: 13,
                        color: AppColors.secondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontally scrolling row that lines up with the page padding.
class _Strip extends StatelessWidget {
  const _Strip({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            child,
          ],
        ],
      ),
    );
  }
}

/// Hours · address · distance, in one warm-tinted card with dividers.
class _StoreInfo extends StatelessWidget {
  const _StoreInfo({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    const divider = Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final hours = _InfoItem(
            icon: AppIcons.clock,
            title: p.isOpenToday ? 'Open Today' : 'Closed Today',
            detail: p.isOpenToday
                ? Formatters.hoursRange(p.opensAt!, p.closesAt!)
                : null,
          );
          final address = _InfoItem(
            icon: AppIcons.mapPin,
            title: 'Address',
            detail: p.address,
          );
          final distance = _InfoItem(
            icon: AppIcons.car,
            title: Formatters.distance(p.distanceKm),
            detail: Formatters.driveTime(p.driveMinutes),
          );
          if (box.maxWidth < 300 * textGrowth(context)) {
            const line = Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, thickness: 1, color: AppColors.border),
            );
            return Column(children: [hours, line, address, line, distance]);
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: hours),
                divider,
                Expanded(flex: 13, child: address),
                divider,
                Expanded(flex: 10, child: distance),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.title, this.detail});

  final String icon;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 19, color: AppColors.textPrimary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.body(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 15 / 11.5,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  detail!,
                  style: AppText.body(
                    size: 10.5,
                    color: AppColors.textSecondary,
                    height: 14 / 10.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Collection card: a big photo, then name, price and delivery. About
/// 2¼ fit the screen, so the cut-off last one shows the row scrolls.
class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onTap});

  final DesignerService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = service;
    final width = (MediaQuery.sizeOf(context).width * 0.44).clamp(160.0, 210.0);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(
                s.imageUrl,
                width: width,
                height: width * 0.9,
                fit: BoxFit.cover,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Short form ("₹15K – ₹25K") so it fits the card.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Formatters.priceRange(
                          s.price,
                          s.priceMax,
                          compact: true,
                        ),
                        style: AppText.body(
                          size: 16,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const AppIcon(
                          AppIcons.clock,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            Formatters.days(s.turnaroundDays),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Portfolio collection cover: large portrait photo with the collection
/// name on a dark fade. About 2½ fit the screen, so the cut-off last one
/// shows the row scrolls.
class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({required this.item, required this.onTap});

  final PortfolioItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width * 0.38).clamp(130.0, 180.0);
    final height = width * 1.3;
    return Semantics(
      button: true,
      label: item.title,
      excludeSemantics: true,
      child: Material(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(item.imageUrl, fit: BoxFit.cover),
                // Fade so the name stays readable on any photo.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, AppColors.scrimStrong],
                      stops: [0.55, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.onPrimary,
                      height: 1.25,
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

/// "About the Designer": photo, name and role on left; about text,
/// experience and languages on right.
class _AboutDesigner extends StatelessWidget {
  const _AboutDesigner({required this.owner});

  final StoreOwner owner;

  @override
  Widget build(BuildContext context) {
    final o = owner;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: ClipOval(
                    child: AppImage(
                      o.photoUrl,
                      semanticLabel: o.name,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  o.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  o.role,
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    size: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.about,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (o.experienceYears > 0) ...[
                      Expanded(
                        child: _Fact(
                          icon: AppIcons.briefcase,
                          title: 'Experience',
                          value: '${o.experienceYears}+ years',
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (o.languages.isNotEmpty)
                      Expanded(
                        child: _Fact(
                          icon: AppIcons.globe,
                          title: 'Languages',
                          value: o.languages.join(', '),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon + small title + value (Experience, Languages).
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.title, required this.value});

  final String icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 18, color: AppColors.textPrimary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.body(size: 10, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: title == 'Experience'
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Connect with Designer": 3 equal-width outlined buttons in one row.
class _ConnectRow extends StatelessWidget {
  const _ConnectRow({required this.links, required this.onTap});

  final List<StoreSocialLink> links;
  final ValueChanged<StoreSocialLink> onTap;

  @override
  Widget build(BuildContext context) {
    final perRow = links.length == 4 ? 2 : 3;
    final rows = [
      for (var i = 0; i < links.length; i += perRow)
        links.sublist(i, (i + perRow).clamp(0, links.length)),
    ];
    return Column(
      children: [
        for (final (r, row) in rows.indexed) ...[
          if (r > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < perRow; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: i < row.length
                      ? _SocialButton(link: row[i], onTap: onTap)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.link, required this.onTap});

  final StoreSocialLink link;
  final ValueChanged<StoreSocialLink> onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open ${link.network.label}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onTap(link),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppDecor.cardShadows,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SocialMark(network: link.network),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  link.network.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Brand mark for a network, as on the designer's Edit Profile: Other =
/// globe, Website = link icon.
class _SocialMark extends StatelessWidget {
  const _SocialMark({required this.network});

  final SocialNetworkKind network;

  @override
  Widget build(BuildContext context) {
    final brand = switch (network) {
      SocialNetworkKind.youtube => AppIcons.socialYoutube,
      SocialNetworkKind.facebook => AppIcons.socialFacebook,
      SocialNetworkKind.pinterest => AppIcons.socialPinterest,
      SocialNetworkKind.other => AppIcons.socialWebsite,
      SocialNetworkKind.website => null,
    };
    if (brand == null) {
      return const AppIcon(
        AppIcons.link,
        size: 18,
        color: AppColors.textPrimary,
      );
    }
    return SvgPicture.asset(brand, width: 18, height: 18);
  }
}

/// Bottom sheet behind "View Full Profile": the whole about text, skills
/// and specialities.
Future<void> showDesignerAbout(BuildContext context, StoreOwner owner) {
  final o = owner;
  Widget chips(String title, List<String> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 18),
      Text(
        title,
        style: AppText.body(
          size: 13,
          weight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                item,
                style: AppText.body(size: 12, color: AppColors.textPrimary),
              ),
            ),
        ],
      ),
    ],
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              ClipOval(
                child: AppImage(
                  o.photoUrl,
                  width: 64,
                  height: 64,
                  semanticLabel: o.name,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.name,
                      style: AppText.heading(
                        size: 20,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      o.role,
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            o.about,
            style: AppText.body(
              size: 13,
              color: AppColors.textBody,
              height: 20 / 13,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (o.experienceYears > 0)
                Expanded(
                  child: _Fact(
                    icon: AppIcons.award,
                    title: 'Experience',
                    value: '${o.experienceYears}+ years',
                  ),
                ),
              if (o.languages.isNotEmpty)
                Expanded(
                  child: _Fact(
                    icon: AppIcons.languages,
                    title: 'Languages',
                    value: o.languages.join(', '),
                  ),
                ),
            ],
          ),
          if (o.specializations.isNotEmpty)
            chips('Specializations', o.specializations),
          if (o.skills.isNotEmpty) chips('Skills', o.skills),
        ],
      ),
    ),
  );
}
