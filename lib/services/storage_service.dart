import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  static const String keyServerUrl = 'server_url';
  static const String keyDeviceId = 'device_id';
  static const String keyDeviceLabel = 'device_label';
  static const String keyAutoTrackOnTrip = 'auto_track_on_trip';
  static const String keyTrackingInterval = 'tracking_interval_sec';
  static const String keySessionCookie = 'session_cookie';
  static const String keyUsername = 'saved_username';
  static const String keyAuthUsername = 'auth_username';
  static const String keyIsTrackingEnabled = 'is_tracking_enabled';

  static const String defaultServerUrl = 'https://eta.viram.dev';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // Server URL
  String getServerUrl() {
    return _prefs.getString(keyServerUrl) ?? defaultServerUrl;
  }

  Future<void> setServerUrl(String url) async {
    String formattedUrl = url.trim();
    if (formattedUrl.endsWith('/')) {
      formattedUrl = formattedUrl.substring(0, formattedUrl.length - 1);
    }
    await _prefs.setString(keyServerUrl, formattedUrl);
  }

  // Device ID
  String getDeviceId() {
    String? id = _prefs.getString(keyDeviceId);
    if (id == null || id.isEmpty) {
      id = 'ETA-${const Uuid().v4().substring(0, 8).toUpperCase()}';
      _prefs.setString(keyDeviceId, id);
    }
    return id;
  }

  Future<void> setDeviceId(String deviceId) async {
    await _prefs.setString(keyDeviceId, deviceId.trim());
  }

  // Device Label
  String getDeviceLabel() {
    return _prefs.getString(keyDeviceLabel) ?? '내 스마트폰';
  }

  Future<void> setDeviceLabel(String label) async {
    await _prefs.setString(keyDeviceLabel, label.trim());
  }

  // Auto Tracking
  bool getAutoTrackOnTrip() {
    return _prefs.getBool(keyAutoTrackOnTrip) ?? true;
  }

  Future<void> setAutoTrackOnTrip(bool value) async {
    await _prefs.setBool(keyAutoTrackOnTrip, value);
  }

  // Tracking Interval (seconds)
  int getTrackingInterval() {
    return _prefs.getInt(keyTrackingInterval) ?? 5; // default 5s
  }

  Future<void> setTrackingInterval(int seconds) async {
    await _prefs.setInt(keyTrackingInterval, seconds);
  }

  // Manual Tracking Toggle state
  bool isTrackingEnabled() {
    return _prefs.getBool(keyIsTrackingEnabled) ?? false;
  }

  Future<void> setTrackingEnabled(bool enabled) async {
    await _prefs.setBool(keyIsTrackingEnabled, enabled);
  }

  // Session Cookies
  Future<String?> getSessionCookie() async {
    return await _secureStorage.read(key: keySessionCookie);
  }

  Future<void> setSessionCookie(String cookie) async {
    await _secureStorage.write(key: keySessionCookie, value: cookie);
  }

  Future<void> clearSessionCookie() async {
    await _secureStorage.delete(key: keySessionCookie);
  }

  // Username
  String? getSavedUsername() {
    return _prefs.getString(keyUsername);
  }

  Future<void> setSavedUsername(String username) async {
    await _prefs.setString(keyUsername, username);
  }

  // Backend account id used by the silent auto-auth.
  // Kept apart from keyUsername so auto-auth never overwrites the nickname.
  String? getAuthUsername() {
    return _prefs.getString(keyAuthUsername);
  }

  Future<void> setAuthUsername(String username) async {
    await _prefs.setString(keyAuthUsername, username);
  }
}
