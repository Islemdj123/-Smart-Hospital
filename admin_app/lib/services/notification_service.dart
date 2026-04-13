import 'package:appwrite/appwrite.dart';
import 'appwrite_config.dart';
import '../models/app_notification.dart';

class NotificationService {
  final Client client = Client();
  late final Databases databases;

  NotificationService() {
    client
        .setEndpoint(AppwriteConfig.endpoint)
        .setProject(AppwriteConfig.projectId);
    databases = Databases(client);
  }

  Future<void> sendNotification({
    required String userId,
    required String role,
    required String title,
    required String body,
    required String type,
    String? referenceId,
  }) async {
    try {
      await databases.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionNotificationsId,
        documentId: ID.unique(),
        data: {
          'userId': userId,
          'role': role,
          'title': title,
          'body': body,
          'type': type,
          'referenceId': referenceId,
          'isRead': false,
        },
      );
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  Stream<RealtimeMessage> subscribeToNotifications(String userId) {
    final realtime = Realtime(client);
    return realtime.subscribe([
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionNotificationsId}.documents'
    ]).stream;
  }

  Future<List<AppNotification>> getNotifications(String userId, String role) async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionNotificationsId,
        queries: [
          Query.equal('userId', userId),
          Query.equal('role', role),
          Query.orderDesc('\$createdAt'),
        ],
      );
      return response.documents
          .map((doc) => AppNotification.fromMap(doc.data))
          .toList();
    } catch (e) {
      print('Error getting notifications: $e');
      return [];
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await databases.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionNotificationsId,
        documentId: notificationId,
        data: {'isRead': true},
      );
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  Future<int> getUnreadCount(String userId, String role) async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionNotificationsId,
        queries: [
          Query.equal('userId', userId),
          Query.equal('role', role),
          Query.equal('isRead', false),
          Query.limit(1),
        ],
      );
      return response.total;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }
}
