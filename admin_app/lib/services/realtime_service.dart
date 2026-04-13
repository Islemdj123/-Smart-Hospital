import 'dart:async';
import 'package:appwrite/appwrite.dart';
import 'appwrite_config.dart';

class RealtimeService {
  final Client _client;
  late final Realtime _realtime;
  RealtimeSubscription? _subscription;
  
  final _notificationController = StreamController<RealtimeMessage>.broadcast();
  final _medicalRecordController = StreamController<RealtimeMessage>.broadcast();
  final _userProfileController = StreamController<RealtimeMessage>.broadcast();

  Stream<RealtimeMessage> get notificationStream => _notificationController.stream;
  Stream<RealtimeMessage> get medicalRecordStream => _medicalRecordController.stream;
  Stream<RealtimeMessage> get userProfileStream => _userProfileController.stream;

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
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionUserProfilesId}.documents',
    ];

    _subscription = _realtime.subscribe(channels);
    _subscription!.stream.listen((message) {
      if (message.channels.contains('collections.${AppwriteConfig.collectionNotificationsId}.documents')) {
        _notificationController.add(message);
      } else if (message.channels.contains('collections.${AppwriteConfig.collectionMedicalRecordsId}.documents')) {
        _medicalRecordController.add(message);
      } else if (message.channels.contains('collections.${AppwriteConfig.collectionUserProfilesId}.documents')) {
        _userProfileController.add(message);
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
    _medicalRecordController.close();
    _userProfileController.close();
  }
}
