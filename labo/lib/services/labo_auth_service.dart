import 'package:appwrite/appwrite.dart';
import '../models/lab_request_model.dart';
import 'appwrite_config.dart';

class LaboAuthService {
  final Client _client;
  late final Account _account;
  late final Databases _db;

  LaboAuthService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _account = Account(_client);
    _db = Databases(_client);
  }

  Future<LaboUser?> login(String email, String password) async {
    try {
      // Delete any existing session first to avoid "session_already_exists" error
      try {
        await _account.deleteSession(sessionId: 'current');
      } catch (_) {
        // No active session, safe to proceed
      }

      await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );

      final user = await _account.get();
      
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: user.$id,
      );

      if (doc.data['role'] != 'labo') {
        throw Exception('User is not a laboratory technician');
      }

      if (doc.data['verificationStatus'] != 'approved') {
        throw Exception('Account not approved for laboratory access');
      }

      return LaboUser.fromJson(doc.data);
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (e) {
      throw Exception('Logout failed: $e');
    }
  }

  Future<LaboUser?> getCurrentUser() async {
    try {
      final user = await _account.get();
      
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: user.$id,
      );

      return LaboUser.fromJson(doc.data);
    } catch (e) {
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    try {
      await _account.get();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> checkAuth() async {
    try {
      final user = await _account.get();
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: user.$id,
      );
      return doc.data['role'] == 'labo' && doc.data['verificationStatus'] == 'approved';
    } catch (_) {
      return false;
    }
  }

  Future<String?> getCurrentUserId() async {
    try {
      final user = await _account.get();
      return user.$id;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCurrentProfile() async {
    try {
      final userId = await getCurrentUserId();
      if (userId == null) return null;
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
}
