import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/background_location_service.dart';
import '../services/storage_service.dart';
import '../models/location_payload.dart';

/// Exposes the location sender's state to the UI. Sending itself is driven by
/// [TripProvider]: it starts with a trip and stops when the trip ends.
class TraccarProvider extends ChangeNotifier {
  final BackgroundLocationService _locationService;
  final StorageService _storageService;

  StreamSubscription<LocationPayload>? _subscription;

  bool get isTracking => _locationService.isTracking;
  LocationPayload? get lastSentPayload => _locationService.lastSentPayload;
  int get trackingInterval => _storageService.getTrackingInterval();
  String get deviceId => _storageService.getDeviceId();

  TraccarProvider(this._locationService, this._storageService) {
    _subscription = _locationService.locationUpdates.listen((_) => notifyListeners());
  }

  Future<void> setTrackingInterval(int seconds) async {
    await _storageService.setTrackingInterval(seconds);
    if (isTracking) {
      // Restart to apply the new interval.
      await _locationService.stopTracking();
      await _locationService.startTracking();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
