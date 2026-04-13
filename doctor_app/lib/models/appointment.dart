class Appointment {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final DateTime appointmentDate;
  final String time;
  final String? reason;
  final String status; // 'pending', 'scheduled', 'cancelled', 'completed'
  final DateTime createdAt;
  final DateTime? completedAt;
  final int? queueNumber;
  final double? diagnosisCost;
  final double? labCost;

  Appointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.appointmentDate,
    required this.time,
    this.reason,
    required this.status,
    required this.createdAt,
    this.completedAt,
    this.queueNumber,
    this.diagnosisCost,
    this.labCost,
  });

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'doctorId': doctorId,
      'appointmentDate': appointmentDate.toIso8601String(),
      'time': time,
      'reason': reason,
      'status': status,
      'type': 'appointment',
      'createdAt': createdAt.toIso8601String(),
      'timestamp': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'queueNumber': queueNumber,
      'diagnosisCost': diagnosisCost,
      'labCost': labCost,
    };
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json[r'$id'] ?? json['id'] ?? '',
      patientId: json['patientId'] ?? '',
      patientName: json['patientName'] ?? 'مريض',
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'] ?? 'طبيب',
      specialty: json['specialty'] ?? '',
      appointmentDate: json['appointmentDate'] != null
          ? DateTime.parse(json['appointmentDate'])
          : DateTime.now(),
      time: json['time'] ?? '',
      reason: json['reason'],
      status: json['status'] ?? 'pending',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : json['timestamp'] != null
              ? DateTime.parse(json['timestamp'])
              : DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      queueNumber: json['queueNumber'],
      diagnosisCost: json['diagnosisCost'] != null
          ? double.parse(json['diagnosisCost'].toString())
          : null,
      labCost: json['labCost'] != null
          ? double.parse(json['labCost'].toString())
          : null,
    );
  }
}
