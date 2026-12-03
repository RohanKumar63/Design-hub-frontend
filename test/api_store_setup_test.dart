import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/core/media/media_picker.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/features/designer/store_setup/data/api_store_setup_repository.dart';
import 'package:flaunze/features/designer/store_setup/domain/store_setup_models.dart';
import 'package:flaunze/features/designer/store_setup/domain/store_setup_repository.dart';

PickedImage _jpeg(String name) => PickedImage(
  name: name,
  bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
);

void main() {
  late List<http.BaseRequest> requests;
  late Map<String, dynamic>? completed;
  var uploads = 0;
  var rejectComplete = false;
  var rejectPhone = false;
  var completeCalls = 0;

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
        if (path.endsWith('/service-images') ||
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
          completeCalls++;
          final sent = jsonDecode(r.body) as Map<String, dynamic>;
          if (rejectPhone &&
              (sent['basicInfo'] as Map).containsKey('phoneNumber')) {
            return json({
              'message': '"basicInfo.phoneNumber" is not allowed',
            }, 400);
          }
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
    rejectPhone = false;
    completeCalls = 0;
  });

  final draft = StoreSetupDraft(
    basicInfo: const StoreBasicInfo(
      brandName: 'Rohit Verma Couture',
      category: 'Bridal Wear',
      experience: '5–10 years',
      mobile: '9876543210',
      tagline: 'Handcrafted',
      studioAddress: 'Mumbai',
    ),
    services: [
      ServiceDraft(
        title: 'Bridal Lehenga',
        description: 'Hand-embroidered',
        priceInr: 45000,
        priceMaxInr: 60000,
        deliveryDays: 15,
        images: [_jpeg('a.jpg'), _jpeg('b.jpg')],
      ),
    ],
    portfolio: [
      PortfolioDraft(
        title: 'Bridal Couture',
        images: [for (var i = 0; i < 7; i++) _jpeg('p$i.jpg')],
      ),
      PortfolioDraft(title: 'Sarees', images: [_jpeg('s.jpg')]),
    ],
  );

  test('uploads photos, then completes the store with their ids', () async {
    await repo().publish(draft);
    // 1 collection upload, portfolio uploads (5 + 2, then 1), complete.
    // No banner: the portfolio is not the profile.
    expect(requests.length, 5);
    expect(requests[0].url.path, '/api/designer/setup/service-images');
    expect(requests[3].url.queryParameters['category'], 'Sarees');
    expect(requests.last.url.path, '/api/designer/setup/complete');
    expect(requests[1].url.queryParameters['category'], 'Bridal Couture');
    expect(completed!['basicInfo'], {
      'businessName': 'Rohit Verma Couture',
      'category': 'Bridal Wear',
      'yearsOfExperience': 5,
      'tagline': 'Handcrafted',
      'studioAddress': 'Mumbai',
      'phoneNumber': '+919876543210',
    });
    final service = (completed!['services'] as List).single as Map;
    expect(service['price'], '45000.00');
    // Same as Add / Edit Collection, so it reads back as 15 days.
    expect(service['deliveryTime'], '15 days');
    expect(service['images'], [
      {'imageId': 'img-0'},
      {'imageId': 'img-1'},
    ]);
    final portfolio = completed!['portfolio'] as List;
    expect(
      [for (final c in portfolio) (c as Map)['category']],
      ['Bridal Couture', 'Sarees'],
    );
    expect(((portfolio.first as Map)['images'] as List).length, 7);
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

  test('a server that refuses the phone still publishes the store', () async {
    rejectPhone = true;
    await repo().publish(draft);
    expect(completeCalls, 2);
    expect((completed!['basicInfo'] as Map).containsKey('phoneNumber'), false);
    expect(completed!['basicInfo']['businessName'], 'Rohit Verma Couture');
    // Photos were uploaded once, not again for the retry.
    expect(
      requests.where((r) => r.url.path.endsWith('/service-images')).length,
      1,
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

  test('rejectsServiceField handles Only service fields are allowed', () {
    const serviceErr = ApiException(400, 'Only service fields are allowed');
    expect(ApiStoreSetupRepository.rejectsServiceField(serviceErr), isTrue);
    expect(ApiStoreSetupRepository.rejectsPhone(serviceErr), isFalse);

    const phoneErr = ApiException(400, 'only these basic info fields are allowed');
    expect(ApiStoreSetupRepository.rejectsPhone(phoneErr), isTrue);
    expect(ApiStoreSetupRepository.rejectsServiceField(phoneErr), isFalse);
  });
}
