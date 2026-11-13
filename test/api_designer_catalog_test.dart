import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/features/designer/catalog/data/api_designer_catalog_repository.dart';

ApiDesignerCatalogRepository _repo(Object answer, [int status = 200]) =>
    ApiDesignerCatalogRepository(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((r) async {
          expect(r.url.path, '/api/categories');
          return http.Response(
            jsonEncode(answer),
            status,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

void main() {
  test('categories come from the admin list, in its order', () async {
    final names = await _repo({
      'categories': [
        {'id': 2, 'name': 'Ethnic Wear', 'isActive': true},
        {'id': 8, 'name': 'Sherwanis', 'isActive': true},
      ],
    }).loadCategories();
    expect(names, ['Ethnic Wear', 'Sherwanis']);
  });

  // Never a sample list: a server error is shown ("Could not load…").
  test('a failing call is reported, not replaced by a sample list', () {
    expect(
      _repo({'message': 'down'}, 503).loadCategories(),
      throwsA(isA<ApiException>()),
    );
  });
}
