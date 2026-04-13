import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'appwrite_config.dart';
import '../utils/french_validator.dart';

class DoctorAuthService {
  final Client _client;
  late final Account _account;
  late final Databases _db;

  DoctorAuthService()
    : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _account = Account(_client);
    _db = Databases(_client);
  }

  Future<String?> registerDoctor({
    required String email,
    required String password,
    required String fullName,
    required String specialty,
    required String institution,
  }) async {
    try {
      if (email.isEmpty ||
          password.isEmpty ||
          fullName.isEmpty ||
          specialty.isEmpty ||
          institution.isEmpty) {
        return 'جميع الحقول مطلوبة';
      }

      if (password.length < 8) {
        return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
      }

      final username = email.split('@')[0];
      final usernameError = FrenchValidator.validateUsername(username);
      if (usernameError != null) {
        return usernameError;
      }

      if (!FrenchValidator.isFrenchOnly(fullName)) {
        return 'الاسم الكامل يجب أن يحتوي على أحرف فرنسية فقط';
      }

      final user = await _account.create(
        userId: ID.unique(),
        email: email,
        password: password,
      );

      final actualUserId = user.$id;

      await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );

      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: actualUserId,
        data: {
          'userId': actualUserId,
          'username': email.split('@')[0],
          'email': email,
          'fullName': fullName,
          'specialty': specialty,
          'institution': institution,
          'role': 'doctor',
          'verificationStatus': 'pending',
          'roomNumber': 'N/A',
          'department': 'General',
          'birthDate': DateTime.now().toIso8601String(),
          'gender': 'Other',
          'bloodGroup': 'N/A',
          'height': 0.0,
          'weight': 0.0,
          'emergencyContact': 'N/A',
          'qrCodeData': '',
          'diseases': [],
          'allergies': [],
          'shiftDuration': 8,
          'workSchedule': '{}',
        },
        permissions: [
          Permission.read(Role.user(actualUserId)),
          Permission.update(Role.user(actualUserId)),
          Permission.delete(Role.user(actualUserId)),
        ],
      );

      return null;
    } on AppwriteException catch (e) {
      return e.message ?? 'فشل التسجيل';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> loginDoctor(String email, String password) async {
    try {
      // 1. Authenticate with Appwrite Account API
      // createEmailPasswordSession returns a Session which contains the userId
      final session = await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );
      final userId = session.userId;

      // 2. Fetch user profile from Database to check Role
      final userProfile = await _getUserProfile(userId);

      if (userProfile == null) {
        await signOut();
        return 'هذا الحساب غير مسجل في قاعدة بيانات النظام';
      }

      // 3. Verify Role
      if (userProfile['role'] != 'doctor') {
        await signOut();
        return 'عذراً، هذا التطبيق مخصص للأطباء فقط';
      }

      // 4. Verify Verification Status
      if (userProfile['verificationStatus'] != 'approved') {
        await signOut();
        return 'جاري انتظار موافقة المسؤول على حسابك كطبيب';
      }

      return null;
    } on AppwriteException catch (e) {
      return e.message ?? 'فشل تسجيل الدخول';
    } catch (e) {
      return e.toString();
    }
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
      return await _account.get();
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
      final sessions = await _account.listSessions();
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
      if (profile == null) return false;
      
      return profile['role'] == 'doctor' && profile['verificationStatus'] == 'approved';
    } catch (_) {
      return false;
    }
  }
}
