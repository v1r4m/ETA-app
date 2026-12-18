import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../models/place.dart';
import '../models/trip.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../services/background_location_service.dart';

class TripProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;
  final BackgroundLocationService _locationService;

  List<TripState> _activeTrips = [];
  TripState? _currentTrip;
  List<Place> _searchResults = [];
  bool _isSearching = false;
  bool _isLoading = false;
  String? _error;

  io.Socket? _socket;
  Timer? _pollingTimer;

  List<TripState> get activeTrips => _activeTrips;
  TripState? get currentTrip => _currentTrip;
  List<Place> get searchResults => _searchResults;
  bool get isSearching => _isSearching;
  bool get isLoading => _isLoading;
  String? get error => _error;

  TripProvider(this._apiService, this._storageService, this._locationService);

  // --- Place Search ---

  Future<void> searchPlaces(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      final pos = _locationService.lastKnownPosition ?? await _locationService.getCurrentLocation();
      final places = await _apiService.searchPlaces(
        query,
        lat: pos?.latitude,
        lon: pos?.longitude,
      );
      _searchResults = places;
    } catch (e) {
      debugPrint('Search error: $e');
      _searchResults = [];
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchResults = [];
    notifyListeners();
  }

  // --- Active Trips Management ---

  Future<void> fetchActiveTrips() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _activeTrips = await _apiService.getActiveTrips();
      if (_activeTrips.isNotEmpty) {
        _currentTrip = _activeTrips.first;
        _connectSocket(_currentTrip!.token);
        _startPollingTimer();
        // Ensure background tracking is active for current trip
        _locationService.startTracking();
      } else {
        _currentTrip = null;
        _disconnectSocket();
        _stopPollingTimer();
        // Stop tracking if no active trips exist
        _locationService.stopTracking();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TripState?> createTrip(Place destination) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Send immediate location update to server /ingest so store.last_seen(device_id) is populated
      await _locationService.startTracking();

      // 2. Call POST /trips
      final tripState = await _apiService.createTrip(_storageService.getDeviceId(), destination);
      _currentTrip = tripState;
      _activeTrips.insert(0, tripState);

      _connectSocket(tripState.token);
      _startPollingTimer();

      _isLoading = false;
      notifyListeners();
      return tripState;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> endTrip(String token) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _apiService.endTrip(token);
      if (success) {
        _activeTrips.removeWhere((t) => t.token == token);
        if (_currentTrip?.token == token) {
          _currentTrip = _activeTrips.isNotEmpty ? _activeTrips.first : null;
          if (_currentTrip == null) {
            _disconnectSocket();
            _stopPollingTimer();
            // Automatically stop location tracking service when trip is ended
            await _locationService.stopTracking();
          }
        }
      }
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void selectCurrentTrip(TripState trip) {
    _currentTrip = trip;
    _connectSocket(trip.token);
    notifyListeners();
  }

  // --- Realtime WebSocket & Polling ---

  void _connectSocket(String token) {
    _disconnectSocket();

    final serverUrl = _storageService.getServerUrl();
    try {
      _socket = io.io(
        serverUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .enableAutoConnect()
            .build(),
      );

      _socket?.onConnect((_) {
        debugPrint('Socket connected for trip $token');
        _socket?.emit('join', {'token': token});
      });

      _socket?.on('update', (data) {
        if (data is Map<String, dynamic>) {
          final updatedState = TripState.fromJson(data);
          if (updatedState.token == token) {
            _currentTrip = updatedState;
            int idx = _activeTrips.indexWhere((t) => t.token == token);
            if (idx != -1) {
              _activeTrips[idx] = updatedState;
            }
            // If backend marked trip as arrived or ended, automatically stop location tracking!
            if (updatedState.isArrived || updatedState.isEnded) {
              _locationService.stopTracking();
            }
            notifyListeners();
          }
        }
      });
    } catch (e) {
      debugPrint('Socket connection error: $e');
    }
  }

  void _disconnectSocket() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void _startPollingTimer() {
    _stopPollingTimer();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (_currentTrip != null && _currentTrip!.isActive) {
        try {
          final state = await _apiService.getTripState(_currentTrip!.token);
          _currentTrip = state;
          int idx = _activeTrips.indexWhere((t) => t.token == state.token);
          if (idx != -1) _activeTrips[idx] = state;
          if (state.isArrived || state.isEnded) {
            _locationService.stopTracking();
          }
          notifyListeners();
        } catch (_) {}
      }
    });
  }

  void _stopPollingTimer() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  @override
  void dispose() {
    _disconnectSocket();
    _stopPollingTimer();
    super.dispose();
  }
}
