import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/user_account.dart';

/// Type-to-find cities: what is typed is searched on the server
/// (`loadCities(query:)`, ~1,400 cities and their aliases), a moment after
/// the customer stops typing. Empty text = the popular cities.
///
/// Used by the location popup, Edit Profile and Profile Setup.
class CitySearch {
  CitySearch(this.repository, {this.delay = const Duration(milliseconds: 300)})
    : results = repository.loadCities();

  final UserAccountRepository repository;
  final Duration delay;

  /// The cities for [query] (a `FutureBuilder` keeps the last list on
  /// screen while the next one loads).
  Future<List<String>> results;

  /// The text the current [results] were asked for.
  String query = '';

  Timer? _timer;

  /// The search box changed: asks the server after [delay]; [onSearch]
  /// runs when the new [results] start loading (call `setState` there).
  void update(String text, VoidCallback onSearch) {
    final q = text.trim();
    _timer?.cancel();
    if (q == query) return;
    _timer = Timer(delay, () {
      query = q;
      results = repository.loadCities(query: q);
      onSearch();
    });
  }

  /// "Retry" after a failed search.
  void retry() => results = repository.loadCities(query: query);

  void dispose() => _timer?.cancel();
}

/// A sheet with a search box: the customer types, finds their city and
/// taps it. Returns the city, or `null` when closed.
Future<String?> showCitySearchSheet(
  BuildContext context, {
  required UserAccountRepository repository,
  String? selected,
  Color backgroundColor = AppColors.background,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: backgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        CitySearchSheet(repository: repository, selected: selected),
  );
}

class CitySearchSheet extends StatefulWidget {
  const CitySearchSheet({super.key, required this.repository, this.selected});

  final UserAccountRepository repository;
  final String? selected;

  @override
  State<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<CitySearchSheet> {
  final _text = TextEditingController();
  late final _search = CitySearch(widget.repository);

  @override
  void dispose() {
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  void _changed(String text) {
    setState(() {}); // the clear button
    _search.update(text, () {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose your city',
                      style: AppText.heading(
                        size: 22,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const AppIcon(
                      AppIcons.x,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: CitySearchField(
                controller: _text,
                autofocus: true,
                onChanged: _changed,
              ),
            ),
            Flexible(
              child: FutureBuilder<List<String>>(
                future: _search.results,
                builder: (context, snap) => ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    14,
                    20,
                    media.padding.bottom + 20,
                  ),
                  children: [
                    CityResults(
                      cities: snap.hasError ? null : snap.data,
                      loading: snap.connectionState != ConnectionState.done,
                      failed: snap.hasError,
                      query: _search.query,
                      selected: widget.selected,
                      onPick: (city) => Navigator.pop(context, city),
                      onRetry: () => setState(_search.retry),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Search cities" box.
class CitySearchField extends StatelessWidget {
  const CitySearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: autofocus,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.search,
      style: AppText.body(size: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Type your city',
        hintStyle: AppText.body(size: 14, color: AppColors.textHint),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: AppIcon(AppIcons.search, size: 20, color: AppColors.primary),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: const AppIcon(
                  AppIcons.x,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

/// Popular cities (nothing typed) or the search results, with loading,
/// error and "nothing found" states.
class CityResults extends StatelessWidget {
  const CityResults({
    super.key,
    required this.cities,
    required this.loading,
    required this.failed,
    required this.query,
    required this.onPick,
    required this.onRetry,
    this.selected,
    this.busyCity,
  });

  /// The last list received (`null` before the first one).
  final List<String>? cities;
  final bool loading;
  final bool failed;

  /// What [cities] were searched for (`''` = popular).
  final String query;
  final String? selected;
  final String? busyCity;
  final ValueChanged<String> onPick;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Note('Could not load cities. Check your connection.'),
          const SizedBox(height: 6),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      );
    }
    final list = cities;
    if (list == null) return const _Spinner();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                query.isEmpty ? 'POPULAR CITIES' : 'SEARCH RESULTS',
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w700,
                  color: AppColors.secondary,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            if (loading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: _Note(
              query.isEmpty
                  ? 'Type your city to find it.'
                  : 'No city found for “$query”. Check the spelling.',
            ),
          ),
        for (final c in list)
          CityRow(
            title: c,
            selected: c == selected,
            busy: c == busyCity,
            onTap: () => onPick(c),
          ),
      ],
    );
  }
}

class CityRow extends StatelessWidget {
  const CityRow({
    super.key,
    required this.title,
    required this.onTap,
    this.selected = false,
    this.busy = false,
  });

  final String title;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                const AppIcon(
                  AppIcons.mapPin,
                  size: 18,
                  color: AppColors.secondaryFill,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.body(
                      size: 14,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (busy)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                else if (selected)
                  const AppIcon(
                    AppIcons.check,
                    size: 18,
                    color: AppColors.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppText.body(size: 13, color: AppColors.textSecondary, height: 1.4),
  );
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(12),
      child: CircularProgressIndicator(color: AppColors.primary),
    ),
  );
}
