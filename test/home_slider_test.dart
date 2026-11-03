import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/domain/discovery_models.dart';
import 'package:design_hub/features/user/discovery/presentation/widgets/home_cards.dart';

void main() {
  test('the home slides come from the home feed (admin content)', () async {
    final feed = await const MockDiscoveryRepository().loadHomeFeed(
      city: 'Bangalore',
    );
    expect(feed.heroSlides, hasLength(4));
  });

  test('a slide is read from the server answer', () {
    final s = HeroSlide.fromJson({
      'id': 7,
      'title': 'Festive Edit',
      'imageUrl': 'https://cdn.test/a.jpg',
      'styleId': 'sarees',
    });
    expect(s.id, '7');
    expect(s.buttonLabel, 'Explore Designers');
    expect(s.styleId, 'sarees');
  });

  testWidgets('shows the given slides; the button reports its slide', (
    tester,
  ) async {
    HeroSlide? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroCarouselBanner(
            slides: const [
              HeroSlide(
                id: 'a',
                title: 'Admin Slide',
                imageUrl: '',
                buttonLabel: 'Shop Sarees',
                styleId: 'sarees',
              ),
            ],
            onExplore: (s) => tapped = s,
          ),
        ),
      ),
    );
    expect(find.text('Admin Slide'), findsOneWidget);
    await tester.tap(find.text('Shop Sarees'));
    expect(tapped?.styleId, 'sarees');
    // Stop the auto-scroll timer.
    await tester.pumpWidget(const SizedBox());
  });
}
