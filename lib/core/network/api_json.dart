import 'api_client.dart';

/// Small readers for backend JSON. The README documents the request
/// bodies but not every response, so the readers accept the likely key
/// names (`id` / `serviceId`, `title` / `name`, …) and wrapped objects
/// (`{ "store": { … } }`). When a real response differs, fix the key lists
/// here, in one place.
extension type ApiMap(Map<String, dynamic> json) {
  /// `map[key]` when it is a map, else this map itself (unwraps
  /// `{ "store": {…} }`).
  ApiMap unwrap(String key) => switch (json[key]) {
    final Map<String, dynamic> inner => ApiMap(inner),
    _ => this,
  };

  Object? any(List<String> keys) {
    for (final k in keys) {
      final v = json[k];
      if (v != null) return v;
    }
    return null;
  }

  String str(List<String> keys, [String fallback = '']) => switch (any(keys)) {
    null => fallback,
    final String s => s,
    final v => '$v',
  };

  String? strOrNull(List<String> keys) {
    final s = str(keys);
    return s.isEmpty ? null : s;
  }

  /// Numbers may come as strings (`"45000.00"`).
  num number(List<String> keys) => switch (any(keys)) {
    final num n => n,
    final String s => num.tryParse(s) ?? 0,
    _ => 0,
  };

  List<ApiMap> list(List<String> keys) => [
    for (final e in (any(keys) as List?) ?? const [])
      if (e is Map<String, dynamic>) ApiMap(e),
  ];

  DateTime? date(List<String> keys) => DateTime.tryParse(str(keys))?.toLocal();
}

/// An uploaded image's id and the URL it is served from.
({String id, String url}) imageOf(ApiMap m) {
  final id = m.str(['imageId', 'id', 'fileName']);
  return (id: id, url: m.str(['url', 'imageUrl', 'path'], id));
}

/// The id at the end of a served URL
/// (`/api/designer/store/service-images/<id>?category=…` → `<id>`).
String imageIdFromUrl(String url) =>
    Uri.parse(url).pathSegments
        .lastWhere((s) => s.isNotEmpty, orElse: () => url);

/// [e]'s message when it is safe to show (the server's own words), else
/// [fallback].
String errorMessage(Object e, String fallback) =>
    e is ApiException ? e.message : fallback;
