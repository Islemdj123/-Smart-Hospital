import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../models/lab_request_model.dart';
import '../models/patient_with_requests.dart';
import '../services/labo_auth_service.dart';
import '../services/labo_database_service.dart';
import '../widgets/notification_bell.dart';

class LaboDashboardScreen extends StatefulWidget {
  final LaboUser user;

  const LaboDashboardScreen({
    Key? key,
    required this.user,
  }) : super(key: key);

  @override
  State<LaboDashboardScreen> createState() => _LaboDashboardScreenState();
}

class _LaboDashboardScreenState extends State<LaboDashboardScreen> {
  final _dbService = LaboDatabaseService();
  final _authService = LaboAuthService();
  
  late Future<List<PatientWithRequests>> _patientsFuture;
  late Future<Map<String, int>> _statsFuture;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshData();
    _searchController.addListener(_onSearchChanged);
    
    // Realtime Listener
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.realtimeService.labRequestStream.listen((message) {
        _refreshData();
      });
    });
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _refreshData() {
    setState(() {
      _patientsFuture = _dbService.getPatientsWithRequests();
      _statsFuture = _dbService.getDashboardStats();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تسجيل الخروج', style: GoogleFonts.notoSansArabic()),
        content: Text('هل تريد تسجيل الخروج من التطبيق؟', style: GoogleFonts.notoSansArabic()),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => context.pop(true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.logout();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تسجيل الخروج: $e')),
        );
      }
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 1024;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: isDesktop ? null : Drawer(
        width: 280,
        backgroundColor: const Color(0xFF0F172A),
        child: _buildSidebar(),
      ),
      body: Row(
        children: [
          if (isDesktop) SafeArea(
            top: true,
            bottom: true,
            child: _buildSidebar(),
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                _buildSliverAppBar(isDesktop),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGreetingSection(),
                        const SizedBox(height: 32),
                        _buildStatsSection(),
                        const SizedBox(height: 40),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'المرضى والقوائم',
                              style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            _buildSearchSectionSmall(),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildPatientsListBody(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/direct-analysis');
        },
        backgroundColor: const Color(0xFF2563EB),
        icon: const Icon(Icons.add_circle_outline, color: Colors.white),
        label: Text(
          'تحليل لمريض خارجي',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'مرحباً، ${widget.user.username}',
          style: GoogleFonts.cairo(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        Text(
          'إليك ملخص الأعمال المخبرية لهذا اليوم',
          style: GoogleFonts.tajawal(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchSectionSmall() {
    return Container(
      width: 250,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.tajawal(fontSize: 13),
        decoration: InputDecoration(
          hintText: 'بحث...',
          prefixIcon: const Icon(Icons.search, size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }

  Widget _buildPatientsListBody() {
    return FutureBuilder<List<PatientWithRequests>>(
      future: _patientsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(40.0),
            child: CircularProgressIndicator(),
          ));
        }
        if (snapshot.hasError) return _buildErrorState();
        final patients = snapshot.data ?? [];
        if (patients.isEmpty) return _buildEmptyState();
        
        final query = _searchController.text.toLowerCase();
        final filteredPatients = query.isEmpty ? patients : patients.where((p) => p.patientName.toLowerCase().contains(query)).toList();
        
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredPatients.length,
          itemBuilder: (context, index) => _buildPatientCard(filteredPatients[index], index),
        );
      },
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      color: const Color(0xFF0F172A),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Text('LABO CONNECT', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
          const SizedBox(height: 40),
          _buildSidebarItem(Icons.dashboard, 'لوحة التحكم', true),
          _buildSidebarItem(Icons.history, 'السجل', false, onTap: () {
            context.push('/history');
          }),
          _buildSidebarItem(Icons.settings, 'إعدادات المشفى', false, onTap: () {
            context.push('/settings');
          }),
          const Spacer(),
          _buildSidebarItem(Icons.logout, 'خروج', false, color: Colors.redAccent, onTap: _logout),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, bool isSelected, {VoidCallback? onTap, Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? (isSelected ? const Color(0xFF2563EB) : Colors.grey)),
      title: Text(label, style: GoogleFonts.cairo(color: color ?? (isSelected ? Colors.white : Colors.grey), fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      onTap: onTap,
    );
  }

  Widget _buildSliverAppBar(bool isDesktop) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: isDesktop ? 64 : 80,
      leading: isDesktop ? null : Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu, size: 28),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        const NotificationBell(),
        IconButton(
          icon: const Icon(Icons.refresh, size: 28),
          onPressed: _refreshData,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildPatientCard(PatientWithRequests patient, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context.push('/patient/${patient.patientId}', extra: patient);
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.1),
                  child: Text(
                    patient.patientName.substring(0, 1),
                    style: GoogleFonts.notoSansArabic(
                      color: const Color(0xFF8B5CF6),
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.patientName,
                        style: GoogleFonts.notoSansArabic(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildMiniBadge(
                            '${patient.pendingCount} معلقة',
                            Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          _buildMiniBadge(
                            '${patient.completedCount} مكتملة',
                            Colors.green,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideX(begin: 0.1);
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.notoSansArabic(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return FutureBuilder<Map<String, int>>(
      future: _statsFuture,
      builder: (context, snapshot) {
        final stats = snapshot.data ?? {'pending': 0, 'completed': 0, 'total': 0};
        
        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'المعلقة',
                stats['pending'].toString(),
                Icons.hourglass_empty_rounded,
                const Color(0xFFF59E0B),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'المكتملة',
                stats['completed'].toString(),
                Icons.check_circle_rounded,
                const Color(0xFF10B981),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms).slideY(begin: 0.2),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'الإجمالي',
                stats['total'].toString(),
                Icons.assignment_rounded,
                const Color(0xFF2563EB),
              ).animate().fadeIn(duration: 400.ms, delay: 200.ms).slideY(begin: 0.2),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.biotech_rounded, size: 64, color: const Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 24),
          Text(
            'لا توجد طلبات مخبرية حالياً',
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 48, color: Color(0xFFEF4444)),
          const SizedBox(height: 16),
          Text(
            'خطأ في مزامنة البيانات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
          TextButton.icon(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
