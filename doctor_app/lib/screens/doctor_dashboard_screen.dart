import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../services/doctor_auth_service.dart';
import '../services/doctor_database_service.dart';
import '../widgets/notification_bell.dart';
import '../models/doctor_user.dart';
import '../models/patient_record.dart';
import '../models/appointment.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  final _authService = DoctorAuthService();
  final _dbService = DoctorDatabaseService();

  DoctorUser? _doctorUser;
  List<PatientRecord> _patients = [];
  List<PatientRecord> _filteredPatients = [];
  List<Appointment> _appointments = [];
  int _reportsCount = 0;
  int _totalPatientsCount = 0;
  bool _isLoading = true;
  String? _error;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
    
    // Listen to Realtime updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.realtimeService.medicalRecordStream.listen((message) {
        // Reload data if a medical record (lab request/result) or appointment is updated
        _loadData();
      });
      authProvider.realtimeService.appointmentStream.listen((message) {
        _loadData();
      });
    });
  }

  void _scrollToPatients() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        700,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onSearchChanged() {
    _onSearch(_searchController.text);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final userId = await _authService.getCurrentUserId();
      if (userId == null) throw Exception('لم يتم العثور على معرف المستخدم');

      final doctor = await _dbService.getDoctorProfile(userId);
      if (doctor == null) {
        _signOut();
        throw Exception('هذا الحساب غير موجود');
      }

      if (doctor.verificationStatus != 'approved') {
         _signOut();
         throw Exception('حسابك لم يتم تفعيله بعد من قبل الإدارة');
      }

      final assignedPatients = await _dbService.getAssignedPatients(userId, doctor.specialty);
      final allPatients = await _dbService.getAllPatients();
      final totalPatients = await _dbService.getTotalPatientsCount();
      final appointments = await _dbService.getAppointments(doctorId: userId);
      final reportsCount = await _dbService.getReportsCount(userId);

      setState(() {
        _doctorUser = doctor;
        _patients = allPatients.isNotEmpty ? allPatients : assignedPatients;
        _filteredPatients = _patients;
        _totalPatientsCount = totalPatients;
        _appointments = appointments;
        _reportsCount = reportsCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearch(String value) {
    setState(() {
      if (value.isEmpty) {
        _filteredPatients = _patients;
      } else {
        _filteredPatients = _patients
            .where((p) =>
                (p.patientName?.toLowerCase().contains(value.toLowerCase()) ?? false) ||
                (p.patientEmail?.toLowerCase().contains(value.toLowerCase()) ?? false))
            .toList();
      }
    });
  }

  Future<void> _signOut() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  'حدث خطأ: $_error',
                  style: GoogleFonts.plusJakartaSans(fontSize: 16),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadData,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isDesktop = MediaQuery.of(context).size.width >= 1024;

    if (!isDesktop) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: _buildAppBar(false),
        drawer: Drawer(
          width: 280,
          backgroundColor: const Color(0xFF0F172A),
          child: _buildSidebar(),
        ),
        body: _buildBody(),
        floatingActionButton: _buildFAB(),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          SafeArea(
            top: true,
            bottom: true,
            child: _buildSidebar(),
          ),
          Expanded(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: _buildAppBar(true),
              body: _buildBody(),
              floatingActionButton: _buildFAB(),
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDesktop) {
    return AppBar(
      elevation: 0,
      toolbarHeight: isDesktop ? 70 : 80,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      leading: isDesktop ? null : Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'مساحة العمل الذكية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: const Color(0xFF0F172A),
            ),
          ),
          if (_doctorUser != null)
            Text(
              'د. ${_doctorUser!.fullName}',
              style: GoogleFonts.tajawal(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
        ],
      ),
      actions: [
        const NotificationBell(),
        const SizedBox(width: 8),
        _buildProfileAction(),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 32),
          _buildSidebarLogo(),
          const SizedBox(height: 40),
          _buildSidebarItem(Icons.dashboard_rounded, 'لوحة التحكم', true),
          _buildSidebarItem(Icons.calendar_month_rounded, 'المواعيد', false, onTap: () {
            context.go('/appointments');
          }),
          _buildSidebarItem(Icons.people_alt_rounded, 'المرضى', false, onTap: _scrollToPatients),
          _buildSidebarItem(Icons.settings_suggest_rounded, 'إعدادات المشفى', false, onTap: () {
            context.go('/settings');
          }),
          const Spacer(),
          _buildSidebarItem(Icons.logout_rounded, 'تسجيل الخروج', false, color: Colors.redAccent, onTap: _signOut),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSidebarLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.health_and_safety, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        Text(
          'SMART CARE',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, bool isSelected, {VoidCallback? onTap, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: isSelected ? const Color(0xFF2563EB).withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: color ?? (isSelected ? const Color(0xFF2563EB) : const Color(0xFF94A3B8)), size: 22),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: GoogleFonts.tajawal(
                    color: color ?? (isSelected ? Colors.white : const Color(0xFF94A3B8)),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationAction() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF475569)),
            onPressed: () {},
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileAction() {
    return InkWell(
      onTap: () {
        context.go('/profile');
      },
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            'https://ui-avatars.com/api/?name=${_doctorUser?.fullName ?? "Doctor"}&background=2563EB&color=fff',
            width: 32,
            height: 32,
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final todayAppointments = _appointments.where((a) {
      final now = DateTime.now();
      return a.appointmentDate.year == now.year &&
          a.appointmentDate.month == now.month &&
          a.appointmentDate.day == now.day;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(24),
        children: [
          _buildAiInsightBanner(todayAppointments.length),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionTitle('نظرة عامة على النشاط'),
              Text(
                'اليوم، ${DateTime.now().day}/${DateTime.now().month}',
                style: GoogleFonts.tajawal(
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStatsGrid(todayAppointments.length),
          const SizedBox(height: 40),
          _buildSectionTitle('إدارة المرضى'),
          const SizedBox(height: 16),
          _buildSearchAndFilters(),
          const SizedBox(height: 24),
          _buildPatientList(),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(int todayCount) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double spacing = 16.0;
        final int crossAxisCount = constraints.maxWidth > 600 ? 3 : 1;
        
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: 2.5,
          children: [
            _buildStatCard('إجمالي المرضى', _totalPatientsCount.toString(), Icons.people_rounded, const Color(0xFF2563EB), onTap: _scrollToPatients),
            _buildStatCard('مواعيد اليوم', todayCount.toString(), Icons.event_available, const Color(0xFF0D9488), onTap: () => context.go('/appointments')),
            _buildStatCard('التقارير المكتملة', _reportsCount.toString(), Icons.assignment_turned_in_rounded, const Color(0xFF7C3AED), onTap: _scrollToPatients),
          ],
        );
      },
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.tajawal(fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: 'ابحث عن مريض بالاسم، رقم الملف...',
          hintStyle: GoogleFonts.tajawal(color: const Color(0xFF94A3B8)),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildPatientList() {
    if (_filteredPatients.isEmpty && _searchController.text.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48.0),
          child: Column(
            children: [
              Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text(
                'لم يتم العثور على نتائج للبحث',
                style: GoogleFonts.tajawal(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }
    
    return Column(
      children: _filteredPatients.map((patient) => _buildPatientCard(patient)).toList(),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      backgroundColor: const Color(0xFF2563EB),
      elevation: 4,
      onPressed: () => context.push('/create-appointment', extra: {
        'doctorUser': _doctorUser!,
        'patients': _patients,
        'onAppointmentCreated': _loadData,
      }),
      icon: const Icon(Icons.add_rounded, color: Colors.white),
      label: Text(
        'موعد جديد',
        style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    ).animate().scale(delay: 400.ms);
  }

  Widget _buildAiInsightBanner(int todayCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E40AF), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ملخص الذكاء الاصطناعي',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'لديك $todayCount مواعيد اليوم. تم تحليل أحدث نتائج التحاليل لـ 3 مرضى.',
                  style: GoogleFonts.tajawal(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideX();
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF1E293B),
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      label,
                      style: GoogleFonts.tajawal(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _generateCriticalAlerts() {
    List<Widget> alerts = [];
    
    if (_appointments.isEmpty) {
      return [
        _buildAlertCard('لا توجد تنبيهات', 'جميع المرضى بحالة جيدة', Colors.green)
      ];
    }

    Map<String, int> missedAppointments = {};
    for (var apt in _appointments) {
      if (apt.status == 'inactive' || apt.status == 'cancelled') {
        final patientName = apt.patientName;
        missedAppointments[patientName] = (missedAppointments[patientName] ?? 0) + 1;
      }
    }

    missedAppointments.forEach((patientName, count) {
      if (count >= 2) {
        alerts.add(
          _buildAlertCard(
            patientName,
            'فشل في حضور $count مواعيد متتالية',
            Colors.orange
          )
        );
      }
    });

    final upcomingAppointments = _appointments
        .where((apt) => apt.status == 'active' || apt.status == 'scheduled')
        .where((apt) {
          try {
            final appointmentTime = apt.appointmentDate;
            return appointmentTime != null && appointmentTime.isBefore(DateTime.now().add(Duration(hours: 2)));
          } catch (_) {
            return false;
          }
        })
        .toList();

    for (var apt in upcomingAppointments) {
      alerts.add(
        _buildAlertCard(
          apt.patientName,
          'موعد عاجل في غضون ساعتين - ${apt.appointmentDate.hour}:${apt.appointmentDate.minute.toString().padLeft(2, '0')}',
          Colors.red
        )
      );
    }

    if (alerts.isEmpty) {
      alerts.add(
        _buildAlertCard('لا توجد تنبيهات', 'جميع المرضى بحالة جيدة', Colors.green)
      );
    }

    return alerts;
  }

  Widget _buildAlertCard(String patientName, String alert, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(patientName, style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
                Text(alert, style: GoogleFonts.notoSansArabic(fontSize: 12, color: color.withOpacity(0.8))),
              ],
            ),
          ),
          TextButton(onPressed: () {}, child: Text('فحص', style: TextStyle(color: color, fontSize: 12))),
        ],
      ),
    ).animate().shake();
  }

  Widget _buildPatientCard(PatientRecord patient) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (_doctorUser == null) return;
            context.push('/patient/${patient.id}', extra: patient);
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFF1F5F9),
                  child: Text(
                    patient.patientName?.substring(0, 1).toUpperCase() ?? 'P',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.patientName ?? 'مريض غير معروف',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      Text(
                        patient.patientEmail ?? '',
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left_rounded, color: Color(0xFF94A3B8)),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideX(begin: 0.1);
  }
}
