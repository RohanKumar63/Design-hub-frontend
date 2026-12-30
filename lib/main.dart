import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'app/di/services.dart';
import 'app/router/app_router.dart';
import 'app/router/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'core/content/app_banners.dart';
import 'core/config/api_config.dart';
import 'core/config/app_features.dart';
import 'core/location/device_location.dart';
import 'core/network/network_status.dart';
import 'core/notifications/push_notifications.dart';
import 'core/session/session.dart';
import 'core/session/session_store.dart';
import 'core/state/data_refresh.dart';
import 'core/widgets/app_frame.dart';
import 'core/widgets/app_messenger.dart';
import 'features/designer/store_setup/data/store_setup_draft_store.dart';
import 'features/user/account/data/api_user_account_repository.dart';
import 'features/user/rewards/data/mock_wallet_repository.dart';
import 'core/widgets/offline_banner.dart';
import 'core/widgets/splash_gate.dart';
import 'features/reels/presentation/widgets/reel_video.dart';
import 'features/reporting/presentation/block_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Which data this build uses (tool/build_apk.ps1 mock | real).
  debugPrint('Flaunze: ${ApiConfig.dataModeLabel}');
  await _restoreLogin();
  await PushNotifications.instance.init();
  // Feature switches (booking on / off): last saved answer first, then ask
  // the backend now and every time the app comes back to the foreground,
  // so a feature can be turned on without an app update.
  await AppFeatures.instance.restore();
  unawaited(AppFeatures.instance.refresh(Services.instance.appConfig));
  // Fire and forget: screens use bundled banners until (and unless) the
  // backend returns overrides.
  AppBanners.refresh(Services.instance.banners);
  // Real GPS in the app; tests keep the fake that is the default.
  DeviceLocation.instance = const GeolocatorDeviceLocation();
  // Notice when the phone goes offline / comes back (photos retry);
  // tests keep the always-online default.
  NetworkStatus.instance = NetworkStatus()..start();
  AppLifecycleListener(
    onResume: () {
      NetworkStatus.instance.checkNow();
      unawaited(AppFeatures.instance.refresh(Services.instance.appConfig));
      unawaited(PushNotifications.instance.syncIfNeeded());
      DataRefresh.instance.trigger();
    },
  );
  // Reels play their videos in the app (tests keep the poster only).
  ReelVideo.enabled = true;
  if (kDebugMode) _labelErrors();
  runApp(const FlaunzeApp());
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => PushNotifications.instance.handlePendingLaunchNavigation(),
  );
  unawaited(_confirmLogin());
}

/// Stay signed in across restarts: the login saved on the phone (encrypted)
/// is put back before the first screen, so a signed-in user opens on Home.
Future<void> _restoreLogin() async {
  Session.store = SecureSessionStore();
  // Backend: logout also ends the session on the server and detaches push token.
  if (!ApiConfig.useMockData) {
    Session.revokeHooks.add(PushNotifications.instance.unregisterToken);
    Session.revokeHooks.add(Services.apiClient.logout);
  }
  Session.signOutHooks.addAll([
    // Nothing of the previous account stays on the phone or in memory.
    () => DefaultCacheManager().emptyCache(),
    () async => PaintingBinding.instance.imageCache.clear(),
    () async => MockWalletRepository.reset(),
    () async => BlockedStoresStore.instance.clearMemory(),
    StoreSetupDraftStore.clear,
    () async => Services.instance = ApiConfig.useMockData
        ? Services.mock()
        : Services.api(),
  ]);
  await Session.restore();
  if (!ApiConfig.useMockData) {
    await ApiUserAccountRepository.restoreLocalAvatar();
  }
  await BlockedStoresStore.instance.ensureLoaded();
}

/// After the first frame: asks the server whether the saved login is still
/// valid. Revoked (logged out elsewhere, password changed, account gone) →
/// sign out and show Welcome. No network → keep the saved login.
Future<void> _confirmLogin() async {
  final saved = Session.user;
  if (saved == null) return;
  try {
    final fresh = await Services.instance.auth
        .resumeSession(saved)
        .timeout(const Duration(seconds: 15));
    if (Session.user?.id != saved.id) return; // changed meanwhile
    if (fresh == null) {
      Session.signOut();
      appRouter.go(AppRoutes.welcome);
    } else {
      Session.refreshProfile(fresh);
    }
  } catch (_) {
    // Offline or server down: carry on with the saved login.
  }
}

/// Debug only: after Flutter's normal report, prints every error again as a
/// short block starting with "### FLAUNZE ERROR", with the app's own stack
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
        .where((line) => line.contains('package:flaunze/'))
        .take(8)
        .join('\n');
    debugPrint(
      '### FLAUNZE ERROR ${++count}: ${details.exceptionAsString()}\n'
      '### while: ${details.context?.toDescription() ?? '-'}\n'
      '### in: ${details.library ?? '-'}\n'
      '${frames.isEmpty ? '### (no app frames)' : frames}\n'
      '### END',
    );
  };
}

class FlaunzeApp extends StatelessWidget {
  const FlaunzeApp({super.key, this.showSplash = true});

  /// The opening logo animation (`false` in tests).
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Flaunze',
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
      // Phone-width column on tablets and in landscape; the logo animation
      // plays over the first page while it loads.
      builder: (context, child) => SplashGate(
        enabled: showSplash,
        child: OfflineBanner(child: AppFrame(child: child!)),
      ),
    );
  }
}
