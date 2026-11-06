import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/tap_target.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/home_cards.dart';
import '../widgets/search_filter_sheet.dart';
import '../../../wishlist/presentation/wishlist_heart.dart';
import '../../../wishlist/presentation/wishlist_store.dart';
import '../../../notifications/presentation/user_notification_bell.dart';

/// Search, opened from the Home search bar. Results and suggestions follow
/// the text as it is typed; "See all" opens the full results page.
class UserSearchScreen extends StatefulWidget {
  const UserSearchScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DiscoveryRepository? repository;

  /// Designers listed here; "See all" shows the rest.
  static const previewCount = 6;

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  DiscoveryRepository get _repository =>
      widget.repository ?? Services.instance.discovery;

  final _query = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  /// Only the answer to the latest request is shown.
  int _request = 0;

  List<String> _suggestions = const [];

  /// `null` = still loading the first answer.
  List<DesignerSummary>? _results;
  bool _failed = false;

  /// Hidden once a suggestion is picked, back as soon as the text changes.
  bool _showSuggestions = true;

  DesignerFilters _filters = const DesignerFilters();

  /// Loaded the first time the Filters sheet is opened.
  SearchFilterOptions? _filterOptions;

  /// Hearts come from the app-wide wishlist.
  WishlistStore get _wishlist => Services.instance.wishlist;

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  String get _text => _query.text.trim();

  @override
  void initState() {
    super.initState();
    Session.changes.addListener(_onSessionChanged);
    _wishlist.addListener(_onWishlistChanged);
    _wishlist.ensureLoaded().ignore();
    _load();
  }

  // A new city or position changes the results and how far they are.
  void _onSessionChanged() {
    if (mounted && Session.isSignedIn) _load();
  }

  @override
  void dispose() {
    Session.changes.removeListener(_onSessionChanged);
    _wishlist.removeListener(_onWishlistChanged);
    _debounce?.cancel();
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    final query = _text;
    setState(() => _failed = false);
    try {
      final (suggestions, results) = await (
        _repository.loadSearchSuggestions(query: query, city: Session.city),
        _repository.searchDesigners(
          query: query,
          city: Session.city,
          filters: _filters,
        ),
      ).wait;
      if (!mounted || request != _request) return;
      setState(() {
        _suggestions = suggestions;
        _results = results;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _failed = true);
    }
  }

  /// Typing: wait for a pause so each letter is not its own request.
  void _onChanged(String _) {
    setState(() => _showSuggestions = true);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  void _searchNow() {
    _debounce?.cancel();
    _load();
  }

  void _pickSuggestion(String term) {
    _query.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
    _focus.unfocus();
    setState(() => _showSuggestions = false);
    _searchNow();
  }

  void _clear() {
    _query.clear();
    setState(() => _showSuggestions = true);
    _searchNow();
  }

  void _submit(String _) {
    setState(() => _showSuggestions = false);
    _searchNow();
  }

  void _seeAll() => context.push(
    AppRoutes.searchResults,
    extra: SearchRequest(query: _text, filters: _filters),
  );

  Future<void> _openFilters() async {
    _focus.unfocus();
    try {
      final options = _filterOptions ??= await _repository.loadFilterOptions();
      if (!mounted) return;
      final chosen = await showSearchFilters(
        context,
        current: _filters,
        options: options,
      );
      if (chosen == null || !mounted) return;
      setState(() {
        _filters = chosen;
        _showSuggestions = false;
      });
      _searchNow();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not load filters. Try again.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final results = _results;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(
            child: LeafDecoration(
              asset: 'assets/icons/leaf_home.svg',
              cx: 318,
              cy: 108,
              width: 120,
              height: 94,
              angleDeg: 13.49,
            ),
          ),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(
                    onBack: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.home),
                    onCity: () => showLocationPicker(context),
                  ),
                  _SearchRow(
                    controller: _query,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    onSubmit: _submit,
                    onClear: _clear,
                    filterCount: _filters.count,
                    onFilters: _openFilters,
                  ),
                  if (_showSuggestions && _suggestions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _SuggestionList(
                      title: _text.isEmpty ? 'Popular Searches' : null,
                      terms: _suggestions,
                      onTap: _pickSuggestion,
                    ),
                  ],
                  const SizedBox(height: 22),
                  if (_failed)
                    _Message(
                      text: 'Something went wrong.',
                      action: 'Retry',
                      onAction: _searchNow,
                    )
                  else if (results == null)
                    const _LoadingState()
                  else ...[
                    _ResultsTitle(
                      count: results.length,
                      // Nothing more to show when the list is already whole.
                      onSeeAll: results.length > UserSearchScreen.previewCount
                          ? _seeAll
                          : null,
                    ),
                    const SizedBox(height: 14),
                    if (results.isEmpty)
                      _Message(
                        text: !_filters.isEmpty
                            ? 'No designers match these filters.\n'
                                  'Try changing or resetting them.'
                            : _text.isEmpty
                            ? 'No designers in ${Session.city} yet.'
                            : 'No designers found for "$_text".\n'
                                  'Try another search.',
                      )
                    else
                      for (final (i, d)
                          in results
                              .take(UserSearchScreen.previewCount)
                              .indexed) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _DesignerTile(
                          designer: d,
                          saved: _wishlist.isSaved(d.id),
                          onTap: () =>
                              context.push(AppRoutes.designerProfile(d.id)),
                          onSave: () => toggleWishlist(context, d.id),
                        ),
                      ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Back, the customer's city (opens Location Preferences) and the bell.
class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onCity});

  final VoidCallback onBack;
  final VoidCallback onCity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: GestureDetector(
              onTap: onBack,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppIcon(
                    AppIcons.arrowLeft,
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
          Flexible(
            child: ListenableBuilder(
              listenable: Session.changes,
              builder: (context, _) => Semantics(
                button: true,
                label: 'Change location, ${Session.city}',
                child: GestureDetector(
                  onTap: onCity,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          AppIcons.mapPin,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            Session.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 15,
                              weight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppIcon(
                          AppIcons.chevronDown,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Spacer(),
          const UserNotificationBell(),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmit,
    required this.onClear,
    required this.onFilters,
    this.filterCount = 0,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClear;
  final VoidCallback onFilters;

  /// Filters that are on; shown as a badge on the button.
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.only(left: 14, right: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  offset: Offset(0, 2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              children: [
                AppIcon(AppIcons.search, size: 20, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.words,
                    onChanged: onChanged,
                    onSubmitted: onSubmit,
                    cursorColor: AppColors.primary,
                    style: AppText.body(size: 15, color: AppColors.textBody),
                    decoration: InputDecoration(
                      // Fills the 48 px box, so the whole box is the field.
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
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
                      ? const SizedBox(width: 6)
                      : Semantics(
                          button: true,
                          label: 'Clear search',
                          child: GestureDetector(
                            onTap: onClear,
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              width: 32,
                              height: 40,
                              child: Center(
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.borderStrong,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.x,
                                    size: 10,
                                    color: AppColors.surface,
                                  ),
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

/// Search terms for what is typed (popular searches before typing).
class _SuggestionList extends StatelessWidget {
  const _SuggestionList({required this.terms, required this.onTap, this.title});

  final String? title;
  final List<String> terms;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Text(
                title!,
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          for (final term in terms)
            Semantics(
              button: true,
              child: InkWell(
                onTap: () => onTap(term),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.search,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          term,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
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

/// "Designers (24 results)" with See all.
class _ResultsTitle extends StatelessWidget {
  const _ResultsTitle({required this.count, required this.onSeeAll});

  final int count;

  /// `null` hides the link.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Designers (${Formatters.results(count)})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.heading(
              size: 20,
              weight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
        if (onSeeAll != null)
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: onSeeAll,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: Row(
                  children: [
                    Text(
                      'See all',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AppIcon(
                      AppIcons.chevronRight,
                      size: 14,
                      color: AppColors.secondary,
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

/// One designer: photo, name, rating · distance, tags and the heart.
class _DesignerTile extends StatelessWidget {
  const _DesignerTile({
    required this.designer,
    required this.saved,
    required this.onTap,
    required this.onSave,
  });

  final DesignerSummary designer;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final d = designer;
    final meta = AppText.body(size: 12, color: AppColors.textSecondary);
    return Semantics(
      button: true,
      label: d.name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                offset: Offset(0, 2),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AppImage(
                  d.imageUrl,
                  width: 82,
                  height: 82,
                  semanticLabel: '${d.name} storefront',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.heading(
                          size: 17,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                          height: 22 / 17,
                        ),
                      ),
                      // Promoted results must always be labelled (PRD §10).
                      if (d.isPromoted) ...[
                        const SizedBox(height: 3),
                        const SponsoredBadge(),
                      ],
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          AppIcon(
                            AppIcons.starFilled,
                            size: 13,
                            color: AppColors.secondaryFill,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: Formatters.rating(d.rating),
                                    style: meta.copyWith(
                                      color: AppColors.textBody,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        ' (${Formatters.reviews(d.reviewCount)})'
                                        ' · ${Formatters.distance(d.distanceKm)}',
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: meta,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      // One line: tags that do not fit are dropped, not cut.
                      SizedBox(
                        height: 22,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 10,
                          clipBehavior: Clip.hardEdge,
                          children: [
                            for (final tag in d.tags) _Tag(label: tag),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 2),
                child: Semantics(
                  button: true,
                  label: saved
                      ? 'Remove ${d.name} from saved'
                      : 'Save ${d.name}',
                  child: GestureDetector(
                    onTap: onSave,
                    behavior: HitTestBehavior.opaque,
                    child: MinTapArea(
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          saved ? AppIcons.heartFilled : AppIcons.heart,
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
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          style: AppText.body(size: 11, color: AppColors.textBody),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    Widget bar(double? w, double h, [double r = 16]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(190, 22, 8),
        const SizedBox(height: 14),
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          bar(null, 94),
        ],
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.body(
                size: 14,
                color: AppColors.textHint,
                height: 1.4,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onAction,
                child: Text(
                  action!,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
