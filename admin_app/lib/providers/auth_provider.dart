import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admin_auth_service.dart';
import '../services/realtime_service.dart';

class AuthProvider extends ChangeNotifier {
  final AdminAuthService _authService = AdminAuthService();
  final RealtimeService _realtimeService = RealtimeService();
  
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String? _userId;
  Map<String, dynamic>? _userProfile;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get userId => _userId;
  Map<String, dynamic>? get userProfile => _userProfile;
  RealtimeService get realtimeService => _realtimeService;

  AuthProvider() {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _isAuthenticated = prefs.getBool('isAuthenticated') ?? false;
    _userId = prefs.getString('userId');
    
    if (_isAuthenticated) {
      _isLoading = false;
      notifyListeners();
    }
    
    await checkAuth();
  }

  Future<void> checkAuth() async {
    if (!_isLoading) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final user = await _authService.getCurrentUser().timeout(
        const Duration(seconds: 15),
        onTimeout: () => null,
      );
      
      if (user != null) {
        final profile = await _authService.getCurrentProfile().timeout(
          const Duration(seconds: 10),
          onTimeout: () => null,
        );
        
        if (profile != null && profile['role'] == 'admin') {
          _isAuthenticated = true;
          _userId = user.$id;
          _userProfile = profile;
          
          _realtimeService.initialize(_userId!, 'admin');

          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('isAuthenticated', true);
          await prefs.setString('userId', _userId!);
        } else if (profile != null) {
          _isAuthenticated = false;
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
        }
      } else {
        _isAuthenticated = false;
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      }
    } catch (e) {
      debugPrint('Error in admin checkAuth: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    final error = await _authService.loginAdmin(email, password);
    if (error == null) {
      await checkAuth();
    }
    return error;
  }

  Future<void> logout() async {
    await _authService.signOut();
    _realtimeService.unsubscribe();
    _isAuthenticated = false;
    _userId = null;
    _userProfile = null;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    notifyListeners();
  }

  @override
  void dispose() {
    _realtimeService.dispose();
    super.dispose();
  }
}
