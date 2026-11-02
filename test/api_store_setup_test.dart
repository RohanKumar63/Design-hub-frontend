import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/features/designer/store_setup/data/api_store_setup_repository.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_models.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_repository.dart';

PickedImage _jpeg(String name) => PickedImage(
  name: name,
  bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
);

void main() {
  late List<http.BaseRequest> requests;
  late Map<String, dynamic>? completed;
  var uploads = 0;
  var rejectComplete = false;

  ApiStoreSetupRepository repo() => ApiStoreSetupRepository(
    ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        requests.add(r);
        http.Response json(Object b, [int s = 200]) => http.Response(
          jsonEncode(b),
          s,
          headers: {'content-type': 'application/json'},
        );
        final path = r.url.path;
        if (path.endsWith('/collection-images') ||
            path.endsWith('/portfolio/images')) {
          // Multipart: count the files by their part headers.
          final body = latin1.decode(r.bodyBytes);
          final files = 'filename='.allMatches(body).length;
          expect(body, contains('name="images"'));
          expect(body, contains('content-type: image/jpeg'));
          return json({
            'images': [
              for (var i = 0; i < files; i++) {'imageId': 'img-${uploads++}'},
            ],
          }, 201);
        }
        if (path == '/api/designer/setup/complete') {
          if (rejectComplete) {
            return json({'message': 'Price must be a positive amount'}, 400);
          }
          completed = jsonDecode(r.body) as Map<String, dynamic>;
          return json({'setupCompleted': true}, 201);
        }
        if (path == '/api/auth/designer/me') {
          return json({
            'user': {'setupRequired': true},
          });
        }
        return json({'message': 'Not found'}, 404);
      }),
    ),
  );

  setUp(() {
    requests = [];
    completed = null;
    uploads = 0;
    rejectComplete = false;
  });

  final draft = StoreSetupDraft(
    basicInfo: const StoreBasicInfo(
      brandName: 'Rohit Verma Couture',
      category: 'Bridal Wear',
      experience: '5–10 years',
      tagline: 'Handcrafted',
      studioAddress: 'Mumbai',
    ),
    services: [
      ServiceDraft(
        title: 'Bridal Lehenga',
        description: 'Hand-embroidered',
        priceInr: 45000,
        priceMaxInr: 60000,
        deliveryTime: '15-20 days',
        images: [_jpeg('a.jpg'), _jpeg('b.jpg')],
      ),
    ],
    portfolio: [for (var i = 0; i < 7; i++) _jpeg('p$i.jpg')],
  );

  test('uploads photos, then completes the store with their ids', () async {
    await repo().publish(draft);
    // 1 collection upload + 2 portfolio uploads (5 + 2), then complete.
    expect(requests.length, 4);
    expect(requests[1].url.queryParameters['category'], 'Bridal Wear');
    expect(completed!['basicInfo'], {
      'businessName': 'Rohit Verma Couture',
      'category': 'Bridal Wear',
      'yearsOfExperience': 5,
      'tagline': 'Handcrafted',
      'studioAddress': 'Mumbai',
    });
    final service = (completed!['collections'] as List).single as Map;
    expect(service['price'], '45000.00');
    expect(service['images'], [
      {'imageId': 'img-0'},
      {'imageId': 'img-1'},
    ]);
    final portfolio = (completed!['portfolio'] as List).single as Map;
    expect((portfolio['images'] as List).length, 7);
  });

  test('the server message is shown when publishing fails', () async {
    rejectComplete = true;
    expect(
      () => repo().publish(draft),
      throwsA(
        isA<StoreSetupException>().having(
          (e) => e.message,
          'message',
          'Price must be a positive amount',
        ),
      ),
    );
  });

  test('a newly approved designer needs store setup', () async {
    expect(await repo().needsSetup(), isTrue);
  });

  test('experience ranges become whole years', () {
    expect(ApiStoreSetupRepository.yearsOf('Less than 1 year'), 0);
    expect(ApiStoreSetupRepository.yearsOf('3–5 years'), 3);
    expect(ApiStoreSetupRepository.yearsOf('10+ years'), 10);
  });
}
