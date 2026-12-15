import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import 'models.dart';

/// Thrown for anything that goes wrong talking to the website.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code, this.offline = false});

  final String message;
  final int? status;
  final String? code;
  final bool offline;

  bool get isUnauthorized => status == 401;
  bool get isRateLimited => status == 429;

  @override
  String toString() => 'ApiException($status, $code): $message';
}

/// Talks to the same endpoints the HM Maths website uses.
///
/// The website keeps the session in the `hm_session` cookie. A native app has no cookie jar,
/// so the token from the login route is sent back as that cookie on every request:
///   • `/api/rest/*`          → PostgREST (tables + RPCs), row-level security decides access
///   • `/api/video/<lesson>`  → YouTube id of a recording you may watch
///   • `/api/files/<bucket>`  → short-lived signed link to a private file (tutes, papers)
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl, this.onUnauthorized})
      : _http = client ?? http.Client(),
        baseUrl = (baseUrl ?? AppConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _http;
  final String baseUrl;
  final void Function()? onUnauthorized;
  String? token;

  static const _timeout = Duration(seconds: 25);

  Map<String, String> _headers({bool json = false}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Cookie': '${AppConfig.sessionCookie}=$token',
        'User-Agent': 'HMMathsApp/1.0 (Flutter)',
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query == null || query.isEmpty ? null : query);

  /// The user id inside the session token (the JWT `sub` claim).
  String? get userId {
    final t = token;
    if (t == null) return null;
    final parts = t.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return payload is Map ? payload['sub'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      final res = await call().timeout(_timeout);
      if (res.statusCode == 401 && token != null) onUnauthorized?.call();
      return res;
    } on SocketException {
      throw ApiException('offline', offline: true);
    } on TimeoutException {
      throw ApiException('timeout', offline: true);
    } on http.ClientException catch (e) {
      throw ApiException(e.message, offline: true);
    }
  }

  Never _fail(http.Response res) {
    String message = 'HTTP ${res.statusCode}';
    String? code;
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map) {
        message = '${body['message'] ?? body['error'] ?? message}';
        code = body['code']?.toString();
      }
    } catch (_) {}
    throw ApiException(message, status: res.statusCode, code: code);
  }

  dynamic _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) _fail(res);
    if (res.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  // ───────────── auth ─────────────

  /// Student sign-in. Needs `/api/mobile/student/login` on the website (see backend/README.md).
  Future<String> login(String identifier, String password) async {
    final res = await _send(() => _http.post(
          _uri('/api/mobile/student/login'),
          headers: _headers(json: true),
          body: jsonEncode({'identifier': identifier, 'password': password}),
        ));
    if (res.statusCode == 404) throw ApiException('login_route_missing', status: 404, code: 'login_route_missing');
    final body = _decode(res);
    final t = body is Map ? body['token'] as String? : null;
    if (t == null || t.isEmpty) throw ApiException('No session returned', status: res.statusCode);
    return t;
  }

  /// Revokes this session on the server (same route the website's Sign out uses).
  Future<void> logout() async {
    if (token == null) return;
    try {
      final req = http.Request('POST', _uri('/auth/logout'))
        ..followRedirects = false
        ..headers.addAll(_headers());
      await _http.send(req).timeout(_timeout);
    } catch (_) {
      // Signing out locally still works when offline.
    }
  }

  // ───────────── PostgREST ─────────────

  /// `GET /api/rest/<table>?select=…&<filters>` — filters use PostgREST syntax, e.g. `{'id': 'eq.123'}`.
  Future<List<Map<String, dynamic>>> select(String table, Map<String, String> query) async {
    final res = await _send(() => _http.get(_uri('/api/rest/$table', query), headers: _headers()));
    final body = _decode(res);
    if (body is! List) return const [];
    return body.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  /// `POST /api/rest/rpc/<fn>` with named arguments.
  Future<dynamic> rpc(String fn, [Map<String, dynamic> args = const {}]) async {
    final res = await _send(() => _http.post(_uri('/api/rest/rpc/$fn'), headers: _headers(json: true), body: jsonEncode(args)));
    return _decode(res);
  }

  // ───────────── files & video ─────────────

  /// YouTube id of a recording. 429 = too many recordings this hour.
  Future<String> videoId(String lessonId) async {
    final res = await _send(() => _http.get(_uri('/api/video/$lessonId'), headers: _headers()));
    final body = _decode(res);
    final id = body is Map ? body['id'] as String? : null;
    if (id == null) throw ApiException('not found', status: 404);
    return id;
  }

  /// Downloads a private file (tute PDF, paper). The website answers with a redirect to a signed link.
  Future<Uint8List> fileBytes(String bucket, String path) async {
    final req = http.Request('GET', _uri('/api/files/$bucket', {'path': path}))
      ..followRedirects = false
      ..headers.addAll(_headers());
    final first = await _send(() async => http.Response.fromStream(await _http.send(req)));
    Uri target;
    if (first.isRedirect || (first.statusCode >= 300 && first.statusCode < 400)) {
      final loc = first.headers['location'];
      if (loc == null) throw ApiException('No file link', status: first.statusCode);
      target = Uri.parse(baseUrl).resolve(loc);
    } else if (first.statusCode == 200) {
      return first.bodyBytes;
    } else {
      _fail(first);
    }
    final res = await _send(() => _http.get(target, headers: _headers()));
    if (res.statusCode != 200) _fail(res);
    return res.bodyBytes;
  }

  // ───────────── shortcuts used by several screens ─────────────

  Future<Profile> myProfile() async {
    final uid = userId;
    if (uid == null) throw ApiException('signed out', status: 401);
    final rows = await select('profiles', {
      'select': 'id,full_name,mobile,nic,al_year,attempt,town,school,district,student_id,role',
      'id': 'eq.$uid',
    });
    if (rows.isEmpty) {
      onUnauthorized?.call();
      throw ApiException('signed out', status: 401);
    }
    return Profile.fromJson(rows.first);
  }

  Future<void> logActivity() async {
    try {
      await rpc('log_activity');
    } catch (_) {}
  }
}
