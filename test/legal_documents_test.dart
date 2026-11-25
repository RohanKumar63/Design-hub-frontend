import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/features/legal/data/legal_texts.dart';
import 'package:design_hub/features/legal/domain/legal.dart';
import 'package:design_hub/features/legal/presentation/legal_screen.dart';

void main() {
  setUp(() => Services.instance = Services.mock());

  test('customers and designers each have their own two documents', () {
    expect(LegalDoc.fromSlug('terms'), LegalDoc.terms);
    expect(LegalDoc.fromSlug('privacy'), LegalDoc.privacy);
    expect(LegalDoc.fromSlug('designer-terms'), LegalDoc.designerTerms);
    expect(LegalDoc.fromSlug('designer-privacy'), LegalDoc.designerPrivacy);
    for (final doc in LegalDoc.values) {
      final d = LegalTexts.of(doc);
      expect(d.sections, isNotEmpty);
      final text = d.sections.map((s) => s.body).join();
      expect(text, contains('help@flaunze.com'), reason: doc.slug);
      expect(
        d.sections.first.heading,
        doc.forDesigners ? 'For Designers' : 'For Customers',
      );
    }
    String all(List<({String heading, String body})> s) =>
        s.map((e) => '${e.heading} ${e.body}').join(' ');
    expect(all(LegalTexts.customerTerms), contains('1 coin'));
    expect(all(LegalTexts.designerTerms), contains('14. Fees'));
    expect(all(LegalTexts.customerPrivacy), contains('12 months'));
    expect(all(LegalTexts.designerPrivacy), contains('GST'));
  });

  testWidgets('the legal page shows the chosen document', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LegalScreen(doc: LegalDoc.designerTerms)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('For Designers'), findsOneWidget);
    expect(find.text('1. Using Flaunze'), findsOneWidget);
  });
}
