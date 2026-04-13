class PatientRecord {
  final String id;
  final String patientId;
  final String? patientName;
  final String? patientEmail;
  final String doctorId;
  final String specialty;
  final DateTime createdAt;
  final String? notes;

  PatientRecord({
    required this.id,
    required this.patientId,
    this.patientName,
    this.patientEmail,
    required this.doctorId,
    required this.specialty,
    required this.createdAt,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patientId': patientId,
      'patientName': patientName,
      'patientEmail': patientEmail,
      'doctorId': doctorId,
      'specialty': specialty,
      'createdAt': createdAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory PatientRecord.fromJson(Map<String, dynamic> json) {
    return PatientRecord(
      id: json['id'] ?? json['\$id'] ?? '',
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'],
      patientEmail: json['patientEmail'],
      doctorId: json['doctorId'] ?? '',
      specialty: json['specialty'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      notes: json['notes'],
    );
  }
}
