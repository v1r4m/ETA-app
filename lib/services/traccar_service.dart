import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import '../models/location_payload.dart';
import 'storage_service.dart';

class TraccarService {
  final StorageService _storageService;
  final Battery _battery = Battery();
  final List<LocationPayload> _historyLog = [];
  
  static const int maxLogSize = 50;

  TraccarService(this._storageService);

  List<LocationPayload> get historyLog => List.unmodifiable(_historyLog);

  /// Send location to server `/ingest`
  Future<LocationPayload> sendLocation(Position position) async {
    final serverUrl = _storageService.getServerUrl();
    final deviceId = _storageService.getDeviceId();
    final ingestUri = Uri.parse('$serverUrl/ingest');

    // Convert speed (m/s) to knots: 1 m/s = 1.94384 knots
    final speedMps = position.speed;
    final speedKnots = speedMps > 0 ? speedMps * 1.94384 : 0.0;
    final speedKmh = speedMps * 3.6;

    int batteryLevel = 100;
    try {
      batteryLevel = await _battery.batteryLevel;
    } catch (_) {}

    final payload = LocationPayload(
      deviceId: deviceId,
      latitude: position.latitude,
      longitude: position.longitude,
      speedKnots: speedKnots,
      speedKmh: speedKmh,
      bearing: position.heading,
      altitude: position.altitude,
      accuracy: position.accuracy,
      batteryLevel: batteryLevel.toDouble(),
      timestamp: position.timestamp,
    );

    LocationPayload resultPayload;

    try {
      final response = await http.post(
        ingestUri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: payload.toQueryParams(),
      ).timeout(const Duration(seconds: 10));

      final success = (response.statusCode >= 200 && response.statusCode < 300);
      resultPayload = LocationPayload(
        deviceId: payload.deviceId,
        latitude: payload.latitude,
        longitude: payload.longitude,
        speedKnots: payload.speedKnots,
        speedKmh: payload.speedKmh,
        bearing: payload.bearing,
        altitude: payload.altitude,
        accuracy: payload.accuracy,
        batteryLevel: payload.batteryLevel,
        timestamp: payload.timestamp,
        success: success,
        responseMessage: response.body,
        statusCode: response.statusCode,
      );
    } catch (e) {
      resultPayload = LocationPayload(
        deviceId: payload.deviceId,
        latitude: payload.latitude,
        longitude: payload.longitude,
        speedKnots: payload.speedKnots,
        speedKmh: payload.speedKmh,
        bearing: payload.bearing,
        altitude: payload.altitude,
        accuracy: payload.accuracy,
        batteryLevel: payload.batteryLevel,
        timestamp: payload.timestamp,
        success: false,
        responseMessage: e.toString(),
        statusCode: 0,
      );
    }

    _addToHistory(resultPayload);
    return resultPayload;
  }

  void _addToHistory(LocationPayload payload) {
    _historyLog.insert(0, payload);
    if (_historyLog.length > maxLogSize) {
      _historyLog.removeLast();
    }
  }

  void clearHistory() {
    _historyLog.clear();
  }
}
