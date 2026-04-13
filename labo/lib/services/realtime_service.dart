import 'dart:async';
import 'package:appwrite/appwrite.dart';
import 'appwrite_config.dart';

class RealtimeService {
  final Client _client;
  late final Realtime _realtime;
  RealtimeSubscription? _subscription;
  
  final _notificationController = StreamController<RealtimeMessage>.broadcast();
  final _labRequestController = StreamController<RealtimeMessage>.broadcast();

  Stream<RealtimeMessage> get notificationStream => _notificationController.stream;
  Stream<RealtimeMessage> get labRequestStream => _labRequestController.stream;

  RealtimeService()
      : _client = Client()
            .setEndpoint(AppwriteConfig.endpoint)
            .setProject(AppwriteConfig.projectId) {
    _realtime = Realtime(_client);
  }

  void initialize(String userId, String role) {
    unsubscribe();
    
    final channels = [
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionNotificationsId}.documents',
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionMedicalRecordsId}.documents',
    ];

    _subscription = _realtime.subscribe(channels);
    _subscription!.stream.listen((message) {
      if (message.channels.contains('collections.${AppwriteConfig.collectionNotificationsId}.documents')) {
        if (message.payload['userId'] == userId || message.payload['role'] == role || message.payload['role'] == 'all') {
          _notificationController.add(message);
        }
      } else if (message.channels.contains('collections.${AppwriteConfig.collectionMedicalRecordsId}.documents')) {
        if (message.payload['type'] == 'lab_request') {
          _labRequestController.add(message);
        }
      }
    });
  }

  void unsubscribe() {
    _subscription?.close();
    _subscription = null;
  }

  void dispose() {
    unsubscribe();
    _notificationController.close();
    _labRequestController.close();
  }
}
