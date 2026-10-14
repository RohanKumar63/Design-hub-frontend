import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'main_flow.dart';

/// Runs on an emulator or a phone:
///
/// ```
/// flutter test integration_test/app_test.dart --dart-define=USE_MOCK=true
/// ```
///
/// The same flow also runs without a device in
/// `test/main_flow_host_test.dart`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'open app → login → home → search → store → book → logout',
    runMainUserFlow,
  );
}
