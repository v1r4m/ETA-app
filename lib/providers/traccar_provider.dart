import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/background_location_service.dart';
import '../services/storage_service.dart';
import '../models/location_payload.dart';

class TraccarProvider extends ChangeNotifier {
  final BackgroundLocationService _locationService;
  final StorageService _storageService;

  StreamSubscription<LocationPayload>? _subscription;

  bool get isTracking => _locationService.isTracking;
  LocationPayload? get lastSentPayload => _locationService.lastSentPayload;
  int get trackingInterval => _storageService.getTrackingInterval();
  bool get autoTrackOnTrip => _storageService.getAutoTrackOnTrip();
  String get deviceId => _storageService.getDeviceId();
  String get serverUrl => _storageService.getServerUrl();

  TraccarProvider(this._locationService, this._storageService) {
    _subscription = _locationService.locationUpdates.listen((payload) {
      notifyListeners();
    });

    // Check if tracking should be restored on launch
    if (_storageService.isTrackingEnabled()) {
      startTracking();
    }
  }

  Future<bool> toggleTracking() async {
    if (isTracking) {
      await stopTracking();
      return false;
    } else {
      return await startTracking();
    }
  }

  Future<bool> startTracking() async {
    final success = await _locationService.startTracking();
    notifyListeners();
    return success;
  }

  Future<void> stopTracking() async {
    await _locationService.stopTracking();
    notifyListeners();
  }

  Future<void> setTrackingInterval(int seconds) async {
    await _storageService.setTrackingInterval(seconds);
    if (isTracking) {
      // Restart tracking to apply new interval
      await stopTracking();
      await startTracking();
    }
    notifyListeners();
  }

  Future<void> setAutoTrackOnTrip(bool value) async {
    await _storageService.setAutoTrackOnTrip(value);
    notifyListeners();
  }

  Future<void> setServerUrl(String url) async {
    await _storageService.setServerUrl(url);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
