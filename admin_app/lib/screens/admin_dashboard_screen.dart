import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../services/admin_auth_service.dart';
import '../services/admin_database_service.dart';
import '../widgets/notification_bell.dart';
import '../models/admin_user.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _authService = AdminAuthService();
  final _dbService = AdminDatabaseService();

  AdminUser? _adminUser;
  int _totalPatients = 0;
  int _totalDoctors = 0;
  int _pendingDoctors = 0;
  int _appointmentsToday = 0;
  List<Map<String, dynamic>> _recentDocuments = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    
    // Realtime Listeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      authProvider.realtimeService.medicalRecordStream.listen((message) {
        _loadData();
      });
      
      authProvider.realtimeService.userProfileStream.listen((message) {
        _loadData();
      });
    });
  }

  Future<void> _loadData() async {
    try {
      final userId = await _authService.getCurrentUserId();
      if (userId == null) throw Exception('لم يتم العثور على معرف المستخدم');

      final admin = await _dbService.getAdminProfile(userId);
      if (admin == null) throw Exception('لم يتم العثور على ملف المسؤول');

      final totalPatients = await _dbService.getTotalPatients();
      final totalDoctors = await _dbService.getTotalDoctors();
      final pendingDoctors = await _dbService.getPendingDoctorsCount();
      final appointmentsToday = await _dbService.getAppointmentsTodayCount();
      final recentDocs = await _dbService.getRecentMedicalDocuments();

      setState(() {
        _adminUser = admin;
        _totalPatients = totalPatients;
        _totalDoctors = totalDoctors;
        _pendingDoctors = pendingDoctors;
        _appointmentsToday = appointmentsToday;
        _recentDocuments = recentDocs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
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

    final isDesktop = MediaQuery.of(context).size.width >= 1100;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      drawer: isDesktop ? null : Drawer(
        width: 280,
        backgroundColor: const Color(0xFF0F172A),
        child: _buildSidebar(isMobile: true),
      ),
      appBar: !isDesktop ? AppBar(
        toolbarHeight: 80,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_open_rounded, color: Color(0xFF1E293B), size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(
          'لوحة التحكم',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: const Color(0xFF0F172A),
          ),
        ),
        actions: [
          const NotificationBell(),
          const SizedBox(width: 8),
          _buildAdminProfile(),
          const SizedBox(width: 12),
        ],
      ) : null,
      body: Row(
        children: [
          if (isDesktop) SafeArea(
            top: true,
            bottom: true,
            child: _buildSidebar(),
          ),
          Expanded(
            child: Column(
              children: [
                if (isDesktop) SafeArea(
                  top: true,
                  bottom: false,
                  child: _buildAppBar(isDesktop),
                ),
                Expanded(
                  child: _buildBody(isDesktop),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(bool isDesktop) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_open_rounded, color: Color(0xFF1E293B)),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          if (!isDesktop) const SizedBox(width: 16),
          Text(
            'لوحة التحكم',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: const Color(0xFF0F172A),
            ),
          ),
          const Spacer(),
          _buildAppBarAction(Icons.search_rounded),
          const SizedBox(width: 12),
          const NotificationBell(),
          const SizedBox(width: 12),
          const VerticalDivider(indent: 20, endIndent: 20, color: Color(0xFFE2E8F0)),
          const SizedBox(width: 12),
          _buildAdminProfile(),
        ],
      ),
    );
  }

  Widget _buildAppBarAction(IconData icon, {bool hasBadge = false}) {
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Icon(icon, color: const Color(0xFF64748B), size: 22),
        ),
        if (hasBadge)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAdminProfile() {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _adminUser?.fullName ?? 'المسؤول',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                Text(
                  'مدير النظام',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF3B82F6),
                child: Text(
                  _adminUser?.fullName.substring(0, 1).toUpperCase() ?? 'A',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar({bool isMobile = false}) {
    return Container(
      width: 280,
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
      ),
      child: Column(
        children: [
          const SizedBox(height: 32),
          _buildSidebarLogo(),
          const SizedBox(height: 40),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildSidebarItem(Icons.grid_view_rounded, 'الرئيسية', true),
                  _buildSidebarSection('الإدارة'),
                  _buildSidebarItem(Icons.people_alt_rounded, 'إدارة المرضى', false, onTap: () {
                    context.go('/patients');
                  }),
                  _buildSidebarItem(Icons.verified_user_rounded, 'توثيق الأطباء', false, onTap: () {
                    context.go('/doctors');
                  }),
                  _buildSidebarItem(Icons.event_note_rounded, 'إدارة المواعيد', false, onTap: () {
                    context.go('/appointments');
                  }),
                  _buildSidebarItem(Icons.announcement_rounded, 'إدارة الإعلانات', false, onTap: () {
                    context.go('/announcements');
                  }),
                  _buildSidebarSection('الإعدادات'),
                  _buildSidebarItem(Icons.analytics_rounded, 'إعدادات الأسعار', false, onTap: () {
                    context.go('/pricing');
                  }),
                  _buildSidebarItem(Icons.palette_rounded, 'الهوية البصرية', false, onTap: () {
                    context.go('/branding');
                  }),
                ],
              ),
            ),
          ),
          const Divider(color: Color(0xFF1E293B), indent: 24, endIndent: 24),
          _buildSidebarItem(Icons.logout_rounded, 'تسجيل الخروج', false, color: const Color(0xFFFB7185), onTap: _signOut),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSidebarSection(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF475569),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSidebarLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3B82F6).withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Text(
          'MED-ADMIN',
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, bool isSelected, {VoidCallback? onTap, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: const Color(0xFF3B82F6).withOpacity(0.2)) : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: color ?? (isSelected ? const Color(0xFF3B82F6) : const Color(0xFF94A3B8)),
                size: 22,
              ),
              const SizedBox(width: 16),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: color ?? (isSelected ? Colors.white : const Color(0xFF94A3B8)),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (isSelected) const Spacer(),
              if (isSelected)
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: Color(0xFF3B82F6),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0);
  }

  Widget _buildBody(bool isDesktop) {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: const Color(0xFF3B82F6),
      child: ListView(
        padding: EdgeInsets.all(isDesktop ? 32 : 20),
        children: [
          _buildHeaderSection(),
          const SizedBox(height: 32),
          _buildQuickStats(isDesktop),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('النشاطات الأخيرة', 'تتبع آخر الحركات في النظام'),
                    const SizedBox(height: 16),
                    _buildRecentActivitiesTable(),
                  ],
                ),
              ),
              if (isDesktop) const SizedBox(width: 32),
              if (isDesktop)
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader('إجراءات سريعة', 'الوصول السريع للمهام'),
                      const SizedBox(height: 16),
                      _buildQuickActionsGrid(),
                    ],
                  ),
                ),
            ],
          ),
          if (!isDesktop) ...[
            const SizedBox(height: 32),
            _buildSectionHeader('إجراءات سريعة', 'الوصول السريع للمهام'),
            const SizedBox(height: 16),
            _buildQuickActionsGrid(),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'أهلاً بك، ${_adminUser?.fullName.split(' ')[0] ?? 'المسؤول'} 👋',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'إليك نظرة سريعة على ما يحدث في المستشفى اليوم.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
        const Spacer(),
        if (MediaQuery.of(context).size.width > 800)
          ElevatedButton.icon(
            onPressed: () => context.push('/medical-records'),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('تقرير جديد'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
      ],
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStats(bool isDesktop) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossAxisCount = constraints.maxWidth > 1200 ? 4 : (constraints.maxWidth > 700 ? 2 : 1);
        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: isDesktop ? 1.8 : 2.2,
          children: [
            _buildStatCard('إجمالي المرضى', _totalPatients.toString(), Icons.people_rounded, const Color(0xFF3B82F6), '+12%', onTap: () => context.go('/patients')),
            _buildStatCard('إجمالي الأطباء', _totalDoctors.toString(), Icons.medical_services_rounded, const Color(0xFF10B981), '+5%', onTap: () => context.go('/doctors')),
            _buildStatCard('توثيقات معلقة', _pendingDoctors.toString(), Icons.verified_user_rounded, const Color(0xFFF59E0B), 'تنفيذ', onTap: () => context.go('/doctors')),
            _buildStatCard('مواعيد اليوم', _appointmentsToday.toString(), Icons.calendar_today_rounded, const Color(0xFF8B5CF6), 'نشط', onTap: () => context.go('/appointments')),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String count, IconData icon, Color color, String trend, {VoidCallback? onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                top: -20,
                child: Icon(icon, size: 100, color: color.withOpacity(0.03)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: color, size: 22),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: trend.contains('%') ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            trend,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: trend.contains('%') ? const Color(0xFF059669) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          count,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1));
  }

  Widget _buildRecentActivitiesTable() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_recentDocuments.isEmpty)
            Padding(
              padding: const EdgeInsets.all(48.0),
              child: Column(
                children: [
                  Icon(Icons.inbox_rounded, size: 48, color: const Color(0xFFCBD5E1)),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد نشاطات حالية',
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentDocuments.take(6).length,
              separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9), indent: 70),
              itemBuilder: (context, index) => _buildActivityRow(_recentDocuments[index]),
            ),
          if (_recentDocuments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: InkWell(
                onTap: () => context.push('/medical-records'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'عرض سجل النشاط الكامل',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF3B82F6),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityRow(Map<String, dynamic> doc) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.description_rounded, color: Color(0xFF3B82F6), size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc['fileName'] ?? 'ملف طبي جديد',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'تمت الإضافة بواسطة النظام • ${doc['type'] ?? 'مستند'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                doc['uploadedAt']?.toString().split('T')[0] ?? '',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'مكتمل',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.1,
      children: [
        _buildActionCard('قائمة المرضى', Icons.people_alt_rounded, const Color(0xFF3B82F6), () => context.go('/patients')),
        _buildActionCard('طلبات التوثيق', Icons.verified_rounded, const Color(0xFFF59E0B), () => context.go('/doctors')),
        _buildActionCard('جدول المواعيد', Icons.event_available_rounded, const Color(0xFF10B981), () => context.go('/appointments')),
        _buildActionCard('تسجيل سريع', Icons.person_add_alt_1_rounded, const Color(0xFF6366F1), () => context.go('/register-patient')),
      ],
    );
  }

  Widget _buildActionCard(String label, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          hoverColor: color.withOpacity(0.02),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 14),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0);
  }
}

