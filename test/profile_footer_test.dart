import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/features/user/designer_profile/presentation/widgets/profile_header.dart';

void main() {
  testWidgets('alone, Get Directions spans the screen and shows the distance', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ProfileFooter(
            withDirections: true,
            onDirections: () => taps++,
            onBook: null,
            distanceLabel: '3.2 km · ~ 12 min drive',
          ),
        ),
      ),
    );
    expect(find.text('3.2 km · ~ 12 min drive'), findsOneWidget);
    final screen = tester.getSize(find.byType(Scaffold)).width;
    expect(tester.getSize(find.byType(ProfileFooter)).width, screen);
    expect(
      tester.getSize(find.bySemanticsLabel(RegExp('^Get Directions'))).width,
      screen - 32,
    );
    await tester.tap(find.text('Get Directions'));
    expect(taps, 1);
  });
}
