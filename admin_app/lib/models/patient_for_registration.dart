class PatientForRegistration {
  final String id;
  final String email;
  final String fullName;
  final String generatedPassword;
  final DateTime createdAt;

  PatientForRegistration({
    required this.id,
    required this.email,
    required this.fullName,
    required this.generatedPassword,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'generatedPassword': generatedPassword,
      'createdAt': createdAt.toIso8601String(),
      'role': 'patient',
      'verificationStatus': 'approved',
    };
  }

  factory PatientForRegistration.fromJson(Map<String, dynamic> json) {
    return PatientForRegistration(
      id: json['id'] ?? json['\$id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? '',
      generatedPassword: json['generatedPassword'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : json['\$createdAt'] != null
              ? DateTime.parse(json['\$createdAt'])
              : DateTime.now(),
    );
  }
}
