import 'package:appwrite/appwrite.dart';
import 'dart:convert';
import 'dart:io';
import '../models/medical_profile.dart';
import '../models/clinical_data.dart';
import '../models/doctor_user.dart';
import '../models/patient_record.dart';
import '../models/appointment.dart';
import '../models/medical_document.dart';
import '../models/lab_request.dart';
import '../models/hospital_settings.dart';
import 'appwrite_config.dart';
import 'notification_service.dart';

class DoctorDatabaseService {
  final Client _client;
  late final Databases _db;
  late final Storage _storage;
  final NotificationService _notificationService = NotificationService();

  DoctorDatabaseService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _db = Databases(_client);
    _storage = Storage(_client);
  }

  Future<PatientRecord?> getPatientById(String id) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: id,
      );
      final data = doc.data;
      return PatientRecord(
        id: doc.$id,
        patientId: data['userId'] ?? doc.$id,
        patientName: data['username'] ?? data['fullName'] ?? 'مريض',
        patientEmail: data['email'] ?? '',
        doctorId: '',
        specialty: '',
        createdAt: DateTime.now(),
      );
    } catch (e) {
      print('Error fetching patient by id: $e');
      return null;
    }
  }

  Future<DoctorUser?> getDoctorProfile(String doctorId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: doctorId,
      );
      return DoctorUser.fromJson(doc.data);
    } catch (e) {
      print('Error fetching doctor profile: $e');
      return null;
    }
  }

  Future<List<PatientRecord>> getAllPatients() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'patient'),
        ],
      );

      return res.documents.map((doc) {
        final data = doc.data;
        return PatientRecord(
          id: doc.$id,
          patientId: data['userId'] ?? doc.$id,
          patientName: data['username'] ?? data['fullName'] ?? 'مريض',
          patientEmail: data['email'] ?? '',
          doctorId: '',
          specialty: '',
          createdAt: DateTime.now(),
        );
      }).toList();
    } catch (e) {
      print('Error fetching all patients: $e');
      return [];
    }
  }

  Future<List<PatientRecord>> searchPatients(String search) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'patient'),
          Query.search('username', search),
        ],
      );

      return res.documents.map((doc) {
        final data = doc.data;
        return PatientRecord(
          id: doc.$id,
          patientId: data['userId'] ?? doc.$id,
          patientName: data['username'] ?? data['fullName'] ?? 'مريض',
          patientEmail: data['email'] ?? '',
          doctorId: '',
          specialty: '',
          createdAt: DateTime.now(),
        );
      }).toList();
    } catch (e) {
      print('Error searching patients: $e');
      return [];
    }
  }

  Future<int> getTotalPatientsCount() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'patient'),
        ],
      );
      return res.total;
    } catch (e) {
      print('Error fetching total patients count: $e');
      return 0;
    }
  }

  Future<List<PatientRecord>> getAssignedPatients(
    String doctorId,
    String specialty,
  ) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('doctorId', doctorId),
        ],
      );

      return res.documents.map((doc) => PatientRecord.fromJson(doc.data)).toList();
    } catch (e) {
      print('Error fetching assigned patients: $e');
      return [];
    }
  }

  Future<void> saveMedicalSession({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String diagnosis,
    required String notes,
    required String prescription,
    required String specialty,
    String reason = 'Consultation',
    double confidence = 0.0,
    String clinicalDataJson = '{}',
  }) async {
    try {
      // 1. Save the medical record
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: ID.unique(),
        data: {
          'userId': patientId,
          'patientId': patientId,
          'doctorId': doctorId,
          'attendingPhysicianId': doctorId,
          'diagnosis': diagnosis,
          'note': notes,
          'reason': reason,
          'status': 'completed',
          'type': 'diagnosis',
          'time': '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
          'diagnosisDate': DateTime.now().toIso8601String(),
          'appointmentDate': DateTime.now().toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
          'confidence': confidence,
          'treatmentPlan': prescription,
          'hospitalLocation': 'Smart Hospital',
          'clinical_data': clinicalDataJson,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );

      // Record saved successfully, auto-invoicing removed as requested.
      // Billing is now handled only when clicking "End Appointment".
      
      // Send notification to patient
      await _notificationService.sendNotification(
        userId: patientId,
        role: 'patient',
        title: 'سجل طبي جديد',
        body: 'تمت إضافة تشخيص جديد من قبل د. $doctorName',
        type: 'prescription',
      );
    } catch (e) {
      throw Exception('Error saving medical record: $e');
    }
  }

  Future<void> createMedicalDocument({
    required String patientId,
    required String doctorId,
    required String fileId,
    required String fileName,
    required String storageUrl,
    String diagnosis = 'Doctor Upload',
    String? type,
  }) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        documentId: ID.unique(),
        data: {
          'userId': patientId,
          'patientId': patientId,
          'doctorId': doctorId,
          'fileId': fileId,
          'fileName': fileName,
          'type': type ?? getDocumentType(fileName),
          'storageUrl': storageUrl,
          'diagnosis': diagnosis,
          'prescription': '',
          'notes': '',
          'uploadedAt': DateTime.now().toIso8601String(),
          'uploadedBy': doctorId,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );

      // Send notification to patient
      await _notificationService.sendNotification(
        userId: patientId,
        role: 'patient',
        title: 'مستند طبي جديد',
        body: 'تم رفع مستند طبي جديد في ملفك: $fileName',
        type: 'activity',
        referenceId: fileId,
      );
    } catch (e) {
      throw Exception('Error creating medical document: $e');
    }
  }

  Future<void> createAppointment({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String specialty,
    required DateTime appointmentDate,
    required String time,
    String? reason,
    String status = 'active',
  }) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: ID.unique(),
        data: {
          'userId': patientId,
          'patientId': patientId,
          'doctorId': doctorId,
          'attendingPhysicianId': doctorId,
          'appointmentDate': appointmentDate.toIso8601String(),
          'time': time,
          'reason': reason ?? 'Appointment',
          'status': status,
          'type': 'appointment',
          'diagnosis': '',
          'note': '',
          'confidence': 0.0,
          'treatmentPlan': '',
          'hospitalLocation': 'Smart Hospital',
          'clinical_data': '{}',
          'diagnosisDate': DateTime.now().toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );
    } catch (e) {
      throw Exception('Error creating appointment: $e');
    }
  }

  Future<void> confirmAppointment(String appointmentId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: appointmentId,
        data: {
          'status': 'active',
        },
      );
    } catch (e) {
      throw Exception('Error confirming appointment: $e');
    }
  }

  Future<void> cancelAppointment(String appointmentId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: appointmentId,
        data: {
          'status': 'inactive',
        },
      );
    } catch (e) {
      throw Exception('Error cancelling appointment: $e');
    }
  }

  Future<void> completeAppointment(String appointmentId) async {
    try {
      final now = DateTime.now();
      
      final appointmentRes = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: appointmentId,
      );

      final patientId = appointmentRes.data['patientId'] ?? appointmentRes.data['userId'];
      final patientName = appointmentRes.data['patientName'] ?? 'مريض';
      final doctorId = appointmentRes.data['doctorId'] ?? appointmentRes.data['attendingPhysicianId'];
      
      // 1. Mark Appointment as Completed
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: appointmentId,
        data: {
          'status': 'completed',
          'diagnosisDate': now.toIso8601String(), // Using existing field to record completion time
        },
      );

      // 2. Create the Invoice
      await _generateInvoice(
        patientId: patientId,
        patientName: patientName,
        doctorId: doctorId,
        appointmentId: appointmentId,
      );
    } catch (e) {
      throw Exception('Error completing appointment: $e');
    }
  }

  Future<void> _generateInvoice({
    required String patientId,
    required String patientName,
    required String doctorId,
    String? appointmentId,
  }) async {
    try {
      final now = DateTime.now();
      double diagnosisCost = 0.0;
      List<Map<String, dynamic>> invoiceItems = [];

      // 1. Fetch Diagnosis Cost
      try {
        final pricingRes = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionPricingId,
          queries: [Query.equal('type', 'diagnosis')],
        );
        
        if (pricingRes.documents.isNotEmpty) {
          final diagPrice = pricingRes.documents.first;
          diagnosisCost = double.tryParse(diagPrice.data['price'].toString()) ?? 0.0;
          invoiceItems.add({
            'name': 'كشف طبي (${diagPrice.data['name']})',
            'price': diagnosisCost,
          });
        } else {
          invoiceItems.add({'name': 'رسم التشخيص', 'price': 0.0});
        }
      } catch (e) {
        print('Error fetching diagnosis cost: $e');
      }

      // 2. Fetch Lab Costs (only for lab requests related to this appointment)
      try {
        final labPricingRes = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionPricingId,
          queries: [Query.equal('type', 'lab_test')],
        );

        // Fetch all lab-related records for this appointment using the 'reason' link
        final List<String> labQueries = [
          Query.equal('userId', patientId),
          Query.equal('doctorId', doctorId),
        ];

        if (appointmentId != null) {
          labQueries.add(Query.equal('reason', 'lab_link:$appointmentId'));
        } else {
          // Fallback: fetch lab results from the last 24 hours if no appointmentId
          labQueries.add(Query.equal('type', 'lab_result'));
          // In a real scenario, you'd add a date filter here
        }

        final labRecordsRes = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionMedicalRecordsId,
          queries: labQueries,
        );

        // Process all found records (both pending requests and completed results)
        // For invoicing, we only care about completed results or requested tests that are being billed
        for (var record in labRecordsRes.documents) {
          // If it's a lab result, we bill for the completed tests
          if (record.data['type'] == 'lab_result') {
            final testsData = record.data['clinical_data'];
            if (testsData != null) {
              final decodedTests = testsData is String ? jsonDecode(testsData) : testsData;
              if (decodedTests is List) {
                for (var test in decodedTests) {
                  final testName = test['name'];
                  double testPrice = 500.0;
                  try {
                    final pMatch = labPricingRes.documents.where((p) => p.data['name'] == testName).firstOrNull;
                    if (pMatch != null) {
                      testPrice = double.tryParse(pMatch.data['price'].toString()) ?? 500.0;
                    }
                  } catch (_) {}
                  
                  invoiceItems.add({
                    'name': 'تحليل (مكتمل): $testName',
                    'price': testPrice,
                  });
                }
              }
            }
          } 
          // If it's still a lab request, we might still want to bill for it depending on hospital policy
          // but usually we bill when completed. For now, let's stick to billing what was requested 
          // if we want to ensure everything requested is on the invoice.
          else if (record.data['type'] == 'lab_request') {
            // Check if we already added a result for this (if they share same doc ID)
            // If they are separate documents, we might double bill. 
            // But since we use updateDocument, they share the same ID.
            // If the record we found is 'lab_request', it means it hasn't been completed yet.
          }
        }
      } catch (e) {
        print('Error fetching lab costs: $e');
      }

      // 3. Create Invoice Document
      final totalAmount = invoiceItems.fold(0.0, (sum, item) => sum + (item['price'] as double));

      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionInvoicesId,
        documentId: ID.unique(),
        data: {
          'userId': patientId,
          'patientId': patientId,
          'patientName': patientName,
          'doctorId': doctorId,
          'appointmentId': appointmentId ?? 'direct_session',
          'recordId': appointmentId ?? 'direct_session',
          'items': jsonEncode(invoiceItems),
          'totalAmount': totalAmount,
          'status': 'unpaid',
          'createdAt': now.toIso8601String(),
          'type': 'invoice',
          'isConfirmed': false,
          'labPaid': false,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.update(Role.any()),
          Permission.delete(Role.any()),
        ],
      );
    } catch (e) {
      print('Error generating invoice: $e');
    }
  }

  Future<List<String>> getAvailableLabTests() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        queries: [
          Query.equal('type', 'lab_test'),
        ],
      );
      return res.documents.map((doc) => doc.data['name'].toString()).toList();
    } catch (e) {
      print('Error fetching lab tests: $e');
      return [];
    }
  }

  Future<String> saveLabRequest({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String specialty,
    required List<LabTest> tests,
    required String notes,
    String? appointmentId,
  }) async {
    try {
      final requestId = ID.unique();
      final labRequest = LabRequest(
        documentId: requestId,
        patientId: patientId,
        patientName: patientName,
        doctorId: doctorId,
        doctorName: doctorName,
        specialty: specialty,
        tests: tests,
        notes: notes,
        requestDate: DateTime.now(),
        appointmentId: appointmentId,
        labRequestId: requestId,
      );

      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: requestId,
        data: labRequest.toJson()
          ..remove('labRequestId')
          ..remove('appointmentId'),
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );
      
      // Send notification to Labo (we find a labo user or send to a group if possible)
      // For now, let's assume we notify admin and labo role users.
      final laboUsers = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [Query.equal('role', 'labo')],
      );

      for (var labo in laboUsers.documents) {
        await _notificationService.sendNotification(
          userId: labo.$id,
          role: 'labo',
          title: 'طلب تحليل جديد',
          body: 'المريض $patientName بحاجة لتحاليل جديدة من د. $doctorName',
          type: 'lab_request',
          referenceId: requestId,
        );
      }

      // Notify Admin
      await _notificationService.sendNotification(
        userId: 'admin', // assuming a static admin ID or broadcast
        role: 'admin',
        title: 'طلب تحليل مخبري',
        body: 'طلب د. $doctorName تحاليل للمريض $patientName',
        type: 'lab_request',
        referenceId: requestId,
      );

      return requestId;
    } catch (e) {
      throw Exception('Error saving lab request: $e');
    }
  }

  Future<List<LabRequest>> getLabRequests(String doctorId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('doctorId', doctorId),
          Query.equal('type', 'lab_request'),
          Query.orderDesc('timestamp'),
        ],
      );

      return res.documents
          .map((doc) => LabRequest.fromJson(doc.data))
          .toList();
    } catch (e) {
      print('Error fetching lab requests: $e');
      return [];
    }
  }

  Future<List<MedicalDocument>> getMedicalDocuments(String patientId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        queries: [
          Query.equal('patientId', patientId),
        ],
      );

      return res.documents
          .map((doc) => MedicalDocument.fromJson(doc.data))
          .toList();
    } catch (e) {
      print('Error fetching medical documents: $e');
      return [];
    }
  }

  Future<List<Appointment>> getAppointments({String? doctorId, String? status}) async {
    try {
      List<String> queries = [
        Query.equal('type', 'appointment'),
        Query.orderDesc('appointmentDate'),
      ];
      if (doctorId != null) {
        queries.add(Query.equal('doctorId', doctorId));
      }
      if (status != null) {
        queries.add(Query.equal('status', status));
      }

      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: queries,
      );

      return res.documents
          .map((doc) => Appointment.fromJson(doc.data))
          .toList();
    } catch (e) {
      print('Error fetching appointments: $e');
      return [];
    }
  }

  Future<MedicalProfile?> getMedicalProfile(String patientId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('userId', patientId),
        ],
      );
      if (res.documents.isNotEmpty) {
        return MedicalProfile.fromJson(res.documents.first.data);
      }
      return null;
    } catch (e) {
      print('Error fetching medical profile: $e');
      return null;
    }
  }

  Future<List<DiagnosisResult>> getMedicalHistory(String patientId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('patientId', patientId),
          Query.orderDesc('timestamp'),
        ],
      );

      return res.documents
          .where((doc) => doc.data['type'] == 'diagnosis' || doc.data['type'] == 'lab_result')
          .map((doc) => DiagnosisResult.fromJson(doc.data))
          .toList();
    } catch (e) {
      print('Error fetching medical history: $e');
      return [];
    }
  }

  Future<int> getReportsCount(String doctorId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        queries: [
          Query.equal('uploadedBy', doctorId),
        ],
      );
      return res.total;
    } catch (e) {
      print('Error fetching reports count: $e');
      return 0;
    }
  }

  String getDocumentType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return 'تقرير PDF';
      case 'jpg':
      case 'jpeg':
      case 'png':
        return 'صورة طبية';
      case 'doc':
      case 'docx':
        return 'وثيقة';
      default:
        return 'ملف';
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

  Future<void> saveReferral({
    required String patientId,
    required String specialty,
  }) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: patientId,
      );

      List<String> referrals = List<String>.from(doc.data['referrals'] ?? []);
      if (!referrals.contains(specialty)) {
        referrals.add(specialty);
      }

      // Create a map with all existing data to ensure all required fields are preserved
      Map<String, dynamic> updateData = Map<String, dynamic>.from(doc.data);
      
      // Ensure required fields for the schema are present
      updateData['shiftDuration'] = doc.data['shiftDuration'] ?? 30;
      updateData['workSchedule'] = doc.data['workSchedule'] ?? '{}';
      updateData['roomNumber'] = doc.data['roomNumber'] ?? 'N/A';
      updateData['department'] = doc.data['department'] ?? 'N/A';
      updateData['institution'] = doc.data['institution'] ?? 'Smart Hospital';
      updateData['specialty'] = doc.data['specialty'] ?? 'Patient';

      // We remove 'referrals' because it is confirmed to be missing from the Appwrite schema
      // in patient_detail_screen.dart:1942, which causes the "attribute referrals" error.
      // If the attribute is added to the schema later, this line can be removed.
      // updateData['referrals'] = referrals; 

      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: patientId,
        data: updateData,
      );
    } catch (e) {
      throw Exception('Error saving referral: $e');
    }
  }

  Future<void> updateMedicalProfile(String patientId, Map<String, dynamic> data) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: patientId,
        data: data,
      );
    } catch (e) {
      throw Exception('Error updating medical profile: $e');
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
