import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../session/session.dart';
import '../session/session_store.dart';

/// One file for [ApiClient.upload]: picked image bytes, or a file on disk
/// (videos are too large to hold in memory). The backend checks the type,
/// so it is sent from the file's first bytes / extension.
class UploadFile {
  const UploadFile.bytes(this.name, List<int> this.bytes) : path = null;
  const UploadFile.path(this.name, String this.path) : bytes = null;

  final String name;
  final List<int>? bytes;
  final String? path;

  MediaType get contentType {
    final b = bytes;
    if (b != null && b.length > 3) {
      if (b[0] == 0xFF && b[1] == 0xD8) return MediaType('image', 'jpeg');
      if (b[0] == 0x89 && b[1] == 0x50) return MediaType('image', 'png');
    }
    final ext = name.toLowerCase().split('.').last;
    return switch (ext) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'mp4' => MediaType('video', 'mp4'),
      'webm' => MediaType('video', 'webm'),
      _ => MediaType('application', 'octet-stream'),
    };
  }

  Future<http.MultipartFile> toMultipart(String field) async {
    final b = bytes;
    if (b != null) {
      return http.MultipartFile.fromBytes(
        field,
        b,
        filename: name,
        contentType: contentType,
      );
    }
    return http.MultipartFile.fromPath(
      field,
      path!,
      filename: name,
      contentType: contentType,
    );
  }
}

/// A failed backend call. [message] is the server's own `{ "message" }`
/// (safe to show) or a friendly fallback; [status] 0 = no answer at all
/// (offline, timeout).
class ApiException implements Exception {
  const ApiException(this.status, this.message, {this.body});

  final int status;
  final String message;

  /// The whole error JSON (e.g. `approvalStatus` on a 403 designer login).
  final Map<String, dynamic>? body;

  bool get isOffline => status == 0;

  @override
  String toString() => message;
}

/// Every call to the Flaunze API goes through here (see
/// BACKEND_GUIDE.md):
/// - JSON in and out; errors become [ApiException] with the server's
///   message;
/// - `Authorization: Bearer <access token>` from [Session];
/// - the 15-minute access token expired (401) → one quiet
///   `POST /api/auth/refresh` with the refresh cookie, then the call is
///   retried; a refused refresh signs the user out;
/// - the refresh token arrives as an HttpOnly cookie (`Set-Cookie:
///   refreshToken=…`). A phone has no cookie jar, so it is read from the
///   header, kept in secure storage with the login and sent back as a
///   `Cookie` header;
/// - `ngrok-skip-browser-warning` so a free ngrok tunnel never answers
///   with its warning page.
class ApiClient {
  ApiClient({String? baseUrl, http.Client? client})
    : baseUrl = _trim(baseUrl ?? ApiConfig.baseUrl),
      _http = client ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  static const _timeout = Duration(seconds: 30);

  /// Shown when the API's tunnel / server is not running.
  static const serverOffline =
      'The server is offline right now. Please try again in a few minutes.';

  /// One refresh at a time: calls that fail together wait for the same one.
  Future<bool>? _refreshing;

  static String _trim(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  Uri uri(String path, [Map<String, String>? query]) => Uri.parse(
    '$baseUrl$path',
  ).replace(queryParameters: query == null || query.isEmpty ? null : query);

  /// Headers for a signed-in request (also for images / videos, which the
  /// backend only serves with the login token).
  Map<String, String> authHeaders([String? token]) => {
    if (baseUrl.contains('ngrok')) 'ngrok-skip-browser-warning': 'true',
    if ((token ?? Session.accessToken) case final t?)
      'Authorization': 'Bearer $t',
  };

  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
    String? token,
  }) => _json('GET', path, query: query, auth: auth, token: token);

  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _json('POST', path, body: body ?? const {}, auth: auth);

  Future<dynamic> put(String path, {Object? body}) =>
      _json('PUT', path, body: body ?? const {});

  Future<dynamic> patch(String path, {Object? body}) =>
      _json('PATCH', path, body: body ?? const {});

  Future<dynamic> delete(String path, {Object? body, String? token}) =>
      _json('DELETE', path, body: body, token: token);

  /// [post] for the login calls: also returns the refresh token from the
  /// `Set-Cookie` header.
  Future<(Map<String, dynamic>, String?)> postForSession(
    String path,
    Object body, {
    String? cookie,
    Map<String, String>? headers,
  }) async {
    final r = await _send(
      'POST',
      uri(path),
      body: body,
      token: null,
      cookie: cookie,
      headers: headers,
    );
    final json = _decode(r);
    if (json is! Map<String, dynamic>) {
      // A proxy or offline page (HTML) instead of the API's JSON.
      throw ApiException(
        r.statusCode,
        'The server sent an unexpected answer. Please try again.',
      );
    }
    return (json, refreshCookieOf(r));
  }

  /// Uploads files as `multipart/form-data`, all under [field].
  Future<dynamic> upload(
    String path,
    String field,
    List<UploadFile> files, {
    String method = 'POST',
    Map<String, String>? query,
  }) async {
    Future<http.Response> once() async {
      final req = http.MultipartRequest(method, uri(path, query))
        ..headers.addAll(authHeaders());
      for (final f in files) {
        req.files.add(await f.toMultipart(field));
      }
      return _guard(() async {
        final s = await _http.send(req).timeout(const Duration(minutes: 2));
        return http.Response.fromStream(s);
      });
    }

    var r = await once();
    if (r.statusCode == 401 && await _refresh()) r = await once();
    return _decode(r);
  }

  Future<dynamic> _json(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
    String? token,
  }) async {
    final u = uri(path, query);
    var r = await _send(
      method,
      u,
      body: body,
      token: auth ? (token ?? Session.accessToken) : null,
    );
    if (auth &&
        token == null &&
        r.statusCode == 401 &&
        !_isPasswordError(r) &&
        await _refresh()) {
      r = await _send(method, u, body: body, token: Session.accessToken);
    }
    return _decode(r);
  }

  static bool _isPasswordError(http.Response r) {
    if (r.body.isEmpty) return false;
    try {
      final json = jsonDecode(utf8.decode(r.bodyBytes));
      if (json is Map<String, dynamic>) {
        final msg = (json['message'] as String? ?? '').toLowerCase();
        return msg.contains('password');
      }
    } catch (_) {}
    return false;
  }

  Future<http.Response> _send(
    String method,
    Uri u, {
    Object? body,
    String? token,
    String? cookie,
    Map<String, String>? headers,
  }) {
    final req = http.Request(method, u)
      ..headers.addAll({
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        if (headers != null) ...headers,
        'Authorization': ?(token == null ? null : 'Bearer $token'),
        'Cookie': ?(cookie == null ? null : 'refreshToken=$cookie'),
      });
    if (body != null) {
      req
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    return _guard(() async {
      final s = await _http.send(req).timeout(_timeout);
      return http.Response.fromStream(s);
    });
  }

  static Future<http.Response> _guard(
    Future<http.Response> Function() call,
  ) async {
    try {
      return await call();
    } on TimeoutException {
      throw const ApiException(
        0,
        'The server is taking too long. Please try again.',
      );
    } on SocketException {
      // Also thrown when the phone is online but the server's address
      // cannot be reached (wrong / old API_BASE_URL, server down).
      throw const ApiException(
        0,
        'Could not connect to the server. Check your internet connection '
        'and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Could not reach the server. Please try again.',
      );
    }
  }

  /// Rotates the tokens with the saved refresh cookie. `false` = the login
  /// is over (the user was signed out).
  Future<bool> _refresh() {
    // A guest has no login to refresh: a route that needs one just fails
    // (the screens ask them to log in), never signs them out.
    if (Session.isGuest) return Future.value(false);
    return _refreshing ??= _refreshOnce();
  }

  Future<bool> _refreshOnce() async {
    try {
      final tokens = await refreshTokens(Session.refreshToken);
      if (tokens == null) {
        if (Session.isSignedIn) Session.signOut();
        return false;
      }
      Session.updateTokens(tokens);
      return true;
    } on ApiException {
      return false; // offline: keep the login, the call just fails
    } finally {
      _refreshing = null;
    }
  }

  /// `POST /api/auth/refresh`. `null` = refused (expired, revoked, reused);
  /// throws [ApiException] when the server cannot be reached.
  Future<AuthTokens?> refreshTokens(String? refreshToken) async {
    if (refreshToken == null || refreshToken.isEmpty) return null;
    final r = await _send(
      'POST',
      uri('/api/auth/refresh'),
      body: const {},
      cookie: refreshToken,
    );
    if (r.statusCode == 401 || r.statusCode == 403) return null;
    final json = _decode(r) as Map<String, dynamic>;
    return AuthTokens(
      accessToken: json['accessToken'] as String,
      // Rotated on every refresh; the old one must never be sent again.
      refreshToken: refreshCookieOf(r) ?? refreshToken,
    );
  }

  /// `POST /api/auth/logout`: ends the session family on the server.
  Future<void> logout(AuthTokens tokens) async {
    if (tokens.refreshToken.isEmpty) return;
    await _send(
      'POST',
      uri('/api/auth/logout'),
      body: const {},
      cookie: tokens.refreshToken,
    );
  }

  static final _cookie = RegExp(r'refreshToken=([^;,\s]*)');

  static String? refreshCookieOf(http.Response r) {
    final header = r.headers['set-cookie'];
    if (header == null) return null;
    final value = _cookie.firstMatch(header)?.group(1);
    return value == null || value.isEmpty ? null : value;
  }

  static dynamic _decode(http.Response r) {
    dynamic json;
    if (r.body.isNotEmpty) {
      try {
        json = jsonDecode(utf8.decode(r.bodyBytes));
      } on FormatException {
        json = null;
      }
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return json;
    // ngrok's own page (ERR_NGROK_3200 "endpoint offline", 3004, 8012…):
    // the tunnel or the backend behind it is not running. Status 0 (no
    // answer), not ngrok's 404: callers read a 404 as "route not built
    // yet" and would show an empty screen instead of the outage.
    if (json == null && r.body.contains('ERR_NGROK')) {
      throw const ApiException(0, serverOffline);
    }
    final map = json is Map<String, dynamic> ? json : null;
    throw ApiException(
      r.statusCode,
      (map?['message'] as String?) ?? _fallback(r.statusCode),
      body: map,
    );
  }

  static String _fallback(int status) => switch (status) {
    401 => 'Your session has expired. Please log in again.',
    403 => 'You do not have access to this.',
    404 => 'Not found.',
    413 => 'This file is too large.',
    429 => 'Too many attempts. Please wait a few minutes and try again.',
    >= 500 => 'Something went wrong on our side. Please try again.',
    _ => 'Something went wrong. Please try again.',
  };
}
