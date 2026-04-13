import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/doctor_auth_service.dart';
import '../services/realtime_service.dart';

class AuthProvider extends ChangeNotifier {
  final DoctorAuthService _authService = DoctorAuthService();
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
    
    // Initial check without full loading if we have local data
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
        
        if (profile != null && profile['role'] == 'doctor' && profile['verificationStatus'] == 'approved') {
          _isAuthenticated = true;
          _userId = user.$id;
          _userProfile = profile;
          
          _realtimeService.initialize(_userId!, 'doctor');

          // Save session locally
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('isAuthenticated', true);
          await prefs.setString('userId', _userId!);
        } else if (profile != null) {
          // Profile exists but role or status is wrong
          _isAuthenticated = false;
          await _authService.signOut();
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
        }
        // If profile is null (timeout or error), we keep the current state (potentially from cache)
      } else {
        // No session on server
        _isAuthenticated = false;
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      }
    } catch (e) {
      debugPrint('Error in doctor checkAuth: $e');
      // On error (like network timeout), we don't force logout if we were already authenticated
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    final error = await _authService.loginDoctor(email, password);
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
