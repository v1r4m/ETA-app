import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'traccar_service.dart';
import 'storage_service.dart';
import '../models/location_payload.dart';

class BackgroundLocationService {
  final TraccarService _traccarService;
  final StorageService _storageService;

  StreamSubscription<Position>? _positionStreamSubscription;
  Timer? _pollingTimer;
  bool _isTracking = false;
  Position? _lastKnownPosition;
  LocationPayload? _lastSentPayload;

  final StreamController<LocationPayload> _locationUpdatesController =
      StreamController<LocationPayload>.broadcast();

  Stream<LocationPayload> get locationUpdates => _locationUpdatesController.stream;
  bool get isTracking => _isTracking;
  Position? get lastKnownPosition => _lastKnownPosition;
  LocationPayload? get lastSentPayload => _lastSentPayload;

  BackgroundLocationService(this._traccarService, this._storageService);

  /// Check & Request Location Permissions
  Future<bool> checkAndRequestPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get immediate current location
  Future<Position?> getCurrentLocation() async {
    final hasPermission = await checkAndRequestPermissions();
    if (!hasPermission) return null;

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      _lastKnownPosition = pos;
      return pos;
    } catch (e) {
      debugPrint('Error getting current location: $e');
      return await Geolocator.getLastKnownPosition();
    }
  }

  /// Start periodic location tracking & sending to Traccar ingest endpoint
  Future<bool> startTracking() async {
    if (_isTracking) return true;

    final hasPermission = await checkAndRequestPermissions();
    if (!hasPermission) return false;

    _isTracking = true;
    await _storageService.setTrackingEnabled(true);

    final intervalSec = _storageService.getTrackingInterval();

    // Send location immediately
    _captureAndSendLocation();

    // Setup periodic polling timer
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(Duration(seconds: intervalSec), (_) {
      if (_isTracking) {
        _captureAndSendLocation();
      }
    });

    // Also listen to location stream for high accuracy position changes
    LocationSettings locationSettings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
        forceLocationManager: false,
        intervalDuration: Duration(seconds: intervalSec),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: "ETA 위치 전달 중",
          notificationText: "Traccar 위치 정보가 서버로 실시간 전송 중입니다.",
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 5,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );
    }

    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _lastKnownPosition = position;
    });

    return true;
  }

  Future<void> _captureAndSendLocation() async {
    try {
      Position? position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 5), onTimeout: () async {
        return _lastKnownPosition ?? await Geolocator.getLastKnownPosition() ?? Position(
          longitude: 127.0276,
          latitude: 37.4979,
          timestamp: DateTime.now(),
          accuracy: 10,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
      });

      _lastKnownPosition = position;
      final payload = await _traccarService.sendLocation(position);
      _lastSentPayload = payload;
      _locationUpdatesController.add(payload);
    } catch (e) {
      debugPrint("Error sending location: $e");
    }
  }

  /// Stop location tracking
  Future<void> stopTracking() async {
    _isTracking = false;
    await _storageService.setTrackingEnabled(false);
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
  }

  void dispose() {
    stopTracking();
    _locationUpdatesController.close();
  }
}
