import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthStatus _status = AuthStatus.unknown;
  String? _username;
  String? _error;
  bool _isLoading = false;

  AuthStatus get status => _status;
  String? get username => _username;
  String? get error => _error;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  AuthProvider(this._apiService, this._storageService) {
    _checkInitialAuth();
  }

  Future<void> _checkInitialAuth() async {
    final cookie = await _storageService.getSessionCookie();
    final savedUser = _storageService.getSavedUsername();

    if (cookie != null && cookie.isNotEmpty) {
      _username = savedUser;
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _apiService.login(username, password);
      if (res['success'] == true) {
        _username = username;
        _status = AuthStatus.authenticated;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['error'] ?? '로그인 실패';
        _status = AuthStatus.unauthenticated;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = '서버 연결 실패: $e';
      _status = AuthStatus.unauthenticated;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signup(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _apiService.signup(username, password);
      if (res['success'] == true) {
        _username = username;
        _status = AuthStatus.authenticated;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['error'] ?? '회원가입 실패';
        _status = AuthStatus.unauthenticated;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = '서버 연결 실패: $e';
      _status = AuthStatus.unauthenticated;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _username = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
