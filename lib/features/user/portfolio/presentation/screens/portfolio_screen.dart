import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../designer_profile/domain/designer_repository.dart';
import '../../domain/portfolio_models.dart';
import '../../domain/portfolio_repository.dart';

/// Portfolio page (Figma 493:336): the designer's collections in a
/// two-column grid. Tapping one opens its photo gallery.
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({
    super.key,
    required this.designerId,
    this.portfolioRepository,
    this.designerRepository,
  });

  final String designerId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final PortfolioRepository? portfolioRepository;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerRepository? designerRepository;

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  PortfolioRepository get _portfolioRepository =>
      widget.portfolioRepository ?? Services.instance.portfolio;
  DesignerRepository get _designerRepository =>
      widget.designerRepository ?? Services.instance.designers;

  late Future<_Data> _data = _load();

  /// Search box under the top bar; `null` = closed.
  String? _query;

  Future<_Data> _load() async {
    final (profile, collections) = await (
      _designerRepository.loadProfile(widget.designerId),
      _portfolioRepository.loadCollections(widget.designerId),
    ).wait;
    return _Data(designerName: profile.name, collections: collections);
  }

  void _retry() => setState(() {
    _data = _load();
  });

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.designerProfile(widget.designerId));

  List<PortfolioCollection> _matches(_Data data) {
    final q = _query?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return data.collections;
    return [
      for (final c in data.collections)
        if (c.title.toLowerCase().contains(q)) c,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<_Data>(
          future: _data,
          builder: (context, snapshot) {
            final data = snapshot.data;
            return Column(
              children: [
                _TopBar(
                  title: data?.designerName ?? '',
                  onBack: _back,
                  onSearch: () =>
                      setState(() => _query = _query == null ? '' : null),
                ),
                if (_query != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search new arrivals',
                        isDense: true,
                      ),
                    ),
                  )
                else
                  const _Intro(),
                Expanded(
                  child: switch (snapshot.connectionState) {
                    ConnectionState.done when snapshot.hasError => _ErrorState(
                      onRetry: _retry,
                    ),
                    ConnectionState.done when data!.collections.isEmpty =>
                      const _EmptyState(),
                    ConnectionState.done when _matches(data!).isEmpty => Center(
                      child: Text(
                        'No new arrival matches "$_query".',
                        style: AppText.body(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    ConnectionState.done => _Grid(
                      collections: _matches(data!),
                      onOpen: (c) => context.push(
                        AppRoutes.portfolioCollection(widget.designerId, c.id),
                      ),
                    ),
                    _ => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Data {
  const _Data({required this.designerName, required this.collections});

  final String designerName;
  final List<PortfolioCollection> collections;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onBack,
    required this.onSearch,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      child: Row(
        children: [
          _IconButton(
            icon: AppIcons.chevronLeft,
            label: 'Back',
            size: 22,
            onTap: onBack,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.heading(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          _IconButton(
            icon: AppIcons.search,
            label: 'Search',
            size: 21,
            onTap: onSearch,
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.label,
    required this.size,
    required this.onTap,
  });

  final String icon;
  final String label;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 52,
          height: 44,
          child: Center(
            child: AppIcon(icon, size: size, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(45, 8, 45, 12),
      child: Column(
        children: [
          Text(
            'Collection',
            textAlign: TextAlign.center,
            style: AppText.heading(
              size: 28,
              weight: FontWeight.w700,
              color: AppColors.primary,
              height: 36 / 28,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'A curated showcase of our finest designs,\n'
            'crafted for every celebration.',
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 11,
              color: AppColors.textBody,
              height: 15 / 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.collections, required this.onOpen});

  final List<PortfolioCollection> collections;
  final ValueChanged<PortfolioCollection> onOpen;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(19, 0, 19, bottom + 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        // Photo 136 + details 49 on a 178 wide card.
        childAspectRatio: 178 / 185,
      ),
      itemCount: collections.length,
      itemBuilder: (_, i) =>
          _CollectionCard(collection: collections[i], onTap: onOpen),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.onTap});

  final PortfolioCollection collection;
  final ValueChanged<PortfolioCollection> onTap;

  @override
  Widget build(BuildContext context) {
    final c = collection;
    return Semantics(
      button: true,
      label: '${c.title}, ${c.photoCount} photos',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onTap(c),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: AppImage(
                  c.coverUrl,
                  width: double.infinity,
                  semanticLabel: c.title,
                ),
              ),
              SizedBox(
                height: 49,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.heading(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 17 / 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${c.photoCount} Photos',
                              style: AppText.body(
                                size: 11,
                                color: AppColors.textSecondary,
                                height: 13 / 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 31,
                        height: 31,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          AppIcons.chevronRight,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Center(
      child: Text(
        'No collection yet.',
        style: AppText.body(size: 14, color: AppColors.textHint),
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            'Something went wrong.',
            style: AppText.body(size: 14, color: AppColors.textHint),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
