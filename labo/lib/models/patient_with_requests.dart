import 'lab_request_model.dart';

class PatientWithRequests {
  final String patientId;
  final String patientName;
  final List<LabRequestModel> requests;

  PatientWithRequests({
    required this.patientId,
    required this.patientName,
    required this.requests,
  });

  int get pendingCount => requests.where((r) => r.status == 'ongoing' && r.type == 'lab_request').length;
  int get completedCount => requests.where((r) => r.status == 'completed' && r.type == 'lab_result').length;
}
