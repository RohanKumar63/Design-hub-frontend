import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/store_location.dart';

/// "Use my current location" under an address field (designer sign-up,
/// store setup Basic Info). Reads the phone's GPS through
/// [StoreLocationRepository.detect] (asks for permission when needed) and
/// hands back the place: area, city, pincode and the map pin.
/// Failures show a message; nothing is filled.
class UseCurrentLocationButton extends StatefulWidget {
  const UseCurrentLocationButton({super.key, required this.onFound});

  final ValueChanged<StoreLocation> onFound;

  /// "Area, City Pincode" for an address field.
  static String addressOf(StoreLocation l) => [
    l.area,
    [l.city, l.pincode].where((s) => s.isNotEmpty).join(' '),
  ].where((s) => s.trim().isNotEmpty).join(', ');

  @override
  State<UseCurrentLocationButton> createState() =>
      _UseCurrentLocationButtonState();
}

class _UseCurrentLocationButtonState extends State<UseCurrentLocationButton> {
  bool _busy = false;

  Future<void> _locate() async {
    setState(() => _busy = true);
    try {
      final found = await Services.instance.storeLocation.detect(
        const StoreLocation(storeName: '', addressLine: '', area: '', city: ''),
      );
      if (mounted) widget.onFound(found);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StoreLocationException
                ? e.message
                : 'Could not find your location. Try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _busy ? null : _locate,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        ),
        icon: _busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const AppIcon(
                AppIcons.locateFixed,
                size: 16,
                color: AppColors.primary,
              ),
        label: Text(
          _busy ? 'Finding your location…' : 'Use my current location',
          style: AppText.body(
            size: 13,
            weight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
