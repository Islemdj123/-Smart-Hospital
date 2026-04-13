class PrescriptionItem {
  String drugName;
  String dosage;
  String frequency;
  String duration;
  String instructions;

  PrescriptionItem({
    this.drugName = '',
    this.dosage = '',
    this.frequency = '',
    this.duration = '',
    this.instructions = '',
  });

  Map<String, dynamic> toJson() => {
    'drugName': drugName,
    'dosage': dosage,
    'frequency': frequency,
    'duration': duration,
    'instructions': instructions,
  };

  factory PrescriptionItem.fromJson(Map<String, dynamic> json) => PrescriptionItem(
    drugName: json['drugName'] ?? '',
    dosage: json['dosage'] ?? '',
    frequency: json['frequency'] ?? '',
    duration: json['duration'] ?? '',
    instructions: json['instructions'] ?? '',
  );
}
