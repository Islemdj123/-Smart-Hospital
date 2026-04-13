import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../services/admin_database_service.dart';

class AdminAppointmentsManagementScreen extends StatefulWidget {
  const AdminAppointmentsManagementScreen({Key? key}) : super(key: key);

  @override
  State<AdminAppointmentsManagementScreen> createState() =>
      _AdminAppointmentsManagementScreenState();
}

class _AdminAppointmentsManagementScreenState
    extends State<AdminAppointmentsManagementScreen> {
  final AdminDatabaseService _dbService = AdminDatabaseService();

  List<Map<String, dynamic>> _appointments = [];
  bool _isLoading = true;
  String _selectedFilter = 'all';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() => _isLoading = true);
    try {
      final appointments = await _dbService.getAllAppointments();
      setState(() => _appointments = appointments);
    } catch (e) {
      _showErrorSnackbar('خطأ في تحميل المواعيد: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredAppointments {
    var filtered = _appointments;

    if (_selectedFilter != 'all') {
      filtered = filtered
          .where((apt) => apt['status'] == _selectedFilter)
          .toList();
    }

    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered
          .where((apt) =>
              ((apt['patientName'] as String?)
                      ?.toLowerCase()
                      .contains(query) ??
                  false) ||
              ((apt['doctorName'] as String?)
                      ?.toLowerCase()
                      .contains(query) ??
                  false))
          .toList();
    }

    filtered.sort((a, b) {
      final dateA = a['appointmentDate'] as dynamic;
      final dateB = b['appointmentDate'] as dynamic;
      
      DateTime? parsedDateA, parsedDateB;
      
      try {
        if (dateA is String) parsedDateA = DateTime.parse(dateA);
        else if (dateA is DateTime) parsedDateA = dateA;
      } catch (_) {}
      
      try {
        if (dateB is String) parsedDateB = DateTime.parse(dateB);
        else if (dateB is DateTime) parsedDateB = dateB;
      } catch (_) {}
      
      if (parsedDateA != null && parsedDateB != null) {
        final dateCompare = parsedDateA.compareTo(parsedDateB);
        if (dateCompare != 0) return dateCompare;
      }
      
      final createdA = a['createdAt'] as dynamic;
      final createdB = b['createdAt'] as dynamic;
      
      DateTime? parsedCreatedA, parsedCreatedB;
      
      try {
        if (createdA is String) parsedCreatedA = DateTime.parse(createdA);
        else if (createdA is DateTime) parsedCreatedA = createdA;
      } catch (_) {}
      
      try {
        if (createdB is String) parsedCreatedB = DateTime.parse(createdB);
        else if (createdB is DateTime) parsedCreatedB = createdB;
      } catch (_) {}
      
      if (parsedCreatedA != null && parsedCreatedB != null) {
        return parsedCreatedA.compareTo(parsedCreatedB);
      }
      
      return 0;
    });

    return filtered;
  }

  int _calculateQueueNumber(Map<String, dynamic> apt) {
    final appDate = apt['appointmentDate'] as dynamic;
    DateTime? aptDate;
    
    try {
      if (appDate is String) aptDate = DateTime.parse(appDate);
      else if (appDate is DateTime) aptDate = appDate;
    } catch (_) {}
    
    if (aptDate == null) return 0;
    
    final validAptDate = aptDate;
    final sameDay = _filteredAppointments
        .where((a) {
          final aDate = a['appointmentDate'] as dynamic;
          DateTime? parsedADate;
          
          try {
            if (aDate is String) parsedADate = DateTime.parse(aDate);
            else if (aDate is DateTime) parsedADate = aDate;
          } catch (_) {}
          
          if (parsedADate == null) return false;
          
          return parsedADate.year == validAptDate.year &&
              parsedADate.month == validAptDate.month &&
              parsedADate.day == validAptDate.day &&
              (a['status'] == 'active' || a['status'] == 'scheduled' || a['status'] == 'ongoing');
        })
        .toList();
    
    sameDay.sort((a, b) {
      final aCreated = a[r'$createdAt'] as dynamic;
      final bCreated = b[r'$createdAt'] as dynamic;
      
      try {
        DateTime aDateTime = aCreated is String ? DateTime.parse(aCreated) : aCreated as DateTime;
        DateTime bDateTime = bCreated is String ? DateTime.parse(bCreated) : bCreated as DateTime;
        return aDateTime.compareTo(bDateTime);
      } catch (_) {
        return 0;
      }
    });
    
    return sameDay.indexWhere((a) => a[r'$id'] == apt[r'$id']) + 1;
  }

  int _getTotalInQueue(Map<String, dynamic> apt) {
    final appDate = apt['appointmentDate'] as dynamic;
    DateTime? aptDate;
    
    try {
      if (appDate is String) aptDate = DateTime.parse(appDate);
      else if (appDate is DateTime) aptDate = appDate;
    } catch (_) {}
    
    if (aptDate == null) return 0;
    
    final validAptDate = aptDate;
    final sameDay = _filteredAppointments
        .where((a) {
          final aDate = a['appointmentDate'] as dynamic;
          DateTime? parsedADate;
          
          try {
            if (aDate is String) parsedADate = DateTime.parse(aDate);
            else if (aDate is DateTime) parsedADate = aDate;
          } catch (_) {}
          
          if (parsedADate == null) return false;
          
          return parsedADate.year == validAptDate.year &&
              parsedADate.month == validAptDate.month &&
              parsedADate.day == validAptDate.day &&
              (a['status'] == 'active' || a['status'] == 'scheduled' || a['status'] == 'ongoing');
        })
        .toList();
    
    return sameDay.length;
  }

  void _showErrorSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccessSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _handleScheduleAppointment(Map<String, dynamic> apt) async {
    try {
      await _dbService.scheduleAppointment(
        appointmentId: apt[r'$id'],
        status: 'scheduled',
      );
      _showSuccessSnackbar('تم تحديث حالة الموعد');
      _loadAppointments();
    } catch (e) {
      _showErrorSnackbar('خطأ: $e');
    }
  }

  Future<void> _handleCancelAppointment(Map<String, dynamic> apt) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الموعد'),
        content: const Text('هل أنت متأكد من رغبتك في إلغاء هذا الموعد؟'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _dbService.scheduleAppointment(
                  appointmentId: apt[r'$id'],
                  status: 'cancelled',
                );
                if (mounted) {
                  context.pop();
                  _showSuccessSnackbar('تم إلغاء الموعد');
                  _loadAppointments();
                }
              } catch (e) {
                _showErrorSnackbar('خطأ: $e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إلغاء الموعد'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'scheduled':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'ongoing':
        return 'قيد الانتظار';
      case 'active':
        return 'محجوز';
      case 'completed':
        return 'مكتمل';
      case 'inactive':
        return 'ملغى';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: const Text('إدارة المواعيد'),
        elevation: 1,
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'ابحث عن مريض أو طبيب...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('الكل', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip('قيد الانتظار', 'ongoing'),
                  const SizedBox(width: 8),
                  _buildFilterChip('محجوز', 'active'),
                  const SizedBox(width: 8),
                  _buildFilterChip('مكتمل', 'completed'),
                  const SizedBox(width: 8),
                  _buildFilterChip('ملغى', 'inactive'),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredAppointments.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 64,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد مواعيد',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'لا توجد مواعيد متطابقة مع التصفية الحالية',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredAppointments.length,
                        itemBuilder: (context, index) {
                          final apt = _filteredAppointments[index];
                          final queueNum = _calculateQueueNumber(apt);
                          final totalQueue = _getTotalInQueue(apt);
                          return _buildAppointmentCard(apt, queueNum, totalQueue);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (_) {
        setState(() => _selectedFilter = value);
      },
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> apt, int queueNum, int totalQueue) {
    final status = apt['status'] as String? ?? 'ongoing';
    final isPending = status == 'ongoing';
    final isScheduled = status == 'active';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '#$queueNum',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${apt['patientName'] ?? 'مريض'} → ${apt['doctorName'] ?? 'طبيب'}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        apt['specialty'] ?? 'متخصص',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getStatusLabel(status),
                    style: TextStyle(
                      color: _getStatusColor(status),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: Theme.of(context).dividerColor),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6)),
                const SizedBox(width: 8),
                Text(
                  _formatDate(apt['appointmentDate']),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 24),
                Icon(Icons.access_time,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6)),
                const SizedBox(width: 8),
                Text(
                  apt['time'] ?? '--:--',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.queue, size: 16, color: Colors.blue.shade600),
                  const SizedBox(width: 8),
                  Text(
                    'رقم الترتيب: $queueNum من $totalQueue',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.blue.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            if (apt['reason'] != null && apt['reason'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'السبب:',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              Text(
                apt['reason'],
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPending)
                  ElevatedButton(
                    onPressed: () => _handleScheduleAppointment(apt),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('تأكيد'),
                  )
                else
                  const SizedBox.shrink(),
                const SizedBox(width: 8),
                if (isPending || isScheduled)
                  OutlinedButton(
                    onPressed: () => _handleCancelAppointment(apt),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('إلغاء'),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic date) {
    try {
      if (date == null) return '--/--/--';
      if (date is String) {
        return DateFormat('dd/MM/yyyy').format(DateTime.parse(date));
      }
      if (date is DateTime) {
        return DateFormat('dd/MM/yyyy').format(date);
      }
    } catch (e) {
      return '--/--/--';
    }
    return '--/--/--';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
