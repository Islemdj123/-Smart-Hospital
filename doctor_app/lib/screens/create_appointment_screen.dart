import 'package:flutter/material.dart';
import '../models/doctor_user.dart';
import '../models/patient_record.dart';
import '../services/doctor_database_service.dart';

class CreateAppointmentScreen extends StatefulWidget {
  final DoctorUser doctorUser;
  final List<PatientRecord> patients;
  final VoidCallback onAppointmentCreated;

  const CreateAppointmentScreen({
    super.key,
    required this.doctorUser,
    required this.patients,
    required this.onAppointmentCreated,
  });

  @override
  State<CreateAppointmentScreen> createState() =>
      _CreateAppointmentScreenState();
}

class _CreateAppointmentScreenState extends State<CreateAppointmentScreen> {
  final _dbService = DoctorDatabaseService();

  String? _selectedPatientId;
  DateTime? _selectedDate;
  String _selectedTime = '09:00';
  final _reasonController = TextEditingController();
  final _searchController = TextEditingController();
  List<PatientRecord> _filteredPatients = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _filteredPatients = widget.patients;
  }

  void _onSearchChanged(String value) {
    setState(() {
      _filteredPatients = widget.patients.where((p) {
        final name = (p.patientName ?? '').toLowerCase();
        final id = p.patientId.toLowerCase();
        final query = value.toLowerCase();
        return name.contains(query) || id.contains(query);
      }).toList();

      // Ensure selected patient stays in the list if it matches selection but not search
      if (_selectedPatientId != null &&
          !_filteredPatients.any((p) => p.patientId == _selectedPatientId)) {
        final selected =
            widget.patients.firstWhere((p) => p.patientId == _selectedPatientId);
        _filteredPatients.insert(0, selected);
      }
    });
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _createAppointment() async {
    if (_selectedPatientId == null || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار المريض والتاريخ')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final selectedPatient = widget.patients.firstWhere(
        (p) => p.patientId == _selectedPatientId,
      );
      await _dbService.createAppointment(
        patientId: _selectedPatientId!,
        patientName: selectedPatient.patientName ?? 'مريض',
        doctorId: widget.doctorUser.id,
        doctorName: widget.doctorUser.fullName,
        specialty: widget.doctorUser.specialty,
        appointmentDate: _selectedDate!,
        time: _selectedTime,
        reason: _reasonController.text.isEmpty
            ? null
            : _reasonController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إنشاء الموعد بنجاح')),
        );
        widget.onAppointmentCreated();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء موعد جديد'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'اختر المريض',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                labelText: 'بحث بالاسم أو المعرف (ID)',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedPatientId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'المريض المختير',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: _filteredPatients
                  .map((patient) => DropdownMenuItem(
                        value: patient.patientId,
                        child: Text(
                          '${patient.patientName ?? 'مريض'} (${patient.patientId})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _selectedPatientId = value),
            ),
            const SizedBox(height: 24),
            Text(
              'تفاصيل الموعد',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('التاريخ'),
              subtitle: Text(
                _selectedDate == null
                    ? 'لم يتم اختيار التاريخ'
                    : _selectedDate.toString().split(' ')[0],
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectDate,
            ),
            ListTile(
              title: const Text('الوقت'),
              subtitle: Text(_selectedTime),
              trailing: const Icon(Icons.access_time),
              onTap: _selectTime,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              decoration: InputDecoration(
                labelText: 'السبب (اختياري)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _createAppointment,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('إنشاء الموعد'),
            ),
          ],
        ),
      ),
    );
  }
}
