import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';

/// USER: Location Preferences (Figma 788:21195), opened from Profile →
/// My Addresses. The current location drives nearby designers; saved
/// addresses are only profile details.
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
  List<SavedAddress> _addresses = const [];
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
        _addresses = prefs.addresses;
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

  void _toggleLocation() {
    final on = _current?.enabled ?? false;
    _locate(
      () => _repository.setLocationEnabled(enabled: !on),
      (l) => l.enabled ? 'Location turned on' : 'Location turned off',
    );
  }

  /// Runs an address change that returns the new list.
  Future<void> _changeAddresses(
    Future<List<SavedAddress>> Function() call,
    String done,
  ) async {
    try {
      final list = await call();
      if (!mounted) return;
      setState(() => _addresses = list);
      accountToast(context, done);
    } on AccountException catch (e) {
      if (mounted) accountToast(context, e.message);
    } catch (_) {
      if (mounted) accountToast(context, 'Could not update. Try again.');
    }
  }

  Future<void> _editAddress([SavedAddress? existing]) async {
    final draft = await showModalBottomSheet<_AddressDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddressSheet(existing: existing),
    );
    if (draft == null || !mounted) return;
    await _changeAddresses(
      () => _repository.saveAddress(
        id: existing?.id,
        kind: draft.kind,
        address: draft.address,
        makeDefault: draft.makeDefault,
      ),
      existing == null ? 'Address added' : 'Address updated',
    );
  }

  Future<void> _addressMenu(SavedAddress a) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const AppIcon(AppIcons.pencil, size: 20),
                title: const Text('Edit address'),
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              if (!a.isDefault)
                ListTile(
                  leading: const AppIcon(AppIcons.circleCheck, size: 20),
                  title: const Text('Set as default'),
                  onTap: () => Navigator.pop(sheet, 'default'),
                ),
              ListTile(
                leading: const AppIcon(
                  AppIcons.trash2,
                  size: 20,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Delete address',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _editAddress(a);
      case 'default':
        await _changeAddresses(
          () => _repository.saveAddress(
            id: a.id,
            kind: a.kind,
            address: a.address,
            makeDefault: true,
          ),
          '${a.kind.label} is now your default address',
        );
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Delete this address?',
          message: 'Your ${a.kind.label} address will be removed.',
          confirmLabel: 'Delete',
          cancelLabel: 'Cancel',
          destructive: true,
        );
        if (ok && mounted) {
          await _changeAddresses(
            () => _repository.deleteAddress(a.id),
            'Address deleted',
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    return AccountPage(
      children: [
        const AccountTitle(
          title: 'Location Preferences',
          subtitle:
              'Find nearby designers based on your current location and '
              'manage your saved address for your profile.',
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
          const SizedBox(height: 26),
          Row(
            children: [
              // One line on narrow phones: shrink rather than wrap.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      text: 'Saved Addresses  ',
                      style: AppText.heading(
                        size: 19,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      children: [
                        TextSpan(
                          text: '(Optional)',
                          style: AppText.heading(
                            size: 12,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _AddAddressButton(onTap: _editAddress),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Save your address for your profile details.',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (_addresses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'No saved addresses yet.',
                style: AppText.body(size: 12.5, color: AppColors.textSecondary),
              ),
            ),
          for (final a in _addresses) ...[
            _AddressCard(address: a, onMore: () => _addressMenu(a)),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 5),
          const InfoNote(
            'Nearby designers are always shown based on your current '
            'location. Your saved address is only used for your profile '
            'details.',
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

class _AddAddressButton extends StatelessWidget {
  const _AddAddressButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add Address',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primaryLight,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIcons.plus,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Add Address',
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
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

String _kindIcon(AddressKind kind) => switch (kind) {
  AddressKind.home => AppIcons.house,
  AddressKind.work => AppIcons.building2,
  AddressKind.other => AppIcons.mapPin,
};

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onMore});

  final SavedAddress address;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final a = address;
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 12, 2, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconBox(_kindIcon(a.kind), size: 46, iconSize: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.kind.label,
                        style: AppText.heading(
                          size: 14.5,
                          weight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (a.isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Default',
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  a.address,
                  style: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Options for ${a.kind.label} address',
            onPressed: onMore,
            icon: const AppIcon(
              AppIcons.ellipsis,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressDraft {
  const _AddressDraft(this.kind, this.address, this.makeDefault);

  final AddressKind kind;
  final String address;
  final bool makeDefault;
}

/// Add / edit an address: type chips, the address, "set as default".
class _AddressSheet extends StatefulWidget {
  const _AddressSheet({this.existing});

  final SavedAddress? existing;

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  late AddressKind _kind = widget.existing?.kind ?? AddressKind.home;
  late final _address = TextEditingController(text: widget.existing?.address);
  late bool _default = widget.existing?.isDefault ?? false;
  bool _submitted = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _submitted = true);
    final text = _address.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, _AddressDraft(_kind, text, _default));
  }

  @override
  Widget build(BuildContext context) {
    final missing = _submitted && _address.text.trim().isEmpty;
    return SafeArea(
      child: Padding(
        // Stay above the keyboard.
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'Add Address' : 'Edit Address',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final k in AddressKind.values) ...[
                  if (k != AddressKind.home) const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(k.label),
                    selected: k == _kind,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              minLines: 3,
              maxLines: 4,
              maxLength: maxAddressLength,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.streetAddress,
              onChanged: (_) => setState(() {}),
              style: AppText.body(size: 13.5, color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'House / flat, street, area, city, PIN code',
                errorText: missing ? 'Enter your address' : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            if (!(widget.existing?.isDefault ?? false))
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Set as default address',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  AccountSwitch(
                    value: _default,
                    onChanged: (v) => setState(() => _default = v),
                    label: 'Set as default address',
                  ),
                ],
              ),
            const SizedBox(height: 8),
            AccountButton(
              label: widget.existing == null
                  ? 'Save Address'
                  : 'Update Address',
              onTap: _save,
            ),
          ],
        ),
      ),
    );
  }
}
