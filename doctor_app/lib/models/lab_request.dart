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

class LabRequest {
  final String? documentId;
  final String patientId;
  final String? patientName;
  final String doctorId;
  final String? doctorName;
  final String? specialty;
  final List<LabTest> tests;
  final String notes;
  final String status;
  final String type;
  final DateTime requestDate;
  final DateTime? completionDate;
  final String? appointmentId;
  final String? labRequestId;

  LabRequest({
    this.documentId,
    required this.patientId,
    this.patientName,
    required this.doctorId,
    this.doctorName,
    this.specialty,
    required this.tests,
    required this.notes,
    this.status = 'pending',
    this.type = 'lab_request',
    required this.requestDate,
    this.completionDate,
    this.appointmentId,
    this.labRequestId,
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
      // Use reason field to link to appointment since appointmentId is not in schema
      'reason': appointmentId != null ? 'lab_link:$appointmentId' : 'Lab Test Request',
      'time': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'appointmentDate': now.toIso8601String(),
      'type': 'lab_request',
      'doctorId': doctorId,
    };
    
    // Explicitly remove fields not in schema to be extra safe
    data.remove('labRequestId');
    data.remove('appointmentId');
    
    return data;
  }

  factory LabRequest.fromJson(Map<String, dynamic> json) {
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

    return LabRequest(
      documentId: json['\$id'],
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'],
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'],
      specialty: json['specialty'],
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
      labRequestId: json['labRequestId'] ?? json['\$id'],
    );
  }
}

class LabResult {
  final String? documentId;
  final String patientId;
  final String? patientName;
  final String doctorId;
  final String? doctorName;
  final String? specialty;
  final String laboId;
  final List<LabTestResult> tests;
  final String notes;
  final String status;
  final String type;
  final DateTime resultDate;
  final String? labRequestId;
  final String? appointmentId;

  LabResult({
    this.documentId,
    required this.patientId,
    this.patientName,
    required this.doctorId,
    this.doctorName,
    this.specialty,
    required this.laboId,
    required this.tests,
    required this.notes,
    this.status = 'lab_completed',
    this.type = 'lab_result',
    required this.resultDate,
    this.labRequestId,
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
      'reason': appointmentId != null ? 'lab_link:$appointmentId' : 'Lab Results Completed',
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

  factory LabResult.fromJson(Map<String, dynamic> json) {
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
    final reason = json['reason'] as String?;
    if (extractedAppId == null && reason != null && reason.startsWith('lab_link:')) {
      extractedAppId = reason.replaceFirst('lab_link:', '');
    }

    return LabResult(
      documentId: json['\$id'],
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'],
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'],
      specialty: json['specialty'],
      laboId: json['laboId'] ?? '',
      tests: parseResults(),
      notes: json['note'] ?? json['notes'] ?? '',
      status: json['status'] ?? 'lab_completed',
      type: json['type'] ?? 'lab_result',
      resultDate: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      appointmentId: extractedAppId,
      labRequestId: json['labRequestId'] ?? json['\$id'],
    );
  }
}

class LabTestResult {
  final String name;
  final dynamic value;
  final String unit;
  final String? referenceRange;
  final String? interpretation;

  LabTestResult({
    required this.name,
    required this.value,
    required this.unit,
    this.referenceRange,
    this.interpretation,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'value': value,
      'unit': unit,
      'referenceRange': referenceRange,
      'interpretation': interpretation,
    };
  }

  factory LabTestResult.fromJson(Map<String, dynamic> json) {
    return LabTestResult(
      name: json['name'] ?? '',
      value: json['value'],
      unit: json['unit'] ?? '',
      referenceRange: json['referenceRange'],
      interpretation: json['interpretation'],
    );
  }
}
