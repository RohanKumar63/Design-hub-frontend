import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../account/domain/user_account.dart';

/// The location popup behind the city label on Home and search (like the
/// food-delivery apps, but nothing is delivered): live location, or any
/// city to browse its designers. There is no address anywhere in the app:
/// the location is kept only for records and analytics.
///
/// [firstTime]: Home opens it once on a new account ("Where should we look?").
Future<void> showLocationPicker(
  BuildContext context, {
  bool firstTime = false,
  UserAccountRepository? repository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => LocationPickerSheet(
      firstTime: firstTime,
      repository: repository ?? Services.instance.userAccount,
    ),
  );
}

/// Whether Home may open the popup by itself on a new account. Tests turn
/// it off so it does not cover the pages they drive.
abstract final class LocationPrompt {
  static bool auto = true;

  /// Asked already in this run (dismissing counts until the next start).
  static final Set<String> _asked = {};

  /// Opens the popup when [user] has never chosen where to browse.
  static Future<void> maybeShow(BuildContext context) async {
    final id = Session.user?.id;
    if (!auto || id == null || _asked.contains(id)) return;
    _asked.add(id);
    final repository = Services.instance.userAccount;
    try {
      final prefs = await repository.loadLocation();
      if (prefs.current.isSet || !context.mounted) return;
    } catch (_) {
      return;
    }
    await showLocationPicker(context, firstTime: true, repository: repository);
  }

  /// Sign-out: ask the next account again.
  static void reset() => _asked.clear();
}

class LocationPickerSheet extends StatefulWidget {
  const LocationPickerSheet({
    super.key,
    required this.repository,
    this.firstTime = false,
  });

  final UserAccountRepository repository;
  final bool firstTime;

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  final _query = TextEditingController();
  late final Future<List<String>> _cities = widget.repository.loadCities();
  CurrentLocation? _current;

  /// Live location or a city being applied.
  String? _busy;
  String? _error;

  static const _maxCityLength = 40;

  @override
  void initState() {
    super.initState();
    widget.repository.loadLocation().then(
      (p) => mounted ? setState(() => _current = p.current) : null,
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _run(
    String busy,
    Future<CurrentLocation> Function() call,
  ) async {
    if (_busy != null) return;
    setState(() {
      _busy = busy;
      _error = null;
    });
    try {
      final l = await call();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l.enabled
                  ? 'Showing designers near you in ${l.city}'
                  : 'Showing designers in ${l.city}',
            ),
          ),
        );
    } on AccountException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not update your location. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _useLive() => _run('live', widget.repository.useCurrentLocation);

  void _pick(String city) =>
      _run(city, () => widget.repository.browseCity(city));

  /// "new  delhi" → "New Delhi".
  static String _titleCase(String s) => s
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      // Stay above the keyboard.
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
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
            _Header(firstTime: widget.firstTime),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _SearchField(
                controller: _query,
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  media.padding.bottom + 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LiveLocationCard(
                      current: _current,
                      busy: _busy == 'live',
                      onTap: _useLive,
                    ),
                    if (_error case final error?) ...[
                      const SizedBox(height: 10),
                      _ErrorNote(error),
                    ],
                    const SizedBox(height: 20),
                    FutureBuilder<List<String>>(
                      future: _cities,
                      builder: (context, snap) => _CityChoices(
                        cities: snap.data,
                        failed: snap.hasError,
                        query: _query.text.trim(),
                        selected: _current?.enabled ?? false
                            ? null
                            : Session.city,
                        busyCity: _busy == 'live' ? null : _busy,
                        onPick: (c) => _pick(
                          _titleCase(
                            c.length > _maxCityLength
                                ? c.substring(0, _maxCityLength)
                                : c,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const _PrivacyNote(),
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

class _Header extends StatelessWidget {
  const _Header({required this.firstTime});

  final bool firstTime;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstTime ? 'Where should we look?' : 'Choose your location',
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Find the best designers and stores near you, '
                  'or explore another city.',
                  style: AppText.body(
                    size: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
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
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.search,
      style: AppText.body(size: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search for a city',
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

/// "Use my current location": the live GPS option, always first.
class _LiveLocationCard extends StatelessWidget {
  const _LiveLocationCard({
    required this.current,
    required this.busy,
    required this.onTap,
  });

  final CurrentLocation? current;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final live = current?.enabled ?? false;
    final detail = busy
        ? 'Finding where you are…'
        : live && current!.address.isNotEmpty
        ? current!.address
        : 'Turn on location to find designers around you';
    return Semantics(
      button: true,
      label: 'Use my current location',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: live ? AppColors.primary : AppColors.border,
                width: live ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const AppIcon(
                            AppIcons.locateFixed,
                            size: 20,
                            color: AppColors.onPrimary,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Use my current location',
                              style: AppText.body(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          if (live) ...[
                            const SizedBox(width: 6),
                            const _LiveBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const AppIcon(
                  AppIcons.chevronRight,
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

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'LIVE',
        style: AppText.body(
          size: 9,
          weight: FontWeight.w700,
          color: AppColors.onPrimary,
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: AppText.body(size: 12, color: AppColors.error, height: 1.35),
      ),
    );
  }
}

/// Popular cities as chips; while typing, the matches as rows plus the
/// typed name itself (any city can be browsed).
class _CityChoices extends StatelessWidget {
  const _CityChoices({
    required this.cities,
    required this.failed,
    required this.query,
    required this.selected,
    required this.busyCity,
    required this.onPick,
  });

  /// `null` while loading.
  final List<String>? cities;
  final bool failed;
  final String query;

  /// The city being browsed; `null` while on live location.
  final String? selected;
  final String? busyCity;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final all = cities ?? const <String>[];
    if (query.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Eyebrow('POPULAR CITIES'),
          const SizedBox(height: 12),
          if (cities == null && !failed)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (failed)
            Text(
              'Could not load cities. Search for yours above.',
              style: AppText.body(size: 12, color: AppColors.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in all)
                  _CityChip(
                    city: c,
                    selected: c == selected,
                    busy: c == busyCity,
                    onTap: () => onPick(c),
                  ),
              ],
            ),
        ],
      );
    }
    final q = query.toLowerCase();
    final matches = all.where((c) => c.toLowerCase().contains(q)).toList();
    final exact = all.any((c) => c.toLowerCase() == q);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow('SEARCH RESULTS'),
        const SizedBox(height: 6),
        for (final c in matches)
          _CityRow(
            title: c,
            selected: c == selected,
            busy: c == busyCity,
            onTap: () => onPick(c),
          ),
        if (!exact)
          _CityRow(
            title: 'Explore designers in “$query”',
            busy: busyCity?.toLowerCase() == q,
            onTap: () => onPick(query),
            semanticLabel: 'Explore designers in $query',
          ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body(
        size: 11,
        weight: FontWeight.w700,
        color: AppColors.secondary,
      ).copyWith(letterSpacing: 1.2),
    );
  }
}

class _CityChip extends StatelessWidget {
  const _CityChip({
    required this.city,
    required this.selected,
    required this.busy,
    required this.onTap,
  });

  final String city;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPrimary : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: city,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                else
                  AppIcon(
                    selected ? AppIcons.check : AppIcons.mapPin,
                    size: 14,
                    color: selected ? fg : AppColors.secondaryFill,
                  ),
                const SizedBox(width: 6),
                Text(
                  city,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: fg,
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

class _CityRow extends StatelessWidget {
  const _CityRow({
    required this.title,
    required this.onTap,
    this.selected = false,
    this.busy = false,
    this.semanticLabel,
  });

  final String title;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? title,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
    );
  }
}

/// Why we ask: discovery only, no deliveries.
class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppIcon(AppIcons.lock, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'We only use your location to show designers and stores near '
            'you. Nothing is delivered, so no address is needed.',
            style: AppText.body(
              size: 11,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
