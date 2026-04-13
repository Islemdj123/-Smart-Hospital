import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_database_service.dart';
import 'dart:convert';

class ScheduleManagementScreen extends StatefulWidget {
  const ScheduleManagementScreen({super.key});

  @override
  State<ScheduleManagementScreen> createState() => _ScheduleManagementScreenState();
}

class _ScheduleManagementScreenState extends State<ScheduleManagementScreen> {
  final _dbService = AdminDatabaseService();
  List<Map<String, dynamic>> _staff = [];
  bool _isLoading = true;
  Map<String, dynamic>? _selectedStaff;
  
  final _roomController = TextEditingController();
  final _departmentController = TextEditingController();
  final _durationController = TextEditingController(text: '30'); // default 30 mins

  // Schedule Map
  Map<String, dynamic> _workSchedule = {
    'monday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
    'tuesday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
    'wednesday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
    'thursday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
    'friday': {'morning': '08:00-11:00', 'evening': '', 'enabled': false},
    'saturday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
    'sunday': {'morning': '08:00-12:00', 'evening': '14:00-18:00', 'enabled': true},
  };

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() => _isLoading = true);
    try {
      final doctors = await _dbService.getAllDoctors();
      final labWorkers = await _dbService.getAllLabWorkers();
      setState(() {
        _staff = [...doctors, ...labWorkers];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadStaffDetails(Map<String, dynamic> staff) async {
    setState(() {
      _selectedStaff = staff;
      _isLoading = true;
    });
    
    try {
      final profile = await _dbService.getUserProfile(staff['id']);
      if (profile != null) {
        setState(() {
          _roomController.text = profile['roomNumber'] ?? '';
          _departmentController.text = profile['department'] ?? '';
          _durationController.text = (profile['shiftDuration'] ?? '30').toString();
          
          if (profile['workSchedule'] != null && profile['workSchedule'].toString().isNotEmpty) {
            try {
              if (profile['workSchedule'] is String) {
                _workSchedule = jsonDecode(profile['workSchedule']);
              } else {
                _workSchedule = Map<String, dynamic>.from(profile['workSchedule']);
              }
            } catch (e) {
              print('Error parsing workSchedule: $e');
              // Keep default _workSchedule if parsing fails
            }
          }
        });
      }
    } catch (e) {
      print('Error loading details: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveChanges() async {
    if (_selectedStaff == null) return;

    setState(() => _isLoading = true);
    try {
      await _dbService.updateUserProfile(_selectedStaff!['id'], {
        'roomNumber': _roomController.text,
        'department': _departmentController.text,
        'shiftDuration': int.tryParse(_durationController.text) ?? 30,
        'workSchedule': jsonEncode(_workSchedule),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ التعديلات بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحفظ: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text('إدارة جداول العمل', style: GoogleFonts.notoSansArabic()),
      ),
      body: _isLoading && _staff.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                // Staff List
                Expanded(
                  flex: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: Colors.grey.shade300)),
                    ),
                    child: ListView.builder(
                      itemCount: _staff.length,
                      itemBuilder: (context, index) {
                        final s = _staff[index];
                        final isSelected = _selectedStaff?['id'] == s['id'];
                        return ListTile(
                          selected: isSelected,
                          title: Text(s['fullName'] ?? ''),
                          subtitle: Text(s['role'] == 'doctor' ? 'طبيب' : 'مخبري'),
                          onTap: () => _loadStaffDetails(s),
                        );
                      },
                    ),
                  ),
                ),
                // Management Form
                Expanded(
                  flex: 2,
                  child: _selectedStaff == null
                      ? const Center(child: Text('الرجاء اختيار موظف لتعديل بياناته'))
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تعديل بيانات: ${_selectedStaff!['fullName']}',
                                style: GoogleFonts.notoSansArabic(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _departmentController,
                                      decoration: const InputDecoration(
                                        labelText: 'القسم',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _roomController,
                                      decoration: const InputDecoration(
                                        labelText: 'القاعة / الغرفة',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),
                              TextField(
                                controller: _durationController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'مدة الكشف / المناوبة (دقيقة)',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 30),
                              Text(
                                'الجدول الأسبوعي',
                                style: GoogleFonts.notoSansArabic(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(),
                              ..._workSchedule.keys.map((day) => _buildDaySchedule(day)).toList(),
                              const SizedBox(height: 30),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _saveChanges,
                                  child: _isLoading 
                                    ? const CircularProgressIndicator()
                                    : const Text('حفظ التغييرات'),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildDaySchedule(String day) {
    final dayAr = {
      'monday': 'الاثنين',
      'tuesday': 'الثلاثاء',
      'wednesday': 'الأربعاء',
      'thursday': 'الخميس',
      'friday': 'الجمعة',
      'saturday': 'السبت',
      'sunday': 'الأحد',
    }[day];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(dayAr!, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Checkbox(
            value: _workSchedule[day]['enabled'] ?? false,
            onChanged: (val) {
              setState(() {
                _workSchedule[day]['enabled'] = val;
              });
            },
          ),
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'صباحاً (مثلاً 08:00-12:00)',
                contentPadding: EdgeInsets.symmetric(horizontal: 10),
              ),
              controller: TextEditingController(text: _workSchedule[day]['morning'])..selection = TextSelection.collapsed(offset: (_workSchedule[day]['morning'] ?? '').length),
              onChanged: (val) => _workSchedule[day]['morning'] = val,
              enabled: _workSchedule[day]['enabled'],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'مساءاً (مثلاً 14:00-18:00)',
                contentPadding: EdgeInsets.symmetric(horizontal: 10),
              ),
              controller: TextEditingController(text: _workSchedule[day]['evening'])..selection = TextSelection.collapsed(offset: (_workSchedule[day]['evening'] ?? '').length),
              onChanged: (val) => _workSchedule[day]['evening'] = val,
              enabled: _workSchedule[day]['enabled'],
            ),
          ),
        ],
      ),
    );
  }
}
