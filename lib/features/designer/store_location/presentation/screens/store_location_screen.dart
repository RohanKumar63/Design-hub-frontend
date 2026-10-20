import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../domain/store_location.dart';

/// DESIGNER: where the store is (My Profile → Store Location). The address
/// customers see and the map pin Get Directions opens in Google Maps.
/// "Use my current location" fills the pin (and area / city / pincode) from
/// the phone's GPS while standing in the studio.
class StoreLocationScreen extends StatefulWidget {
  const StoreLocationScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services].
  final StoreLocationRepository? repository;

  @override
  State<StoreLocationScreen> createState() => _StoreLocationScreenState();
}

class _StoreLocationScreenState extends State<StoreLocationScreen> {
  StoreLocationRepository get _repo =>
      widget.repository ?? Services.instance.storeLocation;

  final _address = TextEditingController();
  final _landmark = TextEditingController();
  final _area = TextEditingController();
  final _city = TextEditingController();
  final _pincode = TextEditingController();

  StoreLocation? _original;
  StoreLocation? _loaded;
  double? _lat;
  double? _lng;
  bool _failed = false;
  bool _locating = false;
  bool _saving = false;
  bool _done = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final l = await _repo.load();
      if (!mounted) return;
      _fill(l);
      setState(() {
        _original = l;
        _loaded = l;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _fill(StoreLocation l) {
    _address.text = l.addressLine;
    _landmark.text = l.landmark;
    _area.text = l.area;
    _city.text = l.city;
    _pincode.text = l.pincode;
    _lat = l.latitude;
    _lng = l.longitude;
  }

  StoreLocation get _current => _loaded!.copyWith(
    addressLine: _address.text.trim(),
    landmark: _landmark.text.trim(),
    area: _area.text.trim(),
    city: _city.text.trim(),
    pincode: _pincode.text.trim(),
    latitude: _lat,
    longitude: _lng,
  );

  bool _dirty() {
    final o = _original;
    if (o == null || _done) return false;
    final c = _current;
    return c.addressLine != o.addressLine ||
        c.landmark != o.landmark ||
        c.area != o.area ||
        c.city != o.city ||
        c.pincode != o.pincode ||
        c.latitude != o.latitude ||
        c.longitude != o.longitude;
  }

  void _leave() {
    if (context.canPop()) context.pop();
  }

  Future<void> _useCurrent() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final l = await _repo.detect(_current);
      if (!mounted) return;
      setState(() => _fill(l));
      showPageToast(context, 'Pin set to where you are now.');
    } on StoreLocationException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openInMaps() async {
    final ok = await Services.instance.maps.show(_current.place);
    if (!ok && mounted) showPageToast(context, 'Could not open Google Maps.');
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _repo.save(_current);
      if (!mounted) return;
      _original = saved;
      _done = true;
      showPageToast(context, 'Store location saved.');
      _leave();
    } on StoreLocationException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_address, _landmark, _area, _city, _pincode]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    return DiscardGuard(
      isDirty: _dirty,
      onLeave: _leave,
      child: SimplePage(
        title: 'Store Location',
        subtitle:
            'Where clients visit you. They see this address and Get '
            'Directions opens Google Maps at your pin.',
        inDesignerShell: true,
        onBack: () => leaveForm(context, isDirty: _dirty(), onLeave: _leave),
        bottom: loaded == null
            ? null
            : PageButton(
                label: 'Save location',
                busy: _saving,
                onPressed: _save,
              ),
        children: [
          if (_failed)
            ErrorState(
              message: 'Could not load your store location.',
              onRetry: _load,
            )
          else if (loaded == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _PinCard(
              latitude: _lat,
              longitude: _lng,
              locating: _locating,
              onUseCurrent: _useCurrent,
              onOpenMaps: _openInMaps,
            ),
            const SizedBox(height: 18),
            _Field(
              controller: _address,
              label: 'Shop / building and street',
              hint: 'e.g. 12th Main Road, HAL 2nd Stage',
              autofill: AutofillHints.streetAddressLine1,
            ),
            _Field(
              controller: _landmark,
              label: 'Landmark (optional)',
              hint: 'e.g. Opposite Metro Station',
            ),
            _Field(
              controller: _area,
              label: 'Area / locality',
              hint: 'e.g. Indiranagar',
              autofill: AutofillHints.sublocality,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Field(
                    controller: _city,
                    label: 'City',
                    hint: 'e.g. Bangalore',
                    autofill: AutofillHints.addressCity,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Field(
                    controller: _pincode,
                    label: 'Pincode',
                    hint: '560038',
                    keyboard: TextInputType.number,
                    digits: 6,
                    autofill: AutofillHints.postalCode,
                    last: true,
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(
                _error!,
                style: AppText.body(size: 13, color: AppColors.error),
              ),
            ],
            const SizedBox(height: 8),
            PageCard(
              color: AppColors.surfaceVariant,
              child: Text(
                'Customers see: ${_current.fullAddress}',
                style: AppText.body(
                  size: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PinCard extends StatelessWidget {
  const _PinCard({
    required this.latitude,
    required this.longitude,
    required this.locating,
    required this.onUseCurrent,
    required this.onOpenMaps,
  });

  final double? latitude;
  final double? longitude;
  final bool locating;
  final VoidCallback onUseCurrent;
  final VoidCallback onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final hasPin = latitude != null && longitude != null;
    return PageCard(
      color: AppColors.primaryLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIcons.mapPin,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPin ? 'Map pin set' : 'No map pin yet',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      hasPin
                          ? '${latitude!.toStringAsFixed(5)}, '
                                '${longitude!.toStringAsFixed(5)}'
                          : 'Stand in your studio and use your current '
                                'location.',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          PageButton(
            label: locating ? 'Finding you…' : 'Use my current location',
            icon: AppIcons.navigation,
            busy: locating,
            onPressed: onUseCurrent,
          ),
          const SizedBox(height: 10),
          PageButton(
            label: 'View in Google Maps',
            icon: AppIcons.map,
            outlined: true,
            onPressed: onOpenMaps,
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboard = TextInputType.streetAddress,
    this.digits,
    this.autofill,
    this.last = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType keyboard;
  final int? digits;
  final String? autofill;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: digits == null
            ? TextCapitalization.words
            : TextCapitalization.none,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        autofillHints: autofill == null ? null : [autofill!],
        inputFormatters: digits == null
            ? null
            : [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(digits),
              ],
        style: AppText.body(size: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: AppColors.surface,
        ),
      ),
    );
  }
}
