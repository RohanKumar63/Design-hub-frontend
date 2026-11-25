import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/core/widgets/photo_viewer.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_profile.dart';
import 'package:design_hub/features/user/designer_profile/presentation/widgets/service_detail_dialog.dart';

void main() {
  const photos = ['assets/a.png', 'assets/b.png', 'assets/c.png'];

  testWidgets('opens at the tapped photo; swipe, then close', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPhotoViewer(
              context,
              photos: photos,
              initialIndex: 1,
              title: 'Bridal',
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Bridal'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Next photo'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    // Last photo: no "next".
    expect(find.bySemanticsLabel('Next photo'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewer), findsNothing);
  });

  testWidgets('tapping a collection photo opens it full screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ServiceDetailDialog(
            service: DesignerService(
              id: 's1',
              title: 'Bridal Lehenga',
              imageUrl: null,
              price: 15000,
              turnaroundDays: 20,
              photoUrls: photos,
            ),
            canBook: false,
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('View photo 1 full screen'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewer), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
  });
}
