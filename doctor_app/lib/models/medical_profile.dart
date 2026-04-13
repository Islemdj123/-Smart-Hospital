class MedicalProfile {
  final String fullName;
  final DateTime birthDate;
  final String gender;
  final String bloodGroup;
  final double height;
  final double weight;
  final List<String> diseases;
  final List<String> allergies;
  final List<String> referrals;
  final String emergencyContact;
  final String? photoUrl;
  final String? qrCodeData;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  MedicalProfile({
    required this.fullName,
    required this.birthDate,
    required this.gender,
    required this.bloodGroup,
    required this.height,
    required this.weight,
    required this.diseases,
    required this.allergies,
    this.referrals = const [],
    required this.emergencyContact,
    this.photoUrl,
    this.qrCodeData,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'birthDate': birthDate.toIso8601String(),
      'gender': gender,
      'bloodGroup': bloodGroup,
      'height': height,
      'weight': weight,
      'diseases': diseases,
      'allergies': allergies,
      'emergencyContact': emergencyContact,
      'photoUrl': photoUrl,
      'qrCodeData': qrCodeData,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory MedicalProfile.fromJson(Map<String, dynamic> json) {
    return MedicalProfile(
      fullName: json['fullName'] ?? '',
      birthDate: json['birthDate'] != null
          ? DateTime.parse(json['birthDate'])
          : DateTime.now(),
      gender: json['gender'] ?? '',
      bloodGroup: json['bloodGroup'] ?? '',
      height: (json['height'] as num?)?.toDouble() ?? 0.0,
      weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
      diseases: List<String>.from(json['diseases'] ?? []),
      allergies: List<String>.from(json['allergies'] ?? []),
      referrals: List<String>.from(json['referrals'] ?? []),
      emergencyContact: json['emergencyContact'] ?? '',
      photoUrl: json['photoUrl'],
      qrCodeData: json['qrCodeData'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : json['\$createdAt'] != null
              ? DateTime.parse(json['\$createdAt'])
              : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : json['\$updatedAt'] != null
              ? DateTime.parse(json['\$updatedAt'])
              : null,
    );
  }

  int get ageInYears {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  double get bmi {
    final heightInMeters = height / 100;
    if (heightInMeters == 0) return 0;
    return weight / (heightInMeters * heightInMeters);
  }

  String get bmiCategory {
    final b = bmi;
    if (b < 18.5) return 'Underweight';
    if (b < 25) return 'Normal weight';
    if (b < 30) return 'Overweight';
    return 'Obese';
  }
}
