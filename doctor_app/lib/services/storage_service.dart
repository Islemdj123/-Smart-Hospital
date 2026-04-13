import 'dart:typed_data';
import 'package:appwrite/appwrite.dart';
import 'appwrite_config.dart';

class StorageService {
  final Client _client;
  late final Storage _storage;

  StorageService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _storage = Storage(_client);
  }

  Future<Map<String, String>> uploadFile(
    String fileName,
    Uint8List bytes,
  ) async {
    try {
      final fileRes = await _storage.createFile(
        bucketId: AppwriteConfig.bucketMedicalDocsId,
        fileId: ID.unique(),
        file: InputFile.fromBytes(
          bytes: bytes,
          filename: fileName,
        ),
      );

      final fileId = fileRes.$id;
      final downloadUrl =
          '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.bucketMedicalDocsId}/files/$fileId/view?project=${AppwriteConfig.projectId}';

      return {
        'fileId': fileId,
        'storageUrl': downloadUrl,
      };
    } catch (e) {
      throw Exception('Error uploading file: $e');
    }
  }

  Future<void> deleteFile(String fileId) async {
    try {
      await _storage.deleteFile(
        bucketId: AppwriteConfig.bucketMedicalDocsId,
        fileId: fileId,
      );
    } catch (e) {
      throw Exception('Error deleting file: $e');
    }
  }
}
