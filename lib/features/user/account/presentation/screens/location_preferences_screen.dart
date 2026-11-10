import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../discovery/presentation/widgets/location_picker_sheet.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';

/// USER: Location Preferences (Figma 788:21195), opened from Profile →
/// My Location. Live location (or a city chosen in the location popup)
/// drives nearby designers and is kept for records and analytics. There are
/// no saved addresses: nothing is delivered.
class LocationPreferencesScreen extends StatefulWidget {
  const LocationPreferencesScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;

  @override
  State<LocationPreferencesScreen> createState() =>
      _LocationPreferencesScreenState();
}

class _LocationPreferencesScreenState extends State<LocationPreferencesScreen> {
  UserAccountRepository get _repository =>
      widget.repository ?? Services.instance.userAccount;

  CurrentLocation? _current;
  bool _failed = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final prefs = await _repository.loadLocation();
      if (!mounted) return;
      setState(() {
        _current = prefs.current;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Runs a location call with the button busy and a message on failure.
  Future<void> _locate(
    Future<CurrentLocation> Function() call,
    String Function(CurrentLocation) done,
  ) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final location = await call();
      if (!mounted) return;
      setState(() => _current = location);
      accountToast(context, done(location));
    } on AccountException catch (e) {
      if (mounted) accountToast(context, e.message);
    } catch (_) {
      if (mounted) accountToast(context, 'Could not update your location.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _useCurrent() => _locate(
    _repository.useCurrentLocation,
    (l) => 'Showing designers near ${l.city}',
  );

  /// The same popup as Home's city label; reload to show the choice.
  Future<void> _browseCity() async {
    await showLocationPicker(context, repository: _repository);
    if (mounted) await _load();
  }

  void _toggleLocation() {
    final on = _current?.enabled ?? false;
    _locate(
      () => _repository.setLocationEnabled(enabled: !on),
      (l) => l.enabled ? 'Location turned on' : 'Location turned off',
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    return AccountPage(
      children: [
        const AccountTitle(
          title: 'Location Preferences',
          subtitle:
              'Find designers near you using your live location, or explore '
              'any city.',
        ),
        const SizedBox(height: 22),
        if (current == null)
          AccountLoad(failed: _failed, onRetry: _load)
        else ...[
          _CurrentLocationCard(
            location: current,
            busy: _locating,
            onUse: _useCurrent,
            onToggle: _toggleLocation,
          ),
          const SizedBox(height: 10),
          _BrowseCityRow(
            city: current.enabled ? null : current.city,
            onTap: _browseCity,
          ),
          const SizedBox(height: 18),
          const InfoNote(
            'Designers are shown around your live location or the city you '
            'choose. We keep your location for our records and to improve '
            'the app; nothing is delivered, so no address is needed.',
            green: true,
          ),
        ],
      ],
    );
  }
}

class _CurrentLocationCard extends StatelessWidget {
  const _CurrentLocationCard({
    required this.location,
    required this.busy,
    required this.onUse,
    required this.onToggle,
  });

  final CurrentLocation location;
  final bool busy;
  final VoidCallback onUse;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final on = location.enabled;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        color: AppColors.primaryLight,
        child: Stack(
          children: [
            // Decorative map on the right half.
            Positioned(
              top: 0,
              right: 0,
              bottom: 0,
              child: Opacity(
                opacity: on ? 1 : 0.4,
                child: SvgPicture.asset(
                  AppImages.locationMap,
                  fit: BoxFit.cover,
                  width: 172,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Current Location',
                            style: AppText.heading(
                              size: 18,
                              weight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      _LocationPill(on: on, onTap: busy ? null : onToggle),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: on
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        on ? 'Using your device location' : 'Location is off',
                        style: AppText.body(
                          size: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 190,
                      minHeight: 34,
                    ),
                    child: Text(
                      on && location.address.isNotEmpty
                          ? location.address
                          : 'Turn on location to see designers near you.',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textBody,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AccountButton(
                    label: 'Use Current Location',
                    icon: AppIcons.locateFixed,
                    pill: true,
                    color: AppColors.primary,
                    busy: busy,
                    onTap: onUse,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Browsing Pune · Change": opens the location popup.
class _BrowseCityRow extends StatelessWidget {
  const _BrowseCityRow({required this.city, required this.onTap});

  /// The city being browsed; `null` while on live location.
  final String? city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final city = this.city;
    final label = city == null || city.isEmpty
        ? 'Explore another city'
        : 'Browsing $city';
    return Semantics(
      button: true,
      label: '$label, change city',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                // The readable gold (5:1 on white); the fill gold is 2.8:1.
                const AppIcon(
                  AppIcons.mapPin,
                  size: 18,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  'Change',
                  style: AppText.body(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 4),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 14,
                  color: AppColors.secondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationPill extends StatelessWidget {
  const _LocationPill({required this.on, required this.onTap});

  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = on ? 'Location On' : 'Location Off';
    final color = on ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      label: '$label, tap to turn ${on ? 'off' : 'on'}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.locateFixed, size: 14, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(width: 3),
                AppIcon(AppIcons.chevronRight, size: 11, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
