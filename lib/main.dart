import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/di/services.dart';
import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'core/content/app_banners.dart';
import 'core/location/device_location.dart';
import 'core/widgets/app_frame.dart';
import 'features/reels/presentation/widgets/reel_video.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Fire and forget: screens use bundled banners until (and unless) the
  // backend returns overrides.
  AppBanners.refresh(Services.instance.banners);
  // Real GPS in the app; tests keep the fake that is the default.
  DeviceLocation.instance = const GeolocatorDeviceLocation();
  // Reels play their videos in the app (tests keep the poster only).
  ReelVideo.enabled = true;
  if (kDebugMode) _labelErrors();
  runApp(const DesignHubApp());
}

/// Debug only: after Flutter's normal report, prints every error again as a
/// short block starting with "### DESIGNHUB ERROR", with the app's own stack
/// lines. Follow-on errors are otherwise cut to one line ("Another exception
/// was thrown"), which hides where the first one came from.
void _labelErrors() {
  final present = FlutterError.onError;
  var count = 0;
  FlutterError.onError = (details) {
    present?.call(details);
    final frames = details.stack
        .toString()
        .split('\n')
        .where((line) => line.contains('package:design_hub/'))
        .take(8)
        .join('\n');
    debugPrint(
      '### DESIGNHUB ERROR ${++count}: ${details.exceptionAsString()}\n'
      '### while: ${details.context?.toDescription() ?? '-'}\n'
      '### in: ${details.library ?? '-'}\n'
      '${frames.isEmpty ? '### (no app frames)' : frames}\n'
      '### END',
    );
  };
}

class DesignHubApp extends StatelessWidget {
  const DesignHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DesignHub',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
      // Phone-width column on tablets and in landscape.
      builder: (context, child) => AppFrame(child: child!),
    );
  }
}
