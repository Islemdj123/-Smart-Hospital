import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'appwrite_config.dart';

class AdminAuthService {
  final Client _client;
  late final Account _account;
  late final Databases _db;
  static const int _maxRetries = 3;
  static const Duration _initialDelay = Duration(seconds: 1);

  AdminAuthService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _account = Account(_client);
    _db = Databases(_client);
  }

  Future<String?> loginAdmin(String email, String password) async {
    try {
      await _retryWithBackoff(() => _account.createEmailPasswordSession(email: email, password: password));

      appwrite_models.User? user = await _retryWithBackoff(() => _account.get());
      if (user == null) {
        return 'فشل الحصول على بيانات المستخدم';
      }

      final userProfile = await _retryWithBackoff(() => _getUserProfile(user.$id));
      if (userProfile == null || userProfile['role'] != 'admin') {
        await signOut();
        return 'هذا الحساب ليس حساب مسؤول';
      }

      return null;
    } on AppwriteException catch (e) {
      if (e.code == 429) {
        return 'تم تجاوز حد المحاولات. يرجى الانتظار قبل المحاولة مرة أخرى.';
      }
      return e.message ?? 'فشل تسجيل الدخول';
    } catch (e) {
      return e.toString();
    }
  }

  Future<T> _retryWithBackoff<T>(Future<T> Function() operation) async {
    Duration delay = _initialDelay;
    late AppwriteException lastError;

    for (int i = 0; i < _maxRetries; i++) {
      try {
        return await operation();
      } on AppwriteException catch (e) {
        lastError = e;
        if (i < _maxRetries - 1 && (e.code == 429 || e.code == 503)) {
          await Future.delayed(delay);
          delay *= 2;
        } else {
          rethrow;
        }
      }
    }
    throw lastError;
  }

  Future<Map<String, dynamic>?> _getUserProfile(String userId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: userId,
      );
      return doc.data;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _account.deleteSessions();
    } catch (_) {}
  }

  Future<appwrite_models.User?> getCurrentUser() async {
    try {
      return await _retryWithBackoff(() => _account.get());
    } catch (_) {
      return null;
    }
  }

  Future<String?> getCurrentUserId() async {
    final user = await getCurrentUser();
    return user?.$id;
  }

  Future<String?> getCurrentUserEmail() async {
    final user = await getCurrentUser();
    return user?.email;
  }

  Future<bool> hasActiveSession() async {
    try {
      final sessions = await _retryWithBackoff(() => _account.listSessions());
      return sessions.total > 0;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getCurrentProfile() async {
    final userId = await getCurrentUserId();
    if (userId == null) return null;
    return await _getUserProfile(userId);
  }

  Future<bool> checkAuth() async {
    try {
      final user = await getCurrentUser();
      if (user == null) return false;
      
      final profile = await _getUserProfile(user.$id);
      return profile != null && profile['role'] == 'admin';
    } catch (_) {
      return false;
    }
  }
}
