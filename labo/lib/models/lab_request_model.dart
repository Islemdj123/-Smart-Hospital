import 'dart:convert';

class LabTest {
  final String name;
  final String? unit;
  final String? referenceRange;

  LabTest({
    required this.name,
    this.unit,
    this.referenceRange,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'unit': unit,
      'referenceRange': referenceRange,
    };
  }

  factory LabTest.fromJson(Map<String, dynamic> json) {
    return LabTest(
      name: json['name'] ?? '',
      unit: json['unit'],
      referenceRange: json['referenceRange'],
    );
  }
}

class LabRequestModel {
  final String? documentId;
  final String patientId;
  final String? patientName;
  final String doctorId;
  final String? doctorName;
  final List<LabTest> tests;
  final String notes;
  final String status;
  final String type;
  final DateTime requestDate;
  final DateTime? completionDate;
  final String? appointmentId;
  final String? reason;

  LabRequestModel({
    this.documentId,
    required this.patientId,
    this.patientName,
    required this.doctorId,
    this.doctorName,
    required this.tests,
    required this.notes,
    this.status = 'pending',
    this.type = 'lab_request',
    required this.requestDate,
    this.completionDate,
    this.appointmentId,
    this.reason,
  });

  Map<String, dynamic> toJson() {
    final now = DateTime.now();
    final data = {
      'patientId': patientId,
      'diagnosisDate': now.toIso8601String(),
      'diagnosis': 'Lab Request',
      'treatmentPlan': '',
      'attendingPhysicianId': doctorId,
      'hospitalLocation': 'Smart Hospital',
      'status': 'ongoing',
      'userId': patientId,
      'confidence': 0.0,
      'note': notes,
      'timestamp': now.toIso8601String(),
      'clinical_data': jsonEncode(tests.map((t) => t.toJson()).toList()),
      'reason': appointmentId != null ? 'lab_link:$appointmentId' : 'Lab Test Request',
      'time': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'appointmentDate': now.toIso8601String(),
      'type': 'lab_request',
      'doctorId': doctorId,
    };

    // Explicitly remove fields not in schema
    data.remove('labRequestId');
    data.remove('appointmentId');

    return data;
  }

  factory LabRequestModel.fromJson(Map<String, dynamic> json) {
    List<LabTest> parseTests() {
      try {
        final testsData = json['clinical_data'] ?? json['tests'];
        if (testsData == null) return [];

        if (testsData is String) {
          final decoded = jsonDecode(testsData);
          if (decoded is List) {
            return decoded.map((t) => LabTest.fromJson(t)).toList();
          }
        } else if (testsData is List) {
          return testsData
              .map((t) => LabTest.fromJson(t as Map<String, dynamic>))
              .toList();
        }
      } catch (e) {
        print('Error parsing tests: $e');
      }
      return [];
    }

    // Try to extract appointmentId from reason if it follows our pattern
    String? extractedAppId = json['appointmentId'];
    final reason = json['reason'] as String?;
    if (extractedAppId == null && reason != null && reason.startsWith('lab_link:')) {
      extractedAppId = reason.replaceFirst('lab_link:', '');
    }

    return LabRequestModel(
      documentId: json['\$id'],
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'],
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'],
      tests: parseTests(),
      notes: json['note'] ?? json['notes'] ?? '',
      status: json['status'] ?? 'pending',
      type: json['type'] ?? 'lab_request',
      requestDate: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      completionDate: json['completionDate'] != null
          ? DateTime.parse(json['completionDate'])
          : null,
      appointmentId: extractedAppId,
      reason: json['reason'],
    );
  }
}

class LabTestResult {
  final String name;
  final dynamic value;
  final String unit;
  final String? referenceRange;
  final String? interpretation;
  final double? price;

  LabTestResult({
    required this.name,
    required this.value,
    required this.unit,
    this.referenceRange,
    this.interpretation,
    this.price,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'value': value,
      'unit': unit,
      'referenceRange': referenceRange,
      'interpretation': interpretation,
      'price': price,
    };
  }

  factory LabTestResult.fromJson(Map<String, dynamic> json) {
    return LabTestResult(
      name: json['name'] ?? '',
      value: json['value'],
      unit: json['unit'] ?? '',
      referenceRange: json['referenceRange'],
      interpretation: json['interpretation'],
      price: json['price'] != null ? double.tryParse(json['price'].toString()) : null,
    );
  }
}

class LabResultModel {
  final String? documentId;
  final String patientId;
  final String? patientName;
  final String doctorId;
  final String laboId;
  final List<LabTestResult> tests;
  final String notes;
  final String status;
  final String type;
  final DateTime resultDate;
  final String? labRequestId;
  final String? reason; // Store reason for appointment linking
  final String? appointmentId;

  LabResultModel({
    this.documentId,
    required this.patientId,
    this.patientName,
    required this.doctorId,
    required this.laboId,
    required this.tests,
    required this.notes,
    this.status = 'lab_completed',
    this.type = 'lab_result',
    required this.resultDate,
    this.labRequestId,
    this.reason,
    this.appointmentId,
  });

  Map<String, dynamic> toJson() {
    final now = DateTime.now();
    final data = {
      'patientId': patientId,
      'diagnosisDate': now.toIso8601String(),
      'diagnosis': 'Lab Result',
      'treatmentPlan': '',
      'attendingPhysicianId': doctorId,
      'hospitalLocation': 'Smart Hospital',
      'status': 'completed',
      'userId': patientId,
      'confidence': 100.0,
      'note': notes,
      'timestamp': now.toIso8601String(),
      'clinical_data': jsonEncode(tests.map((t) => t.toJson()).toList()),
      // Maintain the link to the appointment
      'reason': appointmentId != null ? 'lab_link:$appointmentId' : (reason ?? 'Lab Results Completed'),
      'time': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'appointmentDate': now.toIso8601String(),
      'type': 'lab_result',
      'doctorId': doctorId,
    };
    
    // Explicitly remove fields not in schema
    data.remove('labRequestId');
    data.remove('appointmentId');
    
    return data;
  }

  factory LabResultModel.fromJson(Map<String, dynamic> json) {
    List<LabTestResult> parseResults() {
      try {
        final resultsData = json['clinical_data'];
        if (resultsData == null) return [];

        if (resultsData is String) {
          final decoded = jsonDecode(resultsData);
          if (decoded is List) {
            return decoded.map((r) => LabTestResult.fromJson(r)).toList();
          }
        } else if (resultsData is List) {
          return resultsData
              .map((r) => LabTestResult.fromJson(r as Map<String, dynamic>))
              .toList();
        }
      } catch (e) {
        print('Error parsing results: $e');
      }
      return [];
    }

    // Try to extract appointmentId from reason
    String? extractedAppId = json['appointmentId'];
    final reasonStr = json['reason'] as String?;
    if (extractedAppId == null && reasonStr != null && reasonStr.startsWith('lab_link:')) {
      extractedAppId = reasonStr.replaceFirst('lab_link:', '');
    }

    return LabResultModel(
      documentId: json['\$id'],
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'],
      doctorId: json['doctorId'] ?? '',
      laboId: json['laboId'] ?? '',
      tests: parseResults(),
      notes: json['note'] ?? json['notes'] ?? '',
      status: json['status'] ?? 'lab_completed',
      type: json['type'] ?? 'lab_result',
      resultDate: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      labRequestId: json['labRequestId'] ?? json['\$id'],
      reason: json['reason'],
      appointmentId: extractedAppId,
    );
  }
}

class LaboUser {
  final String userId;
  final String username;
  final String email;
  final String role;
  final String verificationStatus;
  final String? fullName;
  final String? specialty;
  final DateTime createdAt;
  final String? roomNumber;
  final String? department;
  final Map<String, dynamic>? workSchedule;

  LaboUser({
    required this.userId,
    required this.username,
    required this.email,
    required this.role,
    required this.verificationStatus,
    this.fullName,
    this.specialty,
    required this.createdAt,
    this.roomNumber,
    this.department,
    this.workSchedule,
  });

  factory LaboUser.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? parsedSchedule;
    var rawSchedule = json['workSchedule'];
    
    if (rawSchedule != null) {
      if (rawSchedule is String && rawSchedule.isNotEmpty) {
        try {
          parsedSchedule = jsonDecode(rawSchedule);
        } catch (e) {
          print('Error decoding workSchedule string: $e');
        }
      } else if (rawSchedule is Map) {
        parsedSchedule = Map<String, dynamic>.from(rawSchedule);
      }
    }

    return LaboUser(
      userId: json['\$id'] ?? json['userId'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      verificationStatus: json['verificationStatus'] ?? 'pending',
      fullName: json['fullName'],
      specialty: json['specialty'],
      createdAt: json['\$createdAt'] != null 
          ? DateTime.parse(json['\$createdAt']) 
          : DateTime.now(),
      roomNumber: json['roomNumber'],
      department: json['department'],
      workSchedule: parsedSchedule,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'username': username,
      'email': email,
      'role': role,
      'verificationStatus': verificationStatus,
      'fullName': fullName,
      'specialty': specialty,
      'roomNumber': roomNumber,
      'department': department,
      'workSchedule': workSchedule,
    };
  }
}
