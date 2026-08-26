import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { authenticated }

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthStatus _status = AuthStatus.authenticated;
  String _username = '운전자';
  String? _error;
  bool _isLoading = false;

  AuthStatus get status => _status;
  String get username => _username;
  String? get error => _error;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => true;

  AuthProvider(this._apiService, this._storageService) {
    _initProfile();
  }

  void _initProfile() {
    final saved = _storageService.getSavedUsername();
    if (saved != null && saved.trim().isNotEmpty) {
      _username = saved.trim();
    } else {
      _username = '운전자';
      _storageService.setSavedUsername(_username);
    }
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> updateNickname(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _username = trimmed;
    await _storageService.setSavedUsername(trimmed);
    notifyListeners();
  }

  // Compatibility methods for previous callers
  Future<bool> login(String username, String password) async {
    await updateNickname(username);
    return true;
  }

  Future<bool> signup(String username, String password) async {
    await updateNickname(username);
    return true;
  }

  Future<void> logout() async {
    // Soft reset if needed
    notifyListeners();
  }
}
