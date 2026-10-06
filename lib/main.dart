import 'package:flutter/material.dart';

import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'core/content/app_banners.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Fire and forget: screens use bundled banners until (and unless) the
  // backend returns overrides.
  // TODO(confirm): swap MockBannerRepository for the real one.
  AppBanners.refresh(const MockBannerRepository());
  runApp(const DesignHubApp());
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
    );
  }
}
