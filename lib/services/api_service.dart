import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/device.dart';
import '../models/place.dart';
import '../models/trip.dart';
import 'storage_service.dart';

class ApiService {
  final StorageService _storageService;

  static const String _fallbackKakaoRestKey = '83e41957a622e4ea775f38a4a7cd8c41';

  ApiService(this._storageService);

  String get _baseUrl => _storageService.getServerUrl();

  Future<Map<String, String>> _getHeaders() async {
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

  void _updateCookieFromResponse(http.Response response) {
    final rawCookie = response.headers['set-cookie'];
    if (rawCookie != null) {
      final index = rawCookie.indexOf(';');
      final cookie = (index != -1) ? rawCookie.substring(0, index) : rawCookie;
      _storageService.setSessionCookie(cookie);
    }
  }

  // --- Auth ---

  Future<Map<String, dynamic>> login(String username, String password) async {
    final uri = Uri.parse('$_baseUrl/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );

    _updateCookieFromResponse(response);

    if (response.statusCode == 200 || response.statusCode == 302) {
      await _storageService.setSavedUsername(username);
      return {'success': true};
    } else {
      return {'success': false, 'error': '아이디 또는 비밀번호가 올바르지 않습니다.'};
    }
  }

  Future<Map<String, dynamic>> signup(String username, String password) async {
    final uri = Uri.parse('$_baseUrl/signup');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );

    _updateCookieFromResponse(response);

    if (response.statusCode == 200 || response.statusCode == 302) {
      await _storageService.setSavedUsername(username);
      return {'success': true};
    } else {
      String msg = '회원가입 실패';
      if (response.statusCode == 409) msg = '이미 쓰이는 아이디예요.';
      if (response.statusCode == 400) msg = '아이디 3자·비밀번호 6자 이상이어야 해요.';
      return {'success': false, 'error': msg};
    }
  }

  Future<void> logout() async {
    try {
      final headers = await _getHeaders();
      await http.get(Uri.parse('$_baseUrl/logout'), headers: headers);
    } catch (_) {}
    await _storageService.clearSessionCookie();
  }

  // --- Devices ---

  Future<List<Device>> getDevices() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$_baseUrl/devices'), headers: headers);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List list = json['devices'] ?? [];
      return list.map((e) => Device.fromJson(e)).toList();
    } else {
      throw Exception('기기 목록을 가져오지 못했습니다. (${response.statusCode})');
    }
  }

  Future<List<Device>> addDevice(String deviceId, String label) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/devices'),
      headers: headers,
      body: jsonEncode({'device_id': deviceId, 'label': label}),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List list = json['devices'] ?? [];
      return list.map((e) => Device.fromJson(e)).toList();
    } else if (response.statusCode == 409) {
      throw Exception('이미 등록된 기기 ID입니다.');
    } else {
      throw Exception('기기 등록 실패 (${response.statusCode})');
    }
  }

  Future<List<Device>> removeDevice(String deviceId) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$_baseUrl/devices/$deviceId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List list = json['devices'] ?? [];
      return list.map((e) => Device.fromJson(e)).toList();
    } else {
      throw Exception('기기 삭제 실패 (${response.statusCode})');
    }
  }

  Future<Map<String, dynamic>?> getDeviceLocation(String deviceId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$_baseUrl/devices/$deviceId/location'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  // --- Place Search (Server Proxy + Kakao Direct Fallback) ---

  Future<List<Place>> searchPlaces(String query, {double? lat, double? lon}) async {
    if (query.trim().isEmpty) return [];

    // Try server search proxy endpoint first
    try {
      final headers = await _getHeaders();
      String url = '$_baseUrl/search?q=${Uri.encodeComponent(query)}';
      if (lat != null && lon != null) {
        url += '&lat=$lat&lon=$lon';
      }

      final response = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List placesJson = json['places'] ?? [];
        if (placesJson.isNotEmpty) {
          return placesJson.map((p) => Place.fromJson(p)).toList();
        }
      }
    } catch (_) {}

    // Fallback directly to Kakao Local Search API if server proxy endpoint returns 404 or fails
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
        final json = jsonDecode(res.body);
        final List docs = json['documents'] ?? [];
        return docs.map((d) => Place.fromJson(d)).toList();
      }
    } catch (e) {
      print('Kakao fallback search error: $e');
    }

    return [];
  }

  // --- Trips ---

  Future<TripState> createTrip(String deviceId, Place destination) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/trips'),
      headers: headers,
      body: jsonEncode({
        'device_id': deviceId,
        'destination': destination.toDestinationJson(),
      }),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final stateJson = json['state'];
      stateJson['view_url'] = json['view_url'] ?? '';
      return TripState.fromJson(stateJson);
    } else {
      final json = jsonDecode(response.body);
      final errorMsg = json['error'] ?? '트립 생성에 실패했습니다.';
      throw Exception(errorMsg);
    }
  }

  Future<List<TripState>> getActiveTrips() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$_baseUrl/trips/active'), headers: headers);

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
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/trips/$token/end'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return true;
    } else {
      throw Exception('주행 종료 실패 (${response.statusCode})');
    }
  }
}
