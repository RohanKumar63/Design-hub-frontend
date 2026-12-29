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
/// about the designer, new arrivals, collection highlights and social
/// links. Editorial look: Playfair section titles (some with a short line
/// under them), soft white cards, small-caps labels.
class StoreTab extends StatelessWidget {
  const StoreTab({
    super.key,
    required this.profile,
    required this.onViewAll,
    required this.onService,
    required this.onPortfolio,
    required this.onFullProfile,
    required this.onSocial,
    this.onMap,
  });

  final DesignerProfile profile;

  /// Called with the section title ("Our New Arrivals", "Collection").
  final ValueChanged<String> onViewAll;
  final ValueChanged<DesignerService> onService;
  final ValueChanged<PortfolioItem> onPortfolio;

  /// "View Full Profile" under About the Designer.
  final ValueChanged<StoreOwner> onFullProfile;

  /// A "Connect with Designer" button.
  final ValueChanged<StoreSocialLink> onSocial;

  /// "Map ↗" next to the studio address (directions); `null` hides it.
  final VoidCallback? onMap;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        _SectionTitle(
          'Store Information',
          trailing: p.isVerified ? const _VerifiedPill() : null,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _StoreInfo(profile: p, onMap: onMap),
        ),
        if (p.assistantPhone case final phone?) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AssistanceCard(phone: phone, storeName: p.name),
          ),
        ],
        if (p.owner case final owner?) ...[
          const SizedBox(height: 26),
          _SectionTitle(
            'About the Designer',
            action: 'View Full Profile',
            onViewAll: () => onFullProfile(owner),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _AboutDesigner(owner: owner, verified: p.isVerified),
          ),
        ],
        if (p.services.isNotEmpty) ...[
          const SizedBox(height: 26),
          _SectionTitle(
            'Our New Arrivals',
            subtitle: 'The latest pieces from the studio',
            onViewAll: () => onViewAll('Our New Arrivals'),
          ),
          const SizedBox(height: 12),
          _Strip(
            children: [
              for (final s in p.services)
                _ServiceCard(service: s, onTap: () => onService(s)),
            ],
          ),
        ],
        if (p.portfolio.isNotEmpty) ...[
          const SizedBox(height: 22),
          _SectionTitle(
            'Collection Highlights',
            subtitle: 'Past work, by collection',
            onViewAll: () => onViewAll('Collection'),
          ),
          const SizedBox(height: 12),
          _Strip(
            children: [
              for (final item in p.portfolio)
                _PortfolioTile(item: item, onTap: () => onPortfolio(item)),
            ],
          ),
        ],
        if (p.socialLinks.isNotEmpty) ...[
          const SizedBox(height: 22),
          const _SectionTitle('Connect with Designer'),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ConnectRow(links: p.socialLinks, onTap: onSocial),
          ),
        ],
      ],
    );
  }
}

/// Small caps label above a value ("HOURS", "STUDIO ADDRESS").
TextStyle _capsStyle() => AppText.body(
  size: 10.5,
  weight: FontWeight.w600,
  color: AppColors.textSecondary,
).copyWith(letterSpacing: 0.9);

/// Section title (Playfair) with an optional line under it and, on the
/// right, a "View All →" link or another [trailing] widget.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(
    this.title, {
    this.subtitle,
    this.onViewAll,
    this.action = 'View All',
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final String action;
  final VoidCallback? onViewAll;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final onViewAll = this.onViewAll;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                    height: 1.2,
                  ),
                ),
                if (subtitle case final s?) ...[
                  const SizedBox(height: 2),
                  Text(
                    s,
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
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

/// "● Verified Studio" next to Store Information.
class _VerifiedPill extends StatelessWidget {
  const _VerifiedPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Dot(color: AppColors.success),
          const SizedBox(width: 6),
          Text(
            'Verified Studio',
            style: AppText.body(
              size: 11.5,
              weight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Horizontally scrolling row that lines up with the page padding.
class _Strip extends StatelessWidget {
  const _Strip({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 12),
            child,
          ],
        ],
      ),
    );
  }
}

/// Hours | distance on top, the studio address (with Map) under a line.
class _StoreInfo extends StatelessWidget {
  const _StoreInfo({required this.profile, this.onMap});

  final DesignerProfile profile;
  final VoidCallback? onMap;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    // Hours only when the server sends them: no hours ≠ "Closed Today".
    final hours = p.isOpenToday
        ? _InfoBlock(
            icon: AppIcons.clock,
            label: 'HOURS',
            dot: AppColors.success,
            title: 'Open Today',
            detail: Formatters.hoursRange(p.opensAt!, p.closesAt!),
          )
        : null;
    // No distance for the owner's own store (the server sends none).
    final distance = p.distanceKm > 0
        ? _InfoBlock(
            icon: AppIcons.navigation,
            label: 'DISTANCE',
            title: Formatters.distance(p.distanceKm),
            detail: p.driveMinutes > 0
                ? Formatters.driveTime(p.driveMinutes)
                : null,
          )
        : null;
    if (hours == null && distance == null && p.address.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      decoration: AppDecor.card(radius: 18),
      child: Column(
        children: [
          if (hours != null || distance != null)
            LayoutBuilder(
              builder: (context, box) {
                final only = hours == null
                    ? distance
                    : (distance == null ? hours : null);
                if (only != null) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: only,
                  );
                }
                final left = hours!;
                final right = distance!;
                if (box.maxWidth < 280 * textGrowth(context)) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [left, const SizedBox(height: 14), right],
                    ),
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: left,
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: AppColors.divider,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: right,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          if (p.address.isNotEmpty) ...[
            if (hours != null || distance != null)
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const AppIcon(
                      AppIcons.mapPin,
                      size: 19,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('STUDIO ADDRESS', style: _capsStyle()),
                        const SizedBox(height: 3),
                        Text(
                          p.address,
                          style: AppText.body(
                            size: 13.5,
                            weight: FontWeight.w500,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onMap != null) ...[
                    const SizedBox(width: 8),
                    _MapButton(onTap: onMap!),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Icon + caps label, then a bold line (with an optional status dot) and
/// a detail line.
class _InfoBlock extends StatelessWidget {
  const _InfoBlock({
    required this.icon,
    required this.label,
    required this.title,
    this.detail,
    this.dot,
  });

  final String icon;
  final String label;
  final String title;
  final String? detail;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(child: Text(label, style: _capsStyle())),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (dot != null) ...[_Dot(color: dot!), const SizedBox(width: 7)],
            Flexible(
              child: Text(
                title,
                style: AppText.body(
                  size: 14.5,
                  weight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (detail != null) ...[
          const SizedBox(height: 4),
          Text(
            detail!,
            style: AppText.body(size: 12.5, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Outlined "Map ↗" pill: opens directions to the studio.
class _MapButton extends StatelessWidget {
  const _MapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open the studio in Maps',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Map',
                    style: AppText.body(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const AppIcon(
                    AppIcons.arrowUpRight,
                    size: 13,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// New arrival card: photo with an optional badge, name, price range, a
/// line, then delivery time. About 2¼ fit the screen, so the cut-off last
/// one shows the row scrolls.
class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onTap});

  final DesignerService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = service;
    final width = (MediaQuery.sizeOf(context).width * 0.42).clamp(150.0, 200.0);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          clipBehavior: Clip.antiAlias,
          decoration: AppDecor.card(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    s.imageUrl,
                    width: width,
                    height: width * 0.95,
                    fit: BoxFit.cover,
                  ),
                  if (s.badge case final badge? when badge.isNotEmpty)
                    Positioned(
                      left: 8,
                      top: 8,
                      right: 8,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _PhotoBadge(badge),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 14,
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
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.divider,
                      ),
                    ),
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

/// Small white pill on a photo ("Handloom").
class _PhotoBadge extends StatelessWidget {
  const _PhotoBadge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.body(
          size: 11,
          weight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Collection cover: tall photo, a gold caps line (photo count) and the
/// collection name in white on a dark fade. About 2¼ fit the screen, so
/// the cut-off last one shows the row scrolls.
class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({required this.item, required this.onTap});

  final PortfolioItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width * 0.42).clamp(140.0, 200.0);
    final height = width * 1.25;
    final count = item.photoCount;
    return Semantics(
      button: true,
      label: count > 0 ? '${item.title}, $count photos' : item.title,
      excludeSemantics: true,
      child: Material(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(18),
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
                // Fade so the text stays readable on any photo.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, AppColors.scrimStrong],
                      stops: [0.45, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (count > 0) ...[
                        Text(
                          count == 1 ? '1 PHOTO' : '$count PHOTOS',
                          style: AppText.body(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: AppColors.secondaryLight,
                          ).copyWith(letterSpacing: 0.8),
                        ),
                        const SizedBox(height: 3),
                      ],
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.onPrimary,
                          height: 1.25,
                        ),
                      ),
                    ],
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

/// "About the Designer": photo (with a verified mark) beside name, role
/// and highlights; the about text; then Experience and Languages tiles.
class _AboutDesigner extends StatelessWidget {
  const _AboutDesigner({required this.owner, required this.verified});

  final StoreOwner owner;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final o = owner;
    final facts = [
      if (o.experienceYears > 0)
        _FactTile(
          icon: AppIcons.briefcase,
          title: 'EXPERIENCE',
          value: '${o.experienceYears}+ years',
        ),
      if (o.languages.isNotEmpty)
        _FactTile(
          icon: AppIcons.globe,
          title: 'LANGUAGES',
          value: o.languages.join(', '),
        ),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecor.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.secondaryFill,
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: AppImage(
                          o.photoUrl,
                          semanticLabel: o.name,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    if (verified)
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 2,
                            ),
                          ),
                          child: const AppIcon(
                            AppIcons.award,
                            size: 12,
                            color: AppColors.secondaryLight,
                          ),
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
                      o.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 20,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    if (o.role.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        o.role,
                        style: AppText.body(
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                    if (o.highlights.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _HighlightChip(o.highlights.first),
                          for (final h in o.highlights.skip(1))
                            Text(
                              '• $h',
                              style: AppText.body(
                                size: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (o.about.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              o.about,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 13,
                color: AppColors.textBody,
                height: 1.55,
              ),
            ),
          ],
          if (facts.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, thickness: 1, color: AppColors.divider),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, f) in facts.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: f),
                ],
              ],
            ),
          ],
          if (o.specializations.isNotEmpty || o.skills.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, thickness: 1, color: AppColors.divider),
            ),
            Text(
              'SKILLS & SPECIALIZATIONS',
              style: AppText.body(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in {...o.specializations, ...o.skills})
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Pale green pill with an award mark ("NIFT Alumna").
class _HighlightChip extends StatelessWidget {
  const _HighlightChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(AppIcons.award, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 11.5,
                weight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Experience / Languages: a soft tile with an icon, caps label and value.
class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final String icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          AppIcon(icon, size: 18, color: AppColors.textPrimary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _capsStyle()),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
