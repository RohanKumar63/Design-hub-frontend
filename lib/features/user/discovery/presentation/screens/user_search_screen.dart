import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/discovery_header.dart';
import '../../../../../core/constants/app_images.dart';

/// Search landing page, opened from the home search bar (Figma 171:593).
class UserSearchScreen extends StatefulWidget {
  const UserSearchScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DiscoveryRepository? repository;

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  DiscoveryRepository get _repository =>
      widget.repository ?? Services.instance.discovery;

  final _query = TextEditingController();
  late Future<SearchSuggestions> _suggestions = _load();

  Future<SearchSuggestions> _load() =>
      _repository.loadSearchSuggestions(city: Session.city);

  void _retry() => setState(() {
    _suggestions = _load();
  });

  @override
  void initState() {
    super.initState();
    Session.changes.addListener(_onSessionChanged);
  }

  // A new city or position changes what is suggested and how far it is.
  void _onSessionChanged() {
    if (mounted && Session.isSignedIn) _retry();
  }

  @override
  void dispose() {
    Session.changes.removeListener(_onSessionChanged);
    _query.dispose();
    super.dispose();
  }

  void _search(String text) {
    final query = text.trim();
    if (query.isEmpty) return;
    _query.text = query;
    context.push(AppRoutes.searchResults, extra: query);
  }

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.springWood,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(bottom: bottomInset + 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoveryHeader(
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.home),
                onCity: () => context.push(AppRoutes.homeLocation),
              ),
              _Hero(controller: _query, onSubmit: _search),
              FutureBuilder<SearchSuggestions>(
                future: _suggestions,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const _LoadingState();
                  }
                  if (snapshot.hasError) return _ErrorState(onRetry: _retry);
                  final data = snapshot.requireData;
                  if (data.isEmpty) return const _EmptyState();
                  return _Suggestions(
                    data: data,
                    onChip: _search,
                    onSeeAll: () => _comingSoon('All designers'),
                    onDesigner: (d) =>
                        context.push(AppRoutes.designerProfile(d.id)),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// City button, heading and search field, with the leaf artwork behind them.
class _Hero extends StatelessWidget {
  const _Hero({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Sits behind the search field so its lower edge stays hidden.
        Positioned(
          right: 0,
          bottom: 16,
          width: 108,
          height: 160,
          child: ExcludeSemantics(
            child: Opacity(
              opacity: 0.85,
              child: Image.asset(AppImages.searchLeaf, fit: BoxFit.cover),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TODO(confirm): open the city picker (PRD 6.3).
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.mapPin,
                      size: 20,
                      color: AppColors.greenInk,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      Session.city,
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.greenInk,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AppIcon(
                      AppIcons.chevronDown,
                      size: 14,
                      color: AppColors.greenInk,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Find Your\nPerfect Designer',
                style: AppText.heading(
                  size: 40,
                  weight: FontWeight.w500,
                  color: AppColors.greenInk,
                  height: 46 / 40,
                ).copyWith(letterSpacing: -0.3),
              ),
              const SizedBox(height: 24),
              _SearchField(controller: controller, onSubmit: onSubmit),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D16352B),
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: [
          AppIcon(AppIcons.search, size: 22, color: AppColors.greenInk),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmit,
              cursorColor: AppColors.greenInk,
              style: AppText.body(size: 14, color: AppColors.heavyMetal),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Search designers, stores, styles...',
                hintMaxLines: 1,
                hintStyle: AppText.body(size: 14, color: AppColors.boulder),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.data,
    required this.onChip,
    required this.onSeeAll,
    required this.onDesigner,
  });

  final SearchSuggestions data;
  final ValueChanged<String> onChip;
  final VoidCallback onSeeAll;
  final ValueChanged<FeaturedDesigner> onDesigner;

  @override
  Widget build(BuildContext context) {
    final titleStyle = AppText.body(
      size: 17,
      weight: FontWeight.w600,
      color: AppColors.heavyMetal,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.popularSearches.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Popular Searches', style: titleStyle),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final term in data.popularSearches)
                      _SearchChip(label: term, onTap: () => onChip(term)),
                  ],
                ),
              ],
            ),
          ),
        if (data.featuredDesigners.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Featured Designers',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: onSeeAll,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        Text(
                          'See All',
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AppColors.rope,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AppIcon(
                          AppIcons.chevronRight,
                          size: 14,
                          color: AppColors.rope,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16, right: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, d) in data.featuredDesigners.indexed) ...[
                  if (i > 0) const SizedBox(width: 13),
                  _FeaturedDesignerCard(
                    designer: d,
                    onTap: () => onDesigner(d),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.cararra,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppText.body(
                size: 14,
                weight: FontWeight.w500,
                color: AppColors.fuscous,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedDesignerCard extends StatelessWidget {
  const _FeaturedDesignerCard({required this.designer, required this.onTap});

  final FeaturedDesigner designer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${designer.name}, ${designer.category}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 114,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AppImage(designer.imageUrl, width: 114, height: 132),
              ),
              const SizedBox(height: 10),
              Text(
                designer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: AppColors.heavyMetal,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                designer.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(size: 13, color: AppColors.ironside),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h, [double r = 12]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xFFE9E2D8),
        borderRadius: BorderRadius.circular(r),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(160, 18),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final w in const <double>[78, 80, 100, 82, 88, 130])
                bar(w, 40, 20),
            ],
          ),
          const SizedBox(height: 32),
          bar(170, 18),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 13),
                bar(90, 132, 14),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(
          'No suggestions in ${Session.city} yet.\nTry searching above.',
          textAlign: TextAlign.center,
          style: AppText.body(size: 14, color: AppColors.taupe, height: 1.4),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Text(
              'Something went wrong.',
              style: AppText.body(size: 14, color: AppColors.taupe),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AppColors.goldBright,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
