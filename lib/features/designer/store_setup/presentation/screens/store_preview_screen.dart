import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/session/session.dart';
import '../../../auth/data/signup_details_store.dart';
import '../../../store_location/domain/store_location.dart';
import '../../data/store_setup_draft_store.dart';
import '../../domain/store_setup_models.dart';
import '../../domain/store_setup_repository.dart';
import '../widgets/store_setup_widgets.dart';

/// DESIGNER section: store setup, step 4 "Store Preview" (Figma 56:153).
/// Everything shown comes from the [draft] built on the previous steps.
class StorePreviewScreen extends StatefulWidget {
  const StorePreviewScreen({
    super.key,
    this.draft = const StoreSetupDraft(),
    this.repository,
  });

  final StoreSetupDraft draft;

  /// `null` = the app-wide one from [Services] (mock or API).
  final StoreSetupRepository? repository;

  @override
  State<StorePreviewScreen> createState() => _StorePreviewScreenState();
}

class _StorePreviewScreenState extends State<StorePreviewScreen> {
  StoreSetupRepository get _repository =>
      widget.repository ?? Services.instance.storeSetup;

  static const _look = StoreSetupLook.preview;
  bool _publishing = false;

  /// Back to step 1 with everything still filled in.
  void _editDetails() {
    while (context.canPop()) {
      context.pop();
    }
  }

  Future<void> _publish() async {
    setState(() => _publishing = true);
    try {
      await _repository.publish(widget.draft);
      unawaited(_saveLocation(StoreSetupDraftStore.location));
      unawaited(SignupDetailsStore.clear(Session.user?.email ?? ''));
      // Published: the saved form is no longer needed.
      unawaited(StoreSetupDraftStore.clear());
      if (!mounted) return;
      context.go(AppRoutes.storeLive);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StoreSetupException
                ? e.message
                : 'Could not publish your store. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  /// The city and pin from Basic Info's "Use my current location", as the
  /// store location (`PUT /api/designer/store/location`). Never blocks
  /// publishing: the designer can set it later in Store Location.
  Future<void> _saveLocation(StoreLocation? found) async {
    if (found == null) return;
    final info = widget.draft.basicInfo;
    final address = info?.studioAddress.trim() ?? '';
    try {
      await Services.instance.storeLocation.save(
        StoreLocation(
          storeName: info?.brandName ?? '',
          addressLine: address.isNotEmpty ? address : found.area,
          area: found.area.isNotEmpty ? found.area : found.city,
          city: found.city,
          pincode: found.pincode,
          latitude: found.latitude,
          longitude: found.longitude,
        ),
      );
    } catch (_) {
      // Set later in My Profile → Store Location.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _look.background,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            children: [
              StoreSetupHeader(
                look: _look,
                subtitle: 'Review your store details before publishing.',
                currentStep: 3,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.storeBasicInfo),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 12,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: _PreviewCard(draft: widget.draft, onEdit: _editDetails),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: StoreSetupFooterButton(
                        label: 'Previous',
                        leadingIcon: AppIcons.arrowLeft,
                        outlined: true,
                        color: _look.ink,
                        fontSize: 15,
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.storeBasicInfo),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StoreSetupFooterButton(
                        label: 'Publish Store',
                        color: _look.ink,
                        fontSize: 15,
                        loading: _publishing,
                        onTap: _publish,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'You can always edit your store details later.',
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 10,
                  weight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.draft, required this.onEdit});

  final StoreSetupDraft draft;
  final VoidCallback onEdit;

  static const _ink = AppColors.primary;

  /// "Samriddhi Designs" → "SD".
  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = draft.portfolio;
    final info = draft.basicInfo;
    final brand = info?.brandName ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Store Preview',
                    style: AppText.heading(
                      size: 20,
                      weight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This is how your store will appear to clients.',
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.surfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(AppIcons.pen, size: 12, color: _ink),
                      const SizedBox(width: 6),
                      Text(
                        'Edit Details',
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 160,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 130,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // No banner in setup: the portfolio is dresses and
                      // designs, and a collection photo is not a banner.
                      // The designer adds one on Edit Profile.
                      const ColoredBox(color: AppColors.primaryLight),
                      ColoredBox(color: _ink.withValues(alpha: 0.35)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 80,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _ink,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.secondaryFill,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 4,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _initials(brand),
                      style: AppText.heading(
                        size: 22,
                        weight: FontWeight.w700,
                        // Light gold on the dark circle.
                        color: AppColors.secondaryFill,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          brand.isEmpty ? 'Your store' : brand,
          style: AppText.heading(
            size: 22,
            weight: FontWeight.w700,
            color: _ink,
          ),
        ),
        if (info != null && info.tagline.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            info.tagline,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w500,
              color: AppColors.secondary,
            ),
          ),
        ],
        if (info != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (info.studioAddress.isNotEmpty)
                _Badge(icon: AppIcons.mapPin, text: info.studioAddress),
              if (info.experience.isNotEmpty)
                _Badge(
                  icon: AppIcons.briefcase,
                  text: '${info.experience} experience',
                ),
              if (info.category.isNotEmpty)
                _Badge(icon: AppIcons.tag, text: info.category),
            ],
          ),
        ],
        const _CardDivider(),
        _SectionHeader(
          title: 'Our New Arrivals',
          showViewAll: draft.services.length > 3,
        ),
        const SizedBox(height: 12),
        if (draft.services.isEmpty)
          const _EmptyText('No new arrivals added yet.')
        else
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: draft.services.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _ServiceCard(service: draft.services[i]),
            ),
          ),
        const _CardDivider(),
        _SectionHeader(
          title: 'Collection Highlights',
          showViewAll: portfolio.length > 3,
        ),
        const SizedBox(height: 12),
        if (portfolio.isEmpty)
          const _EmptyText('No collection images added yet.')
        else
          // One card per category, as on My Portfolio.
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: portfolio.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _PortfolioCard(category: portfolio[i]),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          text,
          style: AppText.body(
            size: 11,
            weight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Divider(height: 1, thickness: 1, color: AppColors.divider),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.showViewAll});

  final String title;
  final bool showViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppText.heading(
            size: 16,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        // TODO(confirm): "View All" opens the public store page once designed.
        if (showViewAll)
          Text(
            'View All',
            style: AppText.body(
              size: 12,
              weight: FontWeight.w600,
              color: AppColors.secondary,
            ),
          ),
      ],
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.body(size: 12, color: AppColors.textSecondary));
}

/// A portfolio category: first image, name and photo count (as on My
/// Portfolio).
class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard({required this.category});

  final PortfolioDraft category;

  @override
  Widget build(BuildContext context) {
    final count = category.images.length;
    return Container(
      width: 120,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 100,
            width: double.infinity,
            child: count == 0
                ? const ColoredBox(color: AppColors.primaryLight)
                : Image.memory(
                    category.images.first.bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.primaryLight),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count ${count == 1 ? 'Photo' : 'Photos'}',
                  style: AppText.body(size: 10, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});

  final ServiceDraft service;

  @override
  Widget build(BuildContext context) {
    final image = service.images.isEmpty ? null : service.images.first;
    return Container(
      width: 120,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 100,
            width: double.infinity,
            child: image == null
                ? const ColoredBox(
                    color: AppColors.primaryLight,
                    child: Center(
                      child: AppIcon(
                        AppIcons.image,
                        size: 24,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : Image.memory(
                    image.bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.primaryLight),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.priceRange(
                    service.priceInr,
                    service.priceMaxInr,
                    compact: true,
                  ),
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const AppIcon(
                      AppIcons.clock,
                      size: 10,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        Formatters.days(service.deliveryDays),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 10,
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
    );
  }
}
