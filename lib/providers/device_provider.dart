import 'package:flutter/foundation.dart';
import '../models/device.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class DeviceProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;

  List<Device> _devices = [];
  Device? _selectedDevice;
  bool _isLoading = false;
  String? _error;

  List<Device> get devices => _devices;
  Device? get selectedDevice => _selectedDevice;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get currentLocalDeviceId => _storageService.getDeviceId();
  String get currentLocalDeviceLabel => _storageService.getDeviceLabel();

  DeviceProvider(this._apiService, this._storageService);

  Future<void> fetchDevices() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _devices = await _apiService.getDevices();

      final localId = _storageService.getDeviceId();
      final localLabel = _storageService.getDeviceLabel();

      // Check if local device is registered in backend
      bool isRegistered = _devices.any((d) => d.deviceId == localId);
      if (!isRegistered && localId.isNotEmpty) {
        try {
          _devices = await _apiService.addDevice(localId, localLabel);
        } catch (_) {}
      }

      if (_devices.isNotEmpty) {
        // Select local device by default if present
        _selectedDevice = _devices.firstWhere(
          (d) => d.deviceId == localId,
          orElse: () => _devices.first,
        );
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectDevice(Device device) {
    _selectedDevice = device;
    notifyListeners();
  }

  Future<bool> addDevice(String deviceId, String label) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _devices = await _apiService.addDevice(deviceId, label);
      _selectedDevice = _devices.firstWhere(
        (d) => d.deviceId == deviceId,
        orElse: () => _devices.last,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeDevice(String deviceId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _devices = await _apiService.removeDevice(deviceId);
      if (_selectedDevice?.deviceId == deviceId) {
        _selectedDevice = _devices.isNotEmpty ? _devices.first : null;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateLocalDeviceSettings(String newId, String newLabel) async {
    await _storageService.setDeviceId(newId);
    await _storageService.setDeviceLabel(newLabel);
    await fetchDevices();
  }
}
