import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// iOS-style status bar (Figma node 94:32).
class StatusBar extends StatelessWidget {
  const StatusBar({super.key});

  static const Color _textColor = Color(0xFF0C231C);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '9:41',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset('assets/icons/ios_signal.svg', width: 20, height: 20),
              const SizedBox(width: 5),
              SvgPicture.asset('assets/icons/ios_wifi_signal.svg', width: 20, height: 20),
              const SizedBox(width: 5),
              SvgPicture.asset('assets/icons/ios_battery_full.svg', width: 28, height: 20),
            ],
          ),
        ],
      ),
    );
  }
}
