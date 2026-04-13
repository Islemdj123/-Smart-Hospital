class MedicalDocument {
  final String id;
  final String fileId;
  final String fileName;
  final String type;
  final String storageUrl;
  final DateTime uploadedAt;
  final String uploadedBy;
  final String patientId;
  final String doctorId;
  final String? diagnosis;
  final String? notes;
  final String? prescription;

  MedicalDocument({
    required this.id,
    required this.fileId,
    required this.fileName,
    required this.type,
    required this.storageUrl,
    required this.uploadedAt,
    required this.uploadedBy,
    required this.patientId,
    required this.doctorId,
    this.diagnosis,
    this.notes,
    this.prescription,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileId': fileId,
      'fileName': fileName,
      'type': type,
      'storageUrl': storageUrl,
      'uploadedAt': uploadedAt.toIso8601String(),
      'uploadedBy': uploadedBy,
      'patientId': patientId,
      'doctorId': doctorId,
      'diagnosis': diagnosis,
      'notes': notes,
      'prescription': prescription,
    };
  }

  factory MedicalDocument.fromJson(Map<String, dynamic> json) {
    return MedicalDocument(
      id: json['id'] ?? json['\$id'] ?? '',
      fileId: json['fileId'] ?? '',
      fileName: json['fileName'] ?? '',
      type: json['type'] ?? 'File',
      storageUrl: json['storageUrl'] ?? '',
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.parse(json['uploadedAt'])
          : DateTime.now(),
      uploadedBy: json['uploadedBy'] ?? '',
      patientId: json['patientId'] ?? '',
      doctorId: json['doctorId'] ?? '',
      diagnosis: json['diagnosis'],
      notes: json['notes'],
      prescription: json['prescription'],
    );
  }
}
