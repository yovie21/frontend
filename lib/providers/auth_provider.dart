import 'package:flutter/material.dart';
import '../../data/services/services.dart';
import '../../data/models/models.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  Future<bool> checkAuth() async {
    _isLoading = true;
    try {
      _user = await AuthService.me();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (_) {
      // Try refresh token jika access token expired
      final refreshed = await _tryRefreshToken();
      _isLoading = false;
      notifyListeners();
      return refreshed;
    }
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await AuthService.login(username, password);
      await AuthService.setToken(res.token);
      // Save refresh token jika ada
      if (res.refreshToken != null) {
        await AuthService.setRefreshToken(res.refreshToken!);
      }
      _user = res.user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    // Revoke refresh token di server
    try {
      await AuthService.logout();
    } catch (_) {
      // Ignore error, tetap clear local token
    }
    await AuthService.clearToken();
    await AuthService.clearRefreshToken();
    _user = null;
    notifyListeners();
  }

  /// Try refresh access token menggunakan refresh token
  Future<bool> _tryRefreshToken() async {
    try {
      final newAccessToken = await AuthService.refresh();
      if (newAccessToken != null) {
        await AuthService.setToken(newAccessToken);
        _user = await AuthService.me();
        return true;
      }
      return false;
    } catch (_) {
      _user = null;
      return false;
    }
  }
}
