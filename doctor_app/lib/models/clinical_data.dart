import 'dart:convert';

class ClinicalData {
  final int age;
  final int gender;
  final double temperature;
  final double hemoglobin;
  final double redBloodCells;
  final double whiteBloodCells;
  final double platelets;
  final double meanCorpuscularVolume;
  final double glucose;
  final double cholesterol;
  final double triglycerides;
  final double creatinine;
  final double urea;
  final double cReactiveProtein;
  final double bloodPressure;
  final double heartRate;
  final double bmi;
  final double sodium;
  final double potassium;
  final double calcium;

  ClinicalData({
    required this.age,
    required this.gender,
    required this.temperature,
    required this.hemoglobin,
    required this.redBloodCells,
    required this.whiteBloodCells,
    required this.platelets,
    required this.meanCorpuscularVolume,
    required this.glucose,
    required this.cholesterol,
    required this.triglycerides,
    required this.creatinine,
    required this.urea,
    required this.cReactiveProtein,
    required this.bloodPressure,
    required this.heartRate,
    required this.bmi,
    required this.sodium,
    required this.potassium,
    required this.calcium,
  });

  Map<String, dynamic> toJson() {
    return {
      'age': age,
      'gender': gender,
      'temperature': temperature,
      'hemoglobin': hemoglobin,
      'red_blood_cells': redBloodCells,
      'white_blood_cells': whiteBloodCells,
      'platelets': platelets,
      'mean_corpuscular_volume': meanCorpuscularVolume,
      'glucose': glucose,
      'cholesterol': cholesterol,
      'triglycerides': triglycerides,
      'creatinine': creatinine,
      'urea': urea,
      'c_reactive_protein': cReactiveProtein,
      'blood_pressure': bloodPressure,
      'heart_rate': heartRate,
      'bmi': bmi,
      'sodium': sodium,
      'potassium': potassium,
      'calcium': calcium,
    };
  }

  factory ClinicalData.fromJson(Map<String, dynamic> json) {
    return ClinicalData(
      age: (json['age'] ?? 0) as int,
      gender: (json['gender'] ?? 0) as int,
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      hemoglobin: (json['hemoglobin'] ?? 0.0).toDouble(),
      redBloodCells: (json['red_blood_cells'] ?? 0.0).toDouble(),
      whiteBloodCells: (json['white_blood_cells'] ?? 0.0).toDouble(),
      platelets: (json['platelets'] ?? 0.0).toDouble(),
      meanCorpuscularVolume: (json['mean_corpuscular_volume'] ?? 0.0).toDouble(),
      glucose: (json['glucose'] ?? 0.0).toDouble(),
      cholesterol: (json['cholesterol'] ?? 0.0).toDouble(),
      triglycerides: (json['triglycerides'] ?? 0.0).toDouble(),
      creatinine: (json['creatinine'] ?? 0.0).toDouble(),
      urea: (json['urea'] ?? 0.0).toDouble(),
      cReactiveProtein: (json['c_reactive_protein'] ?? 0.0).toDouble(),
      bloodPressure: (json['blood_pressure'] ?? 0.0).toDouble(),
      heartRate: (json['heart_rate'] ?? 0.0).toDouble(),
      bmi: (json['bmi'] ?? 0.0).toDouble(),
      sodium: (json['sodium'] ?? 0.0).toDouble(),
      potassium: (json['potassium'] ?? 0.0).toDouble(),
      calcium: (json['calcium'] ?? 0.0).toDouble(),
    );
  }
}

class DiagnosisResult {
  final String diagnosis;
  final double confidence;
  final String note;
  final String model;
  final String status;
  final String reason;
  final String type;
  final DateTime timestamp;
  final ClinicalData? clinicalData;
  final Map<String, dynamic>? labData;

  DiagnosisResult({
    required this.diagnosis,
    required this.confidence,
    required this.note,
    this.model = '',
    this.status = '',
    this.reason = '',
    this.type = 'diagnosis',
    required this.timestamp,
    this.clinicalData,
    this.labData,
  });

  factory DiagnosisResult.fromJson(Map<String, dynamic> json) {
    dynamic clinicalDataRaw = json['clinical_data'];
    ClinicalData? parsedClinicalData;
    
    if (clinicalDataRaw != null) {
      try {
        if (clinicalDataRaw is String && clinicalDataRaw.isNotEmpty && clinicalDataRaw != '{}') {
          final decoded = jsonDecode(clinicalDataRaw);
          if (decoded is Map<String, dynamic>) {
            parsedClinicalData = ClinicalData.fromJson(decoded);
          }
        } else if (clinicalDataRaw is Map<String, dynamic>) {
          parsedClinicalData = ClinicalData.fromJson(clinicalDataRaw);
        }
      } catch (e) {
        print('Error parsing clinical data in DiagnosisResult: $e');
      }
    }

    return DiagnosisResult(
      diagnosis: json['diagnosis'] ?? 'Unknown',
      confidence: (json['confidence'] ?? 0).toDouble(),
      note: json['note'] ?? json['notes'] ?? '',
      model: json['model'] ?? '',
      status: json['status'] ?? '',
      reason: json['reason'] ?? '',
      type: json['type'] ?? 'diagnosis',
      timestamp: json['timestamp'] != null 
          ? DateTime.parse(json['timestamp']) 
          : (json['\$createdAt'] != null ? DateTime.parse(json['\$createdAt']) : DateTime.now()),
      clinicalData: parsedClinicalData,
      labData: json['type'] == 'lab_result' ? json : null,
    );
  }
}
