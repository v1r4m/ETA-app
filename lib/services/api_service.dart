import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/place.dart';
import '../models/trip.dart';
import 'storage_service.dart';

class ApiService {
  final StorageService _storageService;

  static const String _fallbackKakaoRestKey = '83e41957a622e4ea775f38a4a7cd8c41';
  static const String _autoPassword = 'eta_pass_secure_123';

  /// Guards the silent auto-auth so parallel calls share one signup/login
  /// instead of racing each other into duplicate sessions.
  Future<void>? _sessionSetup;

  ApiService(this._storageService);

  String get _baseUrl => _storageService.getServerUrl();

  Future<Map<String, String>> _getHeaders() async {
    await _ensureDeviceSession();
    return _rawHeaders();
  }

  Future<void> _ensureDeviceSession() {
    return _sessionSetup ??= _runDeviceSession().whenComplete(() {
      _sessionSetup = null;
    });
  }

  Future<void> _runDeviceSession() async {
    final cookie = await _storageService.getSessionCookie();
    if (cookie != null && cookie.isNotEmpty) return;

    final deviceId = _storageService.getDeviceId();
    // Sanitize username for backend rules (must be at least 3 chars)
    final autoUser = 'dev_${deviceId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}';

    try {
      var res = await signup(autoUser, _autoPassword);
      if (res['success'] != true) {
        res = await login(autoUser, _autoPassword);
      }
      if (res['success'] != true) {
        debugPrint('Silent auto-auth failed: ${res['error']}');
        return;
      }
      // Auto register the device under this session
      await http.post(
        Uri.parse('$_baseUrl/devices'),
        headers: await _rawHeaders(),
        body: jsonEncode({'device_id': deviceId, 'label': _storageService.getDeviceLabel()}),
      );
    } catch (e) {
      debugPrint('Silent auto-auth error: $e');
    }
  }

  Future<Map<String, String>> _rawHeaders() async {
    final cookie = await _storageService.getSessionCookie();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (cookie != null && cookie.isNotEmpty) {
      headers['Cookie'] = cookie;
    }
    return headers;
  }

  /// Runs [call] with an authenticated header set, and on 401/403 drops the
  /// stale cookie, re-establishes the device session and retries once.
  Future<http.Response> _authed(
    Future<http.Response> Function(Map<String, String> headers) call,
  ) async {
    var response = await call(await _getHeaders());
    if (response.statusCode == 401 || response.statusCode == 403) {
      await _storageService.clearSessionCookie();
      response = await call(await _getHeaders());
    }
    return response;
  }

  Future<bool> _updateCookieFromResponse(http.Response response) async {
    final rawCookie = response.headers['set-cookie'];
    if (rawCookie == null || rawCookie.isEmpty) return false;

    // Flask sends `session=<value>; Expires=...; HttpOnly; Path=/`. The Expires
    // date contains commas, so pick the session pair by name instead of
    // splitting on `,` when several cookies are folded into one header.
    final match = RegExp(r'(?:^|[,;]\s*)(session=[^;,\s]+)').firstMatch(rawCookie);
    final cookie = match != null
        ? match.group(1)!
        : (rawCookie.contains(';') ? rawCookie.split(';').first : rawCookie).trim();

    if (cookie.isEmpty) return false;
    await _storageService.setSessionCookie(cookie);
    return true;
  }

  /// Posts a urlencoded form **without following redirects** — the Flask login
  /// flow answers 302 and only that response carries `Set-Cookie`. Letting the
  /// http client follow the redirect throws the session cookie away.
  Future<http.Response> _postForm(String path, Map<String, String> fields) async {
    final request = http.Request('POST', Uri.parse('$_baseUrl$path'))
      ..followRedirects = false
      ..headers['Content-Type'] = 'application/x-www-form-urlencoded'
      ..bodyFields = fields;

    final streamed = await request.send();
    return http.Response.fromStream(streamed);
  }

  // --- Auth ---

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await _postForm('/login', {
      'username': username,
      'password': password,
    });

    final gotCookie = await _updateCookieFromResponse(response);

    // 302/303 = credentials accepted (redirect to /start). A 200 means the
    // login page was re-rendered, i.e. the login did not go through.
    if (gotCookie || response.statusCode == 302 || response.statusCode == 303) {
      await _storageService.setAuthUsername(username);
      return {'success': true};
    }
    return {'success': false, 'error': '아이디 또는 비밀번호가 올바르지 않습니다.'};
  }

  Future<Map<String, dynamic>> signup(String username, String password) async {
    final response = await _postForm('/signup', {
      'username': username,
      'password': password,
    });

    final gotCookie = await _updateCookieFromResponse(response);

    if (gotCookie || response.statusCode == 302 || response.statusCode == 303) {
      await _storageService.setAuthUsername(username);
      return {'success': true};
    }

    String msg = '회원가입 실패 (${response.statusCode})';
    if (response.statusCode == 409) msg = '이미 쓰이는 아이디예요.';
    if (response.statusCode == 400) msg = '아이디 3자·비밀번호 6자 이상이어야 해요.';
    return {'success': false, 'error': msg};
  }

  Future<void> logout() async {
    try {
      final headers = await _rawHeaders();
      await http.get(Uri.parse('$_baseUrl/logout'), headers: headers);
    } catch (_) {}
    await _storageService.clearSessionCookie();
  }

  // --- Place Search ---

  /// Keyword search alone misses addresses: for "심곡로 87" Kakao picks one
  /// region with that road name (인천) and drops the rest (용인 수지). So an
  /// address search runs alongside it, and its hits (named after the building
  /// when there is one) come first.
  Future<List<Place>> searchPlaces(String query, {double? lat, double? lon}) async {
    if (query.trim().isEmpty) return [];

    final results = await Future.wait([
      _searchAddress(query, lat: lat, lon: lon),
      _searchKeyword(query, lat: lat, lon: lon),
    ]);

    final merged = <Place>[];
    for (final place in [...results[0], ...results[1]]) {
      final dup = merged.any((p) =>
          p.placeName.replaceAll(' ', '') == place.placeName.replaceAll(' ', '') &&
          (p.lat - place.lat).abs() < 0.0005 &&
          (p.lon - place.lon).abs() < 0.0005);
      if (!dup) merged.add(place);
    }
    return merged;
  }

  Future<List<Place>> _searchAddress(String query, {double? lat, double? lon}) async {
    try {
      final url = 'https://dapi.kakao.com/v2/local/search/address.json'
          '?query=${Uri.encodeComponent(query)}&size=10';
      final res = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'KakaoAK $_fallbackKakaoRestKey'},
      ).timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return [];

      final List docs = jsonDecode(res.body)['documents'] ?? [];
      final places = docs.map((d) {
        final road = d['road_address'] as Map<String, dynamic>?;
        final jibun = d['address'] as Map<String, dynamic>?;
        final roadName = (road?['address_name'] ?? '') as String;
        final jibunName = (jibun?['address_name'] ?? '') as String;
        final building = ((road?['building_name'] ?? '') as String).trim();
        final addr = roadName.isNotEmpty ? roadName : (d['address_name'] ?? '') as String;
        return Place(
          id: 'addr:$addr',
          placeName: building.isNotEmpty ? building : addr,
          addressName: jibunName.isNotEmpty ? jibunName : addr,
          roadAddressName: addr,
          lat: double.tryParse('${d['y']}') ?? 0,
          lon: double.tryParse('${d['x']}') ?? 0,
        );
      }).where((p) => p.lat != 0 && p.lon != 0).toList();

      // Same street address can exist in several cities: nearest first.
      if (lat != null && lon != null) {
        double dist(Place p) => (p.lat - lat) * (p.lat - lat) + (p.lon - lon) * (p.lon - lon);
        places.sort((a, b) => dist(a).compareTo(dist(b)));
      }
      return places;
    } catch (e) {
      debugPrint('Kakao address search error: $e');
      return [];
    }
  }

  Future<List<Place>> _searchKeyword(String query, {double? lat, double? lon}) async {
    // Server search proxy first.
    try {
      String url = '$_baseUrl/search?q=${Uri.encodeComponent(query)}';
      if (lat != null && lon != null) {
        url += '&lat=$lat&lon=$lon';
      }

      final response = await _authed(
        (headers) => http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 4)),
      );

      if (response.statusCode == 200) {
        final List placesJson = jsonDecode(response.body)['places'] ?? [];
        if (placesJson.isNotEmpty) {
          return placesJson.map((p) => Place.fromJson(p)).toList();
        }
      }
    } catch (_) {}

    // Fall back to Kakao keyword search directly.
    try {
      String kakaoUrl = 'https://dapi.kakao.com/v2/local/search/keyword.json?query=${Uri.encodeComponent(query)}&size=10';
      if (lat != null && lon != null) {
        kakaoUrl += '&x=$lon&y=$lat';
      }

      final res = await http.get(
        Uri.parse(kakaoUrl),
        headers: {'Authorization': 'KakaoAK $_fallbackKakaoRestKey'},
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final List docs = jsonDecode(res.body)['documents'] ?? [];
        return docs.map((d) => Place.fromJson(d)).toList();
      }
    } catch (e) {
      debugPrint('Kakao fallback search error: $e');
    }

    return [];
  }

  // --- Trips ---

  Future<TripState> createTrip(String deviceId, Place destination) async {
    final response = await _authed(
      (headers) => http.post(
        Uri.parse('$_baseUrl/trips'),
        headers: headers,
        body: jsonEncode({
          'device_id': deviceId,
          'destination': destination.toDestinationJson(),
        }),
      ),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final stateJson = json['state'];
      stateJson['view_url'] = json['view_url'] ?? '';
      return TripState.fromJson(stateJson);
    }

    throw Exception(_errorMessage(response, '트립 생성에 실패했습니다.'));
  }

  /// Pulls `{"error": ...}` out of a failed response, tolerating HTML/empty
  /// bodies (a redirect page or proxy error is not JSON).
  String _errorMessage(http.Response response, String fallback) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      return '서버 인증에 실패했습니다. 잠시 후 다시 시도해 주세요.';
    }
    try {
      final json = jsonDecode(response.body);
      if (json is Map && json['error'] is String) return json['error'];
    } catch (_) {}
    return '$fallback (${response.statusCode})';
  }

  Future<List<TripState>> getActiveTrips() async {
    final response = await _authed(
      (headers) => http.get(Uri.parse('$_baseUrl/trips/active'), headers: headers),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List tripsJson = json['trips'] ?? [];
      List<TripState> activeList = [];
      for (var t in tripsJson) {
        final token = t['token'];
        if (token != null) {
          try {
            final state = await getTripState(token);
            activeList.add(state);
          } catch (_) {}
        }
      }
      return activeList;
    }
    return [];
  }

  Future<TripState> getTripState(String token) async {
    final response = await http.get(Uri.parse('$_baseUrl/trips/$token/state'));

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      json['view_url'] = '/t/$token';
      return TripState.fromJson(json);
    } else {
      throw Exception('트립 상태 조회 실패 ($token)');
    }
  }

  Future<bool> endTrip(String token) async {
    final response = await _authed(
      (headers) => http.post(
        Uri.parse('$_baseUrl/trips/$token/end'),
        headers: headers,
      ),
    );

    if (response.statusCode == 200) {
      return true;
    } else {
      throw Exception(_errorMessage(response, '주행 종료 실패'));
    }
  }
}
