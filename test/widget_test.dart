import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/main.dart';

void main() {
  testWidgets('renders status bar', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('9:41'), findsOneWidget);
  });
}
