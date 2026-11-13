import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/discovery_models.dart';

/// Icon for a filter category by the key the backend sends; unknown keys
/// (a category added later) get the tag icon.
String filterCategoryIcon(String key) => switch (key) {
  'bridal' => AppIcons.categoryDress,
  'saree' => AppIcons.ribbon,
  'lehenga' => AppIcons.crown,
  'blouse' => AppIcons.shirt,
  'gown' => AppIcons.sparkles,
  'indo-western' => AppIcons.blend,
  'festive' => AppIcons.flower2,
  'custom' => AppIcons.scissors,
  _ => AppIcons.tag,
};

/// Opens the search Filters sheet. Returns the filters to apply, or `null`
/// when it was cancelled / dismissed (nothing changes).
Future<DesignerFilters?> showSearchFilters(
  BuildContext context, {
  required DesignerFilters current,
  required SearchFilterOptions options,
}) {
  return showModalBottomSheet<DesignerFilters>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _FilterSheet(current: current, options: options),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.current, required this.options});

  final DesignerFilters current;
  final SearchFilterOptions options;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  SearchFilterOptions get _options => widget.options;

  late int? _distanceKm = widget.current.maxDistanceKm;
  late final Set<String> _categories = {...widget.current.categoryIds};
  late RangeValues _budget = RangeValues(
    (widget.current.minBudget ?? _options.budgetMin).toDouble(),
    (widget.current.maxBudget ?? _options.budgetMax).toDouble(),
  );
  late bool _availableOnly = widget.current.availableOnly;

  void _reset() => setState(() {
    _distanceKm = null;
    _categories.clear();
    _budget = RangeValues(
      _options.budgetMin.toDouble(),
      _options.budgetMax.toDouble(),
    );
    _availableOnly = false;
  });

  void _apply() {
    final min = _budget.start.round();
    final max = _budget.end.round();
    Navigator.pop(
      context,
      DesignerFilters(
        maxDistanceKm: _distanceKm,
        categoryIds: {..._categories},
        // The ends of the slider mean "no limit" on that side.
        minBudget: min <= _options.budgetMin ? null : min,
        maxBudget: max >= _options.budgetMax ? null : max,
        availableOnly: _availableOnly,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filters',
                          style: AppText.heading(
                            size: 26,
                            weight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _reset,
                        child: Text(
                          'Reset all',
                          style:
                              AppText.body(
                                size: 14,
                                weight: FontWeight.w500,
                                color: AppColors.secondary,
                              ).copyWith(
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.secondary,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _SectionTitle(
                    title: 'Distance',
                    subtitle:
                        'Show designers within selected distance from your '
                        'location.',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final km in _options.distancesKm)
                        _Pill(
                          label: '$km km',
                          selected: _distanceKm == km,
                          // Tapping the chosen one again clears it.
                          onTap: () => setState(
                            () => _distanceKm = _distanceKm == km ? null : km,
                          ),
                        ),
                    ],
                  ),
                  // The admin's Search filters; hidden while there are none.
                  if (_options.categories.isNotEmpty) ...[
                    const _Divider(),
                    const _SectionTitle(
                      title: 'Fashion Category',
                      subtitle: 'Select one or more categories.',
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in _options.categories)
                          _Pill(
                            label: c.label,
                            icon: filterCategoryIcon(c.iconKey),
                            checked: true,
                            selected: _categories.contains(c.id),
                            onTap: () => setState(() {
                              _categories.contains(c.id)
                                  ? _categories.remove(c.id)
                                  : _categories.add(c.id);
                            }),
                          ),
                      ],
                    ),
                  ],
                  const _Divider(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: _SectionTitle(
                          title: 'New Arrival Budget',
                          subtitle:
                              'Select your preferred new arrival price range.',
                          bottom: 4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          '${Formatters.rupees(_budget.start.round())} – '
                          '${Formatters.rupees(_budget.end.round())}',
                          style: AppText.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  _BudgetSlider(
                    options: _options,
                    values: _budget,
                    onChanged: (v) => setState(() => _budget = v),
                  ),
                  // Appointment availability only matters with booking on.
                  if (AppFeatures.instance.booking) ...[
                    const _Divider(),
                    const _SectionTitle(
                      title: 'Additional Filters',
                      bottom: 12,
                    ),
                    _SwitchCard(
                      icon: AppIcons.calendar,
                      title: 'Has appointment availability',
                      subtitle:
                          'Show only designers who are currently accepting '
                          'appointments.',
                      value: _availableOnly,
                      onChanged: (v) => setState(() => _availableOnly = v),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + media.padding.bottom),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: 'Cancel',
                    filled: false,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SheetButton(
                    label: 'Apply Filters',
                    filled: true,
                    onTap: _apply,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle, this.bottom = 14});

  final String title;
  final String? subtitle;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: AppText.body(
                size: 12.5,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Divider(height: 1, thickness: 1, color: AppColors.border),
  );
}

/// Distance and category chip; dark when selected.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.checked = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? icon;

  /// Show a tick after the label while selected (multi-select chips).
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPrimary : AppColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: icon == null ? 18 : 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppText.body(
                  size: 13,
                  weight: selected ? FontWeight.w500 : FontWeight.w400,
                  color: fg,
                ),
              ),
              if (checked && selected) ...[
                const SizedBox(width: 8),
                Container(
                  width: 16,
                  height: 16,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    AppIcons.check,
                    size: 11,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Price range with the marks the backend lists under it.
class _BudgetSlider extends StatelessWidget {
  const _BudgetSlider({
    required this.options,
    required this.values,
    required this.onChanged,
  });

  final SearchFilterOptions options;
  final RangeValues values;
  final ValueChanged<RangeValues> onChanged;

  @override
  Widget build(BuildContext context) {
    final span = options.budgetMax - options.budgetMin;
    final marks = options.budgetMarks;
    final label = AppText.body(size: 11, color: AppColors.textSecondary);
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.surface,
            overlayColor: AppColors.primary.withValues(alpha: 0.1),
            rangeThumbShape: const _RingThumb(),
            showValueIndicator: ShowValueIndicator.never,
            rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
          ),
          child: RangeSlider(
            min: options.budgetMin.toDouble(),
            max: options.budgetMax.toDouble(),
            divisions: span ~/ options.budgetStep,
            values: values,
            // Keep one step between the thumbs so the range is never empty.
            onChanged: (v) {
              if (v.end - v.start >= options.budgetStep) onChanged(v);
            },
          ),
        ),
        // The slider keeps 24 px free on each side for the thumbs.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: 34,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final mark in marks)
                    Positioned(
                      left:
                          box.maxWidth * (mark - options.budgetMin) / span - 40,
                      width: 80,
                      top: 0,
                      child: Column(
                        children: [
                          Container(
                            width: 1,
                            height: 8,
                            color: AppColors.borderStrong,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Formatters.rupees(mark),
                            maxLines: 1,
                            style: label,
                          ),
                        ],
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

/// White thumb with a dark ring, as in the design.
class _RingThumb extends RangeSliderThumbShape {
  const _RingThumb();

  static const _radius = 10.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, _radius, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      center,
      _radius - 3.5,
      Paint()..color = AppColors.surface,
    );
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            label: title,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.onPrimary,
              activeTrackColor: AppColors.primary,
              inactiveThumbColor: AppColors.onPrimary,
              inactiveTrackColor: AppColors.borderStrong,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary, width: 1.2),
          ),
          child: Text(
            label,
            style: AppText.heading(
              size: 16,
              weight: FontWeight.w700,
              color: filled ? AppColors.surface : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark Filters button beside a search field, with a badge showing how
/// many filters are on.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: count == 0 ? 'Filters' : 'Filters, $count on',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 50,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const AppIcon(
                AppIcons.slidersHorizontal,
                size: 22,
                color: AppColors.surface,
              ),
            ),
            if (count > 0)
              Positioned(
                top: -5,
                right: -5,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 1.5),
                  ),
                  child: Text(
                    '$count',
                    style: AppText.body(
                      size: 10,
                      weight: FontWeight.w700,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
