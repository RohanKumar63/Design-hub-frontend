import 'designer_map_screen.dart';
import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';
import '../../../../reporting/presentation/block_store.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/discovery_header.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/search_result_card.dart';

/// Designer list for a search term (Figma 173:788). Opened from the search
/// screen with the query passed as `extra`.
class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({
    super.key,
    required this.query,
    this.filters = const DesignerFilters(),
    this.repository,
  });

  final String query;

  /// Filters already chosen on the search page.
  final DesignerFilters filters;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DiscoveryRepository? repository;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  DiscoveryRepository get _repository =>
      widget.repository ?? Services.instance.discovery;

  late final _query = TextEditingController(text: widget.query);
  var _sort = DesignerSort.nearby;
  late DesignerFilters _filters = widget.filters;
  SearchFilterOptions? _filterOptions;
  late Future<List<DesignerSummary>> _results = _load();

  // `ignore`: a reload started outside a frame (the session changed) can
  // fail before the FutureBuilder is listening; it still shows the error.
  Future<List<DesignerSummary>> _load() => _repository.searchDesigners(
    query: _query.text.trim(),
    city: Session.city,
    sort: _sort,
    filters: _filters,
  )..ignore();

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    try {
      final options = _filterOptions ??= await _repository.loadFilterOptions();
      if (!mounted) return;
      final chosen = await showSearchFilters(
        context,
        current: _filters,
        options: options,
      );
      if (chosen == null || !mounted) return;
      _filters = chosen;
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not load filters. Try again.')),
        );
    }
  }

  void _reload() => setState(() {
    _results = _load();
  });

  void _setSort(DesignerSort sort) {
    if (sort == _sort) return;
    _sort = sort;
    _reload();
  }

  Future<void> _openMap() async {
    List<DesignerSummary> list;
    try {
      list = await _results;
    } catch (_) {
      list = const [];
    }
    if (!mounted) return;
    context.push(
      AppRoutes.searchMap,
      extra: MapViewArgs(designers: list, query: _query.text.trim()),
    );
  }

  @override
  void initState() {
    super.initState();
    Session.changes.addListener(_onSessionChanged);
  }

  // A new city or position changes what is suggested and how far it is.
  void _onSessionChanged() {
    if (mounted && Session.isSignedIn) _reload();
  }

  @override
  void dispose() {
    Session.changes.removeListener(_onSessionChanged);
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(bottom: bottomInset + 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: DiscoveryHeader(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onBack: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.search),
                  onCity: () => showLocationPicker(context),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 10, 9, 0),
                child: _SearchBar(
                  controller: _query,
                  onSubmit: (_) => _reload(),
                  filterCount: _filters.count,
                  onFilters: _openFilters,
                ),
              ),
              _FilterChips(
                sort: _sort,
                onSort: _setSort,
                // Category and price are chosen on the Filters sheet.
                categoryOn: _filters.categoryIds.isNotEmpty,
                priceOn: _filters.hasBudget,
                onCategory: _openFilters,
                onPrice: _openFilters,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: _TitleRow(onMapView: _openMap),
              ),
              FutureBuilder<List<DesignerSummary>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const _LoadingState();
                  }
                  if (snapshot.hasError) return _ErrorState(onRetry: _reload);
                  final rawResults = snapshot.requireData;
                  return ListenableBuilder(
                    listenable: BlockedStoresStore.instance,
                    builder: (context, _) {
                      final blocked = BlockedStoresStore.instance;
                      final results = [
                        for (final d in rawResults)
                          if (!blocked.isBlocked(d.id)) d,
                      ];
                      if (results.isEmpty) {
                        return _EmptyState(
                          query: _query.text.trim(),
                          filtered: !_filters.isEmpty,
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Column(
                          children: [
                            for (final (i, d) in results.indexed) ...[
                              if (i > 0) const SizedBox(height: 10),
                              SearchResultCard(
                                designer: d,
                                onTap: () => context.push(
                                  AppRoutes.designerProfile(d.id),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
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

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onSubmit,
    required this.onFilters,
    this.filterCount = 0,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  final VoidCallback onFilters;
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                AppIcon(AppIcons.search, size: 22, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: onSubmit,
                    cursorColor: AppColors.primary,
                    style: AppText.body(size: 15, color: AppColors.primary),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: 'Search designers, stores, styles...',
                      hintMaxLines: 1,
                      hintStyle: AppText.body(
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                // Clear button only while there is text.
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (context, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : Semantics(
                          button: true,
                          label: 'Clear search',
                          child: GestureDetector(
                            onTap: controller.clear,
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: Center(
                                child: AppIcon(
                                  AppIcons.x,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilterButton(count: filterCount, onTap: onFilters),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.sort,
    required this.onSort,
    required this.onCategory,
    required this.onPrice,
    this.categoryOn = false,
    this.priceOn = false,
  });

  final DesignerSort sort;
  final ValueChanged<DesignerSort> onSort;

  /// A category / price filter is on.
  final bool categoryOn;
  final bool priceOn;
  final VoidCallback onCategory;
  final VoidCallback onPrice;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          _FilterChip(
            icon: AppIcons.mapPin,
            label: 'Nearby',
            selected: sort == DesignerSort.nearby,
            onTap: () => onSort(DesignerSort.nearby),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            icon: AppIcons.star,
            label: 'Rating',
            dropdown: true,
            selected: sort == DesignerSort.rating,
            onTap: () => onSort(DesignerSort.rating),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            icon: AppIcons.tag,
            label: 'Category',
            dropdown: true,
            selected: categoryOn,
            onTap: onCategory,
          ),
          const SizedBox(width: 8),
          _FilterChip(
            icon: AppIcons.indianRupee,
            label: 'Price',
            dropdown: true,
            selected: priceOn,
            onTap: onPrice,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.dropdown = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool dropdown;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.background : AppColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w500,
                  color: fg,
                ),
              ),
              if (dropdown) ...[
                const SizedBox(width: 6),
                AppIcon(AppIcons.chevronDown, size: 12, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.onMapView});

  final VoidCallback onMapView;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Designers near you',
                style: AppText.heading(
                  size: 22,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                  height: 28 / 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Find the best fashion designers in your area',
                style: AppText.body(
                  size: 12,
                  color: AppColors.textSecondary,
                  height: 16 / 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: onMapView,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.imagePlaceholder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.map, size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Map View',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              height: 116,
              decoration: BoxDecoration(
                color: AppColors.imagePlaceholder,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query, this.filtered = false});

  final String query;

  /// Filters are on, so they may be why nothing shows.
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final what = query.isEmpty ? 'designers' : 'results for "$query"';
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(
          filtered
              ? 'No $what match these filters.\nTry changing or resetting them.'
              : 'No $what in ${Session.city}.\nTry another search.',
          textAlign: TextAlign.center,
          style: AppText.body(size: 14, color: AppColors.textHint, height: 1.4),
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
      ),
    );
  }
}
