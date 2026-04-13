import 'dart:convert';

class DoctorUser {
  final String id;
  final String email;
  final String fullName;
  final String specialty;
  final String institution;
  final String verificationStatus;
  final DateTime createdAt;
  final String? profilePhotoUrl;

  final String? roomNumber;
  final String? department;
  final Map<String, dynamic>? workSchedule; // e.g., {'monday': {'morning': '08:00-12:00', 'evening': '14:00-18:00'}}

  DoctorUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.specialty,
    required this.institution,
    required this.verificationStatus,
    required this.createdAt,
    this.profilePhotoUrl,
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
      'profilePhotoUrl': profilePhotoUrl,
      'roomNumber': roomNumber,
      'department': department,
      'workSchedule': workSchedule != null ? jsonEncode(workSchedule) : null,
      'role': 'doctor',
    };
  }

  factory DoctorUser.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? parsedSchedule;
    
    // Check various possible keys or formats for workSchedule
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

    return DoctorUser(
      id: json['id'] ?? json['\$id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? '',
      specialty: json['specialty'] ?? '',
      institution: json['institution'] ?? '',
      verificationStatus: json['verificationStatus'] ?? 'pending',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      profilePhotoUrl: json['profilePhotoUrl'],
      roomNumber: json['roomNumber'],
      department: json['department'],
      workSchedule: parsedSchedule,
    );
  }

  DoctorUser copyWith({
    String? id,
    String? email,
    String? fullName,
    String? specialty,
    String? institution,
    String? verificationStatus,
    DateTime? createdAt,
    String? profilePhotoUrl,
    String? roomNumber,
    String? department,
    Map<String, dynamic>? workSchedule,
  }) {
    return DoctorUser(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      specialty: specialty ?? this.specialty,
      institution: institution ?? this.institution,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      createdAt: createdAt ?? this.createdAt,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      roomNumber: roomNumber ?? this.roomNumber,
      department: department ?? this.department,
      workSchedule: workSchedule ?? this.workSchedule,
    );
  }
}
