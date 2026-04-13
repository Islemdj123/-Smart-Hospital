import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'dart:io';
import '../models/lab_request_model.dart';
import '../models/patient_with_requests.dart';
import '../models/hospital_settings.dart';
import 'appwrite_config.dart';
import 'notification_service.dart';

class LaboDatabaseService {
  final Client _client;
  late final Databases _db;
  late final Account _account;
  late final Storage _storage;
  final NotificationService _notificationService = NotificationService();

  LaboDatabaseService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _db = Databases(_client);
    _account = Account(_client);
    _storage = Storage(_client);
  }

  Future<String> _getUserId() async {
    try {
      final user = await _account.get();
      return user.$id;
    } catch (_) {
      return '';
    }
  }

  Future<List<LabRequestModel>> getPendingLabRequests() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('type', 'lab_request'),
          Query.equal('status', 'ongoing'),
          Query.orderDesc('timestamp'),
        ],
      );

      return res.documents.map((doc) => LabRequestModel.fromJson(doc.data)).toList();
    } catch (e) {
      print('Error fetching pending lab requests: $e');
      return [];
    }
  }

  Future<List<LabRequestModel>> getCompletedLabRequests() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('type', 'lab_result'),
          Query.equal('status', 'completed'),
          Query.orderDesc('timestamp'),
        ],
      );

      return res.documents.map((doc) => LabRequestModel.fromJson(doc.data)).toList();
    } catch (e) {
      print('Error fetching completed lab requests: $e');
      return [];
    }
  }

  Future<List<PatientWithRequests>> getPatientsWithRequests() async {
    try {
      final pending = await getPendingLabRequests();
      final completed = await getCompletedLabRequests();
      
      final Map<String, LabRequestModel> uniqueRequests = {};
      
      for (var r in pending) {
        if (r.documentId != null) {
          uniqueRequests[r.documentId!] = r;
        }
      }
      
      for (var r in completed) {
        if (r.documentId != null) {
          uniqueRequests[r.documentId!] = r;
        }
      }
      
      final allRequests = uniqueRequests.values.toList();
      
      final Map<String, List<LabRequestModel>> groupedByGroupKey = {};
      final Map<String, Map<String, String>> groupKeyToData = {};
      
      for (final request in allRequests) {
        String groupKey = request.patientId;
        String patientId = request.patientId;
        String patientName = '';
        
        if (request.patientId == 'unregistered_patient') {
          groupKey = 'ext_${request.documentId}';
          patientId = groupKey;
          final reason = request.reason;
          if (reason != null && reason.startsWith('unregistered:')) {
            final parts = reason.split(':')[1].split('|');
            patientName = parts[0] + (parts.length > 1 ? ' (${parts[1]} سنة)' : '') + ' (خارجي)';
          } else {
            patientName = 'مريض خارجي';
          }
        } else {
          patientName = await _getPatientName(request.patientId) ?? request.patientId;
        }
        
        groupKeyToData[groupKey] = {'patientId': patientId, 'patientName': patientName};
        groupedByGroupKey.putIfAbsent(groupKey, () => []).add(request);
      }
      
      final List<PatientWithRequests> patients = [];
      
      for (final groupKey in groupedByGroupKey.keys) {
        final data = groupKeyToData[groupKey]!;
        var patientRequests = groupedByGroupKey[groupKey]!;
        
        patientRequests = await Future.wait(
          patientRequests.map((request) async {
            if (request.doctorName == null && request.doctorId.isNotEmpty && request.doctorId != 'direct_lab') {
              final doctorName = await _getDoctorName(request.doctorId);
              return LabRequestModel(
                documentId: request.documentId,
                patientId: request.patientId,
                patientName: request.patientName,
                doctorId: request.doctorId,
                doctorName: doctorName,
                tests: request.tests,
                notes: request.notes,
                status: request.status,
                type: request.type,
                requestDate: request.requestDate,
                completionDate: request.completionDate,
                appointmentId: request.appointmentId,
                reason: request.reason,
              );
            }
            return request;
          }),
        );
        
        patients.add(PatientWithRequests(
          patientId: data['patientId']!,
          patientName: data['patientName']!,
          requests: patientRequests,
        ));
      }
      
      return patients;
    } catch (e) {
      print('Error fetching patients with requests: $e');
      return [];
    }
  }

  Future<PatientWithRequests?> getPatientWithRequestsById(String patientId) async {
    try {
      final patients = await getPatientsWithRequests();
      return patients.firstWhere((p) => p.patientId == patientId);
    } catch (e) {
      print('Error fetching patient with requests by id: $e');
      return null;
    }
  }

  Future<String?> _getPatientName(String patientId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: patientId,
      );
      return doc.data['fullName'] ?? doc.data['username'];
    } catch (e) {
      print('Error fetching patient name: $e');
      return null;
    }
  }

  Future<String?> _getDoctorName(String doctorId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: doctorId,
      );
      return doc.data['fullName'] ?? doc.data['username'];
    } catch (e) {
      print('Error fetching doctor name: $e');
      return null;
    }
  }

  Future<List<LabRequestModel>> getAllLabRequests() async {
    try {
      final pending = await getPendingLabRequests();
      final completed = await getCompletedLabRequests();
      
      final Map<String, LabRequestModel> uniqueRequests = {};
      for (var r in pending) {
        if (r.documentId != null) {
          uniqueRequests[r.documentId!] = r;
        }
      }
      for (var r in completed) {
        if (r.documentId != null) {
          uniqueRequests[r.documentId!] = r;
        }
      }
      
      return uniqueRequests.values.toList();
    } catch (e) {
      print('Error fetching all lab requests: $e');
      return [];
    }
  }

  Future<List<LabRequestModel>> getRequestsByPatientId(String patientId) async {
    try {
      final allRequests = await getAllLabRequests();
      return allRequests.where((r) => r.patientId == patientId).toList();
    } catch (e) {
      print('Error fetching requests by patient ID: $e');
      return [];
    }
  }

  Future<void> saveLabResults({
    required String documentId,
    required String patientId,
    required String doctorId,
    required List<LabTestResult> results,
    required String notes,
  }) async {
    try {
      final laboId = await _getUserId();

      final originalDoc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: documentId,
      );

      final labResult = LabResultModel(
        documentId: documentId,
        patientId: patientId,
        doctorId: doctorId,
        laboId: laboId,
        tests: results,
        notes: notes,
        status: 'completed',
        resultDate: DateTime.now(),
        reason: originalDoc.data['reason'],
      );

      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: documentId,
        data: labResult.toJson()
          ..remove('labRequestId')
          ..remove('appointmentId'),
      );

      // Notify Patient
      await _notificationService.sendNotification(
        userId: patientId,
        role: 'patient',
        title: 'نتائج تحاليل جديدة',
        body: 'نتائج تحاليلك جاهزة الآن في ملفك الطبي',
        type: 'lab_result',
        referenceId: documentId,
      );

      // Notify Doctor
      if (doctorId != 'direct_lab' && doctorId.isNotEmpty) {
        await _notificationService.sendNotification(
          userId: doctorId,
          role: 'doctor',
          title: 'نتائج مخبرية للمريض',
          body: 'المخبر أضاف نتائج تحاليل للمريض ${originalDoc.data['patientName'] ?? patientId}',
          type: 'lab_result',
          referenceId: documentId,
        );
      }

      // Notify Admin
      await _notificationService.sendNotification(
        userId: 'admin',
        role: 'admin',
        title: 'اكتمال نتائج تحاليل',
        body: 'تم إصدار نتائج تحاليل جديدة للمريض ${originalDoc.data['patientName'] ?? patientId}',
        type: 'lab_result',
        referenceId: documentId,
      );
    } catch (e) {
      throw Exception('Error saving lab results: $e');
    }
  }

  Future<LabRequestModel?> getLabRequestById(String documentId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: documentId,
      );

      return LabRequestModel.fromJson(doc.data);
    } catch (e) {
      print('Error fetching lab request: $e');
      return null;
    }
  }

  Future<Map<String, double>> getTestPrices(List<String> testNames) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        queries: [
          Query.equal('type', 'lab_test'),
          Query.limit(100),
        ],
      );

      final Map<String, double> prices = {};
      for (final doc in res.documents) {
        final name = doc.data['name'].toString().trim();
        final price = doc.data['price'] != null ? double.tryParse(doc.data['price'].toString()) ?? 0.0 : 0.0;
        
        // Match against trimmed names
        final matchedName = testNames.firstWhere(
          (tn) => tn.trim() == name,
          orElse: () => '',
        );
        
        if (matchedName.isNotEmpty) {
          prices[matchedName] = price;
        }
      }
      return prices;
    } catch (e) {
      print('Error fetching test prices: $e');
      return {};
    }
  }

  Future<void> confirmLabPayment({
    required String? appointmentId,
    required String patientId,
    String? requestId,
  }) async {
    try {
      if (appointmentId == null || appointmentId.isEmpty || appointmentId == 'direct_session') {
         final invoiceRes = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionInvoicesId,
          queries: [
            Query.equal('patientId', patientId),
            Query.orderDesc('\$createdAt'),
            Query.limit(5),
          ],
        );

        for (var doc in invoiceRes.documents) {
          final items = doc.data['items'];
          if (items != null) {
            try {
              final decodedItems = items is String ? jsonDecode(items) : items;
              bool hasLabTests = decodedItems is List &&
                  decodedItems.any((item) => 
                      item is Map && 
                      (item['name']?.toString().contains('تحليل') ?? false));
              
              if (hasLabTests && doc.data['status'] != 'paid') {
                await _db.updateDocument(
                  databaseId: AppwriteConfig.databaseId,
                  collectionId: AppwriteConfig.collectionInvoicesId,
                  documentId: doc.$id,
                  data: {'labPaid': true},
                );
                break;
              }
            } catch (e) {
              print('Error checking lab items: $e');
            }
          }
        }
      } else {
        final invoiceRes = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionInvoicesId,
          queries: [
            Query.equal('appointmentId', appointmentId),
            Query.equal('patientId', patientId),
          ],
        );

        for (var doc in invoiceRes.documents) {
          if (doc.data['status'] != 'paid') {
            await _db.updateDocument(
              databaseId: AppwriteConfig.databaseId,
              collectionId: AppwriteConfig.collectionInvoicesId,
              documentId: doc.$id,
              data: {'labPaid': true},
            );
          }
        }
      }
    } catch (e) {
      print('Error confirming lab payment: $e');
    }
  }

  Future<void> updateLabRequestStatus(String requestId, String newStatus) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: requestId,
        data: {'status': newStatus},
      );
    } catch (e) {
      throw Exception('Error updating lab request status: $e');
    }
  }

  Future<List<LabRequestModel>> searchLabRequests(String query) async {
    try {
      final allRequests = await getAllLabRequests();
      return allRequests
          .where((r) => 
              r.patientName?.toLowerCase().contains(query.toLowerCase()) ?? false ||
              r.patientId.toLowerCase().contains(query.toLowerCase()))
          .toList();
    } catch (e) {
      print('Error searching lab requests: $e');
      return [];
    }
  }

  Future<Map<String, int>> getDashboardStats() async {
    try {
      final pending = await getPendingLabRequests();
      final completed = await getCompletedLabRequests();
      
      return {
        'pending': pending.length,
        'completed': completed.length,
        'total': pending.length + completed.length,
      };
    } catch (e) {
      print('Error fetching dashboard stats: $e');
      return {'pending': 0, 'completed': 0, 'total': 0};
    }
  }

  Future<Map<String, double>> getAllLabTests() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        queries: [
          Query.equal('type', 'lab_test'),
          Query.limit(100),
        ],
      );
      
      final Map<String, double> tests = {};
      for (var doc in res.documents) {
        final name = doc.data['name']?.toString().trim() ?? '';
        final price = doc.data['price'] != null ? double.tryParse(doc.data['price'].toString()) ?? 0.0 : 0.0;
        if (name.isNotEmpty) {
          tests[name] = price;
        }
      }
      return tests;
    } catch (e) {
      print('Error fetching all lab tests: $e');
      return {};
    }
  }

  Future<void> saveDirectLabAnalysis({
    required String patientName,
    required int patientAge,
    required List<LabTestResult> results,
    required String notes,
    required bool isPaid,
  }) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: ID.unique(),
        data: {
          'patientId': 'unregistered_patient',
          'doctorId': 'direct_lab',
          'type': 'lab_result',
          'status': 'completed',
          'clinical_data': jsonEncode(results.map((r) => r.toJson()).toList()),
          'note': '$notes\n[العمر: $patientAge]\n[حالة الدفع: ${isPaid ? "تم الدفع" : "الدفع لاحقاً"}]',
          'timestamp': DateTime.now().toIso8601String(),
          'diagnosisDate': DateTime.now().toIso8601String(),
          'diagnosis': 'Direct Lab Analysis',
          'userId': 'unregistered_patient',
          'attendingPhysicianId': 'direct_lab',
          'hospitalLocation': 'Smart Hospital',
          'confidence': 100.0,
          'reason': 'unregistered:$patientName|$patientAge',
          'time': '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
          'appointmentDate': DateTime.now().toIso8601String(),
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );
    } catch (e) {
      throw Exception('Error saving direct lab analysis: $e');
    }
  }

  Future<List<LabRequestModel>> getAllAnalysesHistory() async {
    try {
      return await getAllLabRequests();
    } catch (e) {
      print('Error fetching analyses history: $e');
      return [];
    }
  }

  // Hospital Branding Settings
  Future<HospitalSettings> getHospitalSettings() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionHospitalSettingsId,
        queries: [Query.limit(1)],
      );

      if (res.documents.isNotEmpty) {
        return HospitalSettings.fromJson(res.documents.first.data);
      }
    } catch (e) {
      print('Error fetching hospital settings: $e');
    }
    return HospitalSettings(
      hospitalName: 'Smart Hospital',
      address: 'العنوان غير متوفر',
      phone: '0000000000',
      logoId: '',
    );
  }

  String getLogoUrl(String logoId) {
    if (logoId.isEmpty) return '';
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.bucketMedicalDocsId}/files/$logoId/view?project=${AppwriteConfig.projectId}';
  }

  Future<void> updateHospitalSettings(HospitalSettings settings) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionHospitalSettingsId,
        queries: [Query.limit(1)],
      );

      if (res.documents.isNotEmpty) {
        await _db.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionHospitalSettingsId,
          documentId: res.documents.first.$id,
          data: settings.toJson(),
        );
      } else {
        await _db.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionHospitalSettingsId,
          documentId: ID.unique(),
          data: settings.toJson(),
          permissions: [
            Permission.read(Role.any()),
          ],
        );
      }
    } catch (e) {
      throw Exception('Error updating hospital settings: $e');
    }
  }

  Future<String> uploadHospitalLogo(File file) async {
    try {
      final fileRes = await _storage.createFile(
        bucketId: AppwriteConfig.bucketMedicalDocsId,
        fileId: ID.unique(),
        file: InputFile.fromPath(path: file.path, filename: 'hospital_logo.png'),
        permissions: [
          Permission.read(Role.any()),
        ],
      );
      return fileRes.$id;
    } catch (e) {
      throw Exception('Error uploading logo: $e');
    }
  }
}
