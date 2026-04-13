import 'package:appwrite/appwrite.dart';
import 'dart:convert';
import 'dart:io';
import '../models/admin_user.dart';
import '../models/doctor_for_verification.dart';
import '../models/patient_for_registration.dart';
import '../models/appointment.dart';
import '../models/pricing_setting.dart';
import '../models/invoice.dart';
import '../models/hospital_settings.dart';
import '../models/announcement.dart';
import 'appwrite_config.dart';
import 'notification_service.dart';
import 'password_generator.dart';
import '../utils/french_validator.dart';

class AdminDatabaseService {
  final Client _client;
  late final Databases _db;
  late final Account _account;
  late final Storage _storage;
  final NotificationService _notificationService = NotificationService();

  AdminDatabaseService()
      : _client = Client()
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId) {
    _db = Databases(_client);
    _account = Account(_client);
    _storage = Storage(_client);
  }

  Future<AdminUser?> getAdminProfile(String adminId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: adminId,
      );
      return AdminUser.fromJson(doc.data);
    } catch (e) {
      print('Error fetching admin profile: $e');
      return null;
    }
  }

  Future<List<DoctorForVerification>> getPendingDoctors() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'doctor'),
          Query.equal('verificationStatus', 'pending'),
        ],
      );

      return res.documents
          .map((doc) => DoctorForVerification.fromJson(doc.data))
          .toList();
    } catch (e) {
      print('Error fetching pending doctors: $e');
      return [];
    }
  }

  Future<void> approveDoctorVerification(String doctorId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: doctorId,
        data: {
          'verificationStatus': 'approved',
        },
      );

      // Notify Doctor
      await _notificationService.sendNotification(
        userId: doctorId,
        role: 'doctor',
        title: 'تم تفعيل حسابك',
        body: 'تهانينا، تم قبول طلب انضمامك للنظام من قبل الإدارة',
        type: 'activity',
      );
    } catch (e) {
      throw Exception('Error approving doctor: $e');
    }
  }

  Future<void> rejectDoctorVerification(String doctorId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: doctorId,
        data: {
          'verificationStatus': 'rejected',
        },
      );
    } catch (e) {
      throw Exception('Error rejecting doctor: $e');
    }
  }

  Future<PatientForRegistration> registerPatient({
    required String fullName,
    required String email,
  }) async {
    try {
      final username = email.split('@')[0];
      final usernameError = FrenchValidator.validateUsername(username);
      if (usernameError != null) {
        throw Exception(usernameError);
      }

      final password = PasswordGenerator.generate();
      
      final user = await _account.create(
        userId: ID.unique(),
        email: email,
        password: password,
      );

      final actualUserId = user.$id;

      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: actualUserId,
        data: {
          'userId': actualUserId,
          'username': email.split('@')[0],
          'email': email,
          'fullName': fullName,
          'role': 'patient',
          'verificationStatus': 'approved',
        },
        permissions: [
          Permission.read(Role.user(actualUserId)),
          Permission.update(Role.user(actualUserId)),
          Permission.delete(Role.user(actualUserId)),
        ],
      );

      // Notify Patient (if they could login immediately)
      await _notificationService.sendNotification(
        userId: actualUserId,
        role: 'patient',
        title: 'مرحباً بك في المستشفى الذكي',
        body: 'تم إنشاء حسابك بنجاح. يمكنك الآن الدخول باستخدام بريدك الإلكتروني',
        type: 'activity',
      );

      return PatientForRegistration(
        id: actualUserId,
        email: email,
        fullName: fullName,
        generatedPassword: password,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      throw Exception('Error registering patient: $e');
    }
  }

  Future<int> getTotalPatients() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [Query.equal('role', 'patient')],
      );
      return res.total;
    } catch (e) {
      return 0;
    }
  }

  Future<int> getTotalDoctors() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [Query.equal('role', 'doctor')],
      );
      return res.total;
    } catch (e) {
      return 0;
    }
  }

  Future<int> getPendingDoctorsCount() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'doctor'),
          Query.equal('verificationStatus', 'pending'),
        ],
      );
      return res.total;
    } catch (e) {
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getRecentMedicalDocuments() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        queries: [Query.limit(5)],
      );

      return res.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print('Error fetching recent documents: $e');
      return [];
    }
  }

  Future<List<Appointment>> getAppointments({String? status}) async {
    try {
      List<String> queries = [
        Query.equal('type', 'appointment'),
        Query.orderDesc('appointmentDate'),
      ];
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

  Future<void> createAppointment({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String specialty,
    required DateTime appointmentDate,
    required String time,
    String? reason,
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
          'appointmentDate': appointmentDate.toIso8601String(),
          'diagnosisDate': DateTime.now().toIso8601String(),
          'time': time,
          'reason': reason ?? 'Admin Scheduled Appointment',
          'status': 'active',
          'type': 'appointment',
          'diagnosis': '',
          'note': '',
          'confidence': 0.0,
          'treatmentPlan': '',
          'attendingPhysicianId': doctorId,
          'hospitalLocation': 'Smart Hospital',
          'clinical_data': '{}',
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

  Future<List<Map<String, dynamic>>> getAllDoctors() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'doctor'),
          Query.equal('verificationStatus', 'approved'),
        ],
      );
      return res.documents.map((doc) => {
        'id': doc.$id,
        'fullName': doc.data['fullName'] ?? 'Dr. ${doc.data['username']}',
        'specialty': doc.data['specialty'] ?? 'General',
        'role': 'doctor',
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllPatients() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'patient'),
        ],
      );
      return res.documents.map((doc) => {
        'id': doc.$id,
        'fullName': doc.data['fullName'] ?? doc.data['username'] ?? 'Patient',
        'role': 'patient',
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<int> getAppointmentsTodayCount() async {
    try {
      final today = DateTime.now();
      final todayString =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.startsWith('appointmentDate', todayString),
          Query.equal('type', 'appointment'),
        ],
      );
      return res.total;
    } catch (e) {
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllAppointments() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('type', 'appointment'),
          Query.orderDesc('appointmentDate'),
        ],
      );

      return res.documents.map((doc) => {
        ...doc.data,
        r'$id': doc.$id,
      }).toList();
    } catch (e) {
      print('Error fetching all appointments: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllMedicalDocuments() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        queries: [Query.orderDesc('uploadedAt')],
      );
      return res.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print('Error fetching medical documents: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllMedicalRecords() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [Query.orderDesc('timestamp')],
      );
      return res.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print('Error fetching medical records: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllLabWorkers() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        queries: [
          Query.equal('role', 'labo'),
          Query.equal('verificationStatus', 'approved'),
        ],
      );
      return res.documents.map((doc) => {
        'id': doc.$id,
        'fullName': doc.data['fullName'] ?? 'Lab Technician ${doc.data['username']}',
        'specialty': doc.data['specialty'] ?? 'Laboratory',
        'role': 'labo',
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> updateUserProfile(String userId, Map<String, dynamic> data) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: userId,
        data: data,
      );
    } catch (e) {
      throw Exception('Error updating user profile: $e');
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionUserProfilesId,
        documentId: userId,
      );
      return doc.data;
    } catch (e) {
      return null;
    }
  }

  Future<void> scheduleAppointment({
    required String appointmentId,
    required String status,
  }) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        documentId: appointmentId,
        data: {
          'status': status,
        },
      );
    } catch (e) {
      throw Exception('Error updating appointment status: $e');
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      await _db.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionAnnouncementsId,
        documentId: id,
      );
    } catch (e) {
      throw Exception('Error deleting announcement: $e');
    }
  }

  // Announcement Management
  Future<String?> uploadAnnouncementImage(File file) async {
    try {
      final res = await _storage.createFile(
        bucketId: AppwriteConfig.bucketAnnouncementsId,
        fileId: ID.unique(),
        file: InputFile.fromPath(path: file.path),
      );
      return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.bucketAnnouncementsId}/files/${res.$id}/view?project=${AppwriteConfig.projectId}';
    } catch (e) {
      print('Error uploading announcement image: $e');
      return null;
    }
  }

  Future<void> createAnnouncement({
    required String title,
    required String content,
    String? imageUrl,
  }) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionAnnouncementsId,
        documentId: ID.unique(),
        data: {
          'title': title,
          'content': content,
          'imageUrl': imageUrl,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()), // Allow public write for admin (can be restricted later)
        ],
      );
    } catch (e) {
      throw Exception('Error creating announcement: $e');
    }
  }

  Future<List<Announcement>> getAnnouncements() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionAnnouncementsId,
        queries: [Query.orderDesc('\$createdAt')],
      );
      return res.documents
          .map((doc) => Announcement.fromMap({...doc.data, '\$id': doc.$id, '\$createdAt': doc.$createdAt}))
          .toList();
    } catch (e) {
      print('Error fetching announcements: $e');
      return [];
    }
  }

  // Pricing & Billing
  Future<List<PricingSetting>> getPricingSettings() async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
      );
      return res.documents.map((doc) => PricingSetting.fromJson({...doc.data, r'$id': doc.$id})).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addPricingSetting(PricingSetting setting) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        documentId: ID.unique(),
        data: setting.toJson(),
      );
    } catch (e) {
      throw Exception('Error adding price setting: $e');
    }
  }

  Future<void> updatePricingSetting(String id, double price) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        documentId: id,
        data: {'price': price},
      );
    } catch (e) {
      throw Exception('Error updating price: $e');
    }
  }

  Future<void> deletePricingSetting(String id) async {
    try {
      await _db.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionPricingId,
        documentId: id,
      );
    } catch (e) {
      throw Exception('Error deleting price: $e');
    }
  }

  Future<void> syncMissingInvoices(String patientId, String patientName) async {
    try {
      // 1. Get all invoices for this patient
      final existingInvoices = await getPatientInvoices(patientId);
      final invoicedRecordIds = existingInvoices.map((i) => i.appointmentId ?? i.recordId).toSet();

      // 2. Get all medical records (appointments/diagnoses/lab results)
      final records = await getPatientMedicalRecords(patientId);
      
      if (records.isEmpty) return;

      // 3. Get Pricing
      final pricing = await getPricingSettings();
      final diagnosisPrice = pricing.where((p) => p.type == 'diagnosis').firstOrNull;
      final labPricing = pricing.where((p) => p.type == 'lab_test').toList();

      // 4. Create missing invoices only for records with actual clinical work
      for (var record in records) {
        final recordId = record[r'$id'];
        
        // Skip if already invoiced
        if (invoicedRecordIds.contains(recordId)) continue;

        final recordType = record['type'] ?? '';
        final recordStatus = record['status'] ?? '';
        final diagnosis = record['diagnosis'] ?? '';
        final notes = record['note'] ?? '';

        List<InvoiceItem> items = [];

        // Bill completed appointments with actual diagnosis/clinical notes
        if (recordType == 'appointment' && recordStatus == 'completed') {
          if (diagnosis.isEmpty && notes.isEmpty) {
            continue;
          }
          if (diagnosisPrice != null) {
            items.add(InvoiceItem(name: diagnosisPrice.name, price: diagnosisPrice.price));
          }
        }
        // Bill completed diagnosis records (from saveMedicalSession)
        else if (recordType == 'diagnosis' && recordStatus == 'completed') {
          if (diagnosis.isEmpty && notes.isEmpty) {
            continue;
          }
          if (diagnosisPrice != null) {
            items.add(InvoiceItem(name: diagnosisPrice.name, price: diagnosisPrice.price));
          }
        }
        // Bill completed lab results
        else if (recordType == 'lab_result' && recordStatus == 'completed') {
          final clinicalDataStr = record['clinical_data'];
          if (clinicalDataStr != null && clinicalDataStr.toString().isNotEmpty) {
            try {
              final clinicalData = clinicalDataStr is String ? jsonDecode(clinicalDataStr) : clinicalDataStr;
              if (clinicalData is List) {
                for (var test in clinicalData) {
                  final testName = test['name'] ?? 'Unknown Test';
                  final labPrice = labPricing.where((p) => p.name == testName).firstOrNull;
                  final price = labPrice?.price ?? 500.0;
                  items.add(InvoiceItem(name: 'تحليل: $testName', price: price));
                }
              }
            } catch (e) {
              print('Error parsing lab test data: $e');
            }
          }
        }

        if (items.isNotEmpty) {
          final invoice = Invoice(
            id: '',
            patientId: patientId,
            patientName: patientName,
            items: items,
            totalAmount: items.fold(0.0, (sum, item) => sum + item.price),
            status: 'unpaid',
            createdAt: record['timestamp'] != null ? DateTime.parse(record['timestamp']) : DateTime.now(),
            appointmentId: recordId,
            recordId: recordId,
            doctorId: record['doctorId'] ?? record['attendingPhysicianId'],
          );

          await createInvoice(invoice);
        }
      }
    } catch (e) {
      print('Error syncing missing invoices: $e');
      throw Exception('Failed to sync invoices: $e');
    }
  }

  Future<void> createInvoice(Invoice invoice) async {
    try {
      await _db.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionInvoicesId,
        documentId: ID.unique(),
        data: invoice.toJson(),
        permissions: [
          Permission.read(Role.any()), 
          Permission.update(Role.any()), 
          Permission.delete(Role.any()),
        ],
      );
    } catch (e) {
      throw Exception('Error creating invoice: $e');
    }
  }

  Future<List<Invoice>> getPatientInvoices(String patientId) async {
    try {
      // Try searching by patientId first
      var res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionInvoicesId,
        queries: [
          Query.equal('patientId', patientId),
          Query.orderDesc('createdAt'),
        ],
      );

      // If nothing found, try by userId as fallback
      if (res.documents.isEmpty) {
        res = await _db.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.collectionInvoicesId,
          queries: [
            Query.equal('userId', patientId),
            Query.orderDesc('createdAt'),
          ],
        );
      }

      return res.documents.map((doc) => Invoice.fromJson({...doc.data, r'$id': doc.$id})).toList();
    } catch (e) {
      print('Error fetching patient invoices ($patientId): $e');
      return [];
    }
  }

  Future<void> confirmInvoice(String invoiceId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionInvoicesId,
        documentId: invoiceId,
        data: {'isConfirmed': true},
      );
    } catch (e) {
      throw Exception('Error confirming invoice: $e');
    }
  }

  Future<void> markInvoiceAsPaid(String invoiceId) async {
    try {
      await _db.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionInvoicesId,
        documentId: invoiceId,
        data: {'status': 'paid'},
      );
    } catch (e) {
      throw Exception('Error marking invoice as paid: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getPatientMedicalDocuments(String patientId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalDocumentsId,
        queries: [
          Query.equal('patientId', patientId),
          Query.orderDesc('uploadedAt'),
        ],
      );
      return res.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print('Error fetching patient documents: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getPatientMedicalRecords(String patientId) async {
    try {
      final res = await _db.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.collectionMedicalRecordsId,
        queries: [
          Query.equal('userId', patientId),
          Query.orderDesc('timestamp'),
        ],
      );
      return res.documents.map((doc) => doc.data).toList();
    } catch (e) {
      print('Error fetching patient records: $e');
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
    // Return default settings if none found
    return HospitalSettings(
      hospitalName: 'Smart Hospital',
      address: 'العنوان غير متوفر',
      phone: '0000000000',
      logoId: '',
    );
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

  String getLogoUrl(String logoId) {
    if (logoId.isEmpty) return '';
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.bucketMedicalDocsId}/files/$logoId/view?project=${AppwriteConfig.projectId}';
  }
}
