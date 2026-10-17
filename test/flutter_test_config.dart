import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test file.
///
/// Mock data uses real photos on a CDN (`MockMedia`), so `AppImage` builds
/// cached network images. Their disk cache asks the platform for a folder,
/// which widget tests do not have: answer with a temp folder. Flutter tests
/// block real HTTP, so the downloads fail quietly and `AppImage` shows its
/// placeholder, which is what the tests and goldens expect.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cacheDir = Directory.systemTemp.createTempSync('designhub_test_cache');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => cacheDir.path,
      );
  await testMain();
}
