import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/content/data/api_content_repository.dart';
import 'package:design_hub/features/designer/portfolio/data/api_designer_portfolio_repository.dart';
import 'package:design_hub/features/designer/profile/data/api_designer_profile_repository.dart';
import 'package:design_hub/features/designer/services/data/api_designer_service_repository.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/user/designer_profile/data/api_designer_repository.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_repository.dart';

/// A server like the README: the designer's own store after publishing.
ApiDesignerRepository _repo() {
  final api = ApiClient(
    baseUrl: 'https://api.test',
    client: MockClient((r) async {
      http.Response json(Object b, [int s = 200]) => http.Response(
        jsonEncode(b),
        s,
        headers: {'content-type': 'application/json'},
      );
      switch (r.url.path) {
        case '/api/designer/store':
          return json({
            'store': {
              'basicInfo': {
                'businessName': 'Rohit Verma Couture',
                'category': 'Bridal Wear',
                'yearsOfExperience': 8,
                'tagline': 'Handcrafted bridal',
                'studioAddress': '404 Fashion Boulevard, Mumbai',
              },
              'services': [
                {
                  'id': 1,
                  'title': 'Bridal Lehenga',
                  'description': 'Hand embroidered',
                  'price': '45000.00',
                  'deliveryTime': '15 days',
                  'images': [
                    {'imageId': 'a.webp', 'url': '/api/x/a.webp'},
                  ],
                },
              ],
              'portfolio': [
                {
                  'id': 7,
                  'category': 'Lehengas',
                  'images': [
                    {'imageId': 'p.webp', 'url': '/api/x/p.webp'},
                  ],
                },
              ],
            },
          });
        case '/api/designer/profile':
          return json({
            'profile': {
              'fullName': 'Rohit Verma',
              'displayName': 'Rohit Verma Couture',
              'profession': 'Master Couturier',
              'bio': 'Zardozi and silk.',
            },
          });
        case '/api/designer/store/posts':
          return json({
            'posts': [
              {'id': 1, 'caption': 'New'},
            ],
          });
        case '/api/stores/15/social':
          return json({'designerId': 15, 'followerCount': 128});
      }
      return json({'message': 'Route not found'}, 404);
    }),
  );
  final store = ApiDesignerStore(api);
  return ApiDesignerRepository(
    store: store,
    profile: ApiDesignerProfileRepository(api),
    services: ApiDesignerServiceRepository(store),
    portfolio: ApiDesignerPortfolioRepository(store),
    content: ApiContentRepository(store),
  );
}

void main() {
  setUp(() {
    Session.signIn(
      const SignedInUser(
        id: '15',
        role: UserRole.designer,
        fullName: 'Rohit Verma',
        email: 'rohitcouture@gmail.com',
        city: 'Mumbai',
        designerId: '15',
      ),
    );
  });
  tearDown(Session.signOut);

  test(
    'the published store opens from the server, not "no longer available"',
    () async {
      final p = await _repo().loadProfile('15');
      expect(p.name, 'Rohit Verma Couture');
      expect(p.tagline, 'Handcrafted bridal');
      expect(p.address, '404 Fashion Boulevard, Mumbai');
      expect(p.categories, ['Bridal Wear']);
      expect(p.bio, 'Zardozi and silk.');
      expect(p.services.single.title, 'Bridal Lehenga');
      expect(p.services.single.price, 45000);
      expect(p.portfolio.single.title, 'Lehengas');
      expect(p.postCount, 1);
      expect(p.followerCount, 128);
      expect(p.owner!.experienceYears, 8);
    },
  );

  test('another store without a public endpoint is "not found"', () async {
    await expectLater(
      _repo().loadProfile('99'),
      throwsA(isA<DesignerNotFoundException>()),
    );
  });
}
