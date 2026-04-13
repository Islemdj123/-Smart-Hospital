import 'dart:convert';

class DoctorForVerification {
  final String id;
  final String email;
  final String fullName;
  final String specialty;
  final String institution;
  final String verificationStatus;
  final DateTime createdAt;
  final String? documentFileId;
  final String? documentStorageUrl;
  final String? roomNumber;
  final String? department;
  final Map<String, dynamic>? workSchedule;

  DoctorForVerification({
    required this.id,
    required this.email,
    required this.fullName,
    required this.specialty,
    required this.institution,
    required this.verificationStatus,
    required this.createdAt,
    this.documentFileId,
    this.documentStorageUrl,
    this.roomNumber,
    this.department,
    this.workSchedule,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'specialty': specialty,
      'institution': institution,
      'verificationStatus': verificationStatus,
      'createdAt': createdAt.toIso8601String(),
      'documentFileId': documentFileId,
      'documentStorageUrl': documentStorageUrl,
      'roomNumber': roomNumber,
      'department': department,
      'workSchedule': workSchedule,
    };
  }

  factory DoctorForVerification.fromJson(Map<String, dynamic> json) {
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

    return DoctorForVerification(
      id: json['id'] ?? json['\$id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? '',
      specialty: json['specialty'] ?? '',
      institution: json['institution'] ?? '',
      verificationStatus: json['verificationStatus'] ?? 'pending',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : json['\$createdAt'] != null
              ? DateTime.parse(json['\$createdAt'])
              : DateTime.now(),
      documentFileId: json['documentFileId'],
      documentStorageUrl: json['documentStorageUrl'],
      roomNumber: json['roomNumber'],
      department: json['department'],
      workSchedule: parsedSchedule,
    );
  }
}
