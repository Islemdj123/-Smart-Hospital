class HospitalSettings {
  final String hospitalName;
  final String address;
  final String phone;
  final String logoId;

  HospitalSettings({
    required this.hospitalName,
    required this.address,
    required this.phone,
    required this.logoId,
  });

  factory HospitalSettings.fromJson(Map<String, dynamic> json) {
    return HospitalSettings(
      hospitalName: json['hospitalName'] ?? 'Smart Hospital',
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      logoId: json['logoId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hospitalName': hospitalName,
      'address': address,
      'phone': phone,
      'logoId': logoId,
    };
  }
}
