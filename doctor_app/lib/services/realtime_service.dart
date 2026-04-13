import 'dart:async';
import 'package:appwrite/appwrite.dart';
import 'appwrite_config.dart';

class RealtimeService {
  final Client _client;
  late final Realtime _realtime;
  RealtimeSubscription? _subscription;
  
  // Streams for different data types
  final _notificationController = StreamController<RealtimeMessage>.broadcast();
  final _medicalRecordController = StreamController<RealtimeMessage>.broadcast();
  final _appointmentController = StreamController<RealtimeMessage>.broadcast();

  Stream<RealtimeMessage> get notificationStream => _notificationController.stream;
  Stream<RealtimeMessage> get medicalRecordStream => _medicalRecordController.stream;
  Stream<RealtimeMessage> get appointmentStream => _appointmentController.stream;

  RealtimeService()
      : _client = Client()
            .setEndpoint(AppwriteConfig.endpoint)
            .setProject(AppwriteConfig.projectId) {
    _realtime = Realtime(_client);
  }

  void initialize(String userId, String role) {
    unsubscribe();
    
    // Subscribe to multiple collections relevant to the user
    final channels = [
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionNotificationsId}.documents',
      'databases.${AppwriteConfig.databaseId}.collections.${AppwriteConfig.collectionMedicalRecordsId}.documents',
    ];

    _subscription = _realtime.subscribe(channels);
    _subscription!.stream.listen((message) {
      if (message.channels.contains('collections.${AppwriteConfig.collectionNotificationsId}.documents')) {
        // Filter by userId if it belongs to this user or role
        if (message.payload['userId'] == userId || message.payload['role'] == role || message.payload['role'] == 'all') {
          _notificationController.add(message);
        }
      } else if (message.channels.contains('collections.${AppwriteConfig.collectionMedicalRecordsId}.documents')) {
        final type = message.payload['type'];
        if (type == 'lab_request' || type == 'lab_result') {
          _medicalRecordController.add(message);
        } else if (type == 'appointment') {
          _appointmentController.add(message);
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
    _medicalRecordController.close();
    _appointmentController.close();
  }
}
