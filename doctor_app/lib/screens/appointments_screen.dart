import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../services/doctor_auth_service.dart';
import '../services/doctor_database_service.dart';
import '../models/appointment.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({Key? key}) : super(key: key);

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  final DoctorAuthService _authService = DoctorAuthService();
  final DoctorDatabaseService _dbService = DoctorDatabaseService();

  List<Appointment> _appointments = [];
  bool _isLoading = true;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() => _isLoading = true);
    try {
      final userId = await _authService.getCurrentUserId();
      if (userId == null) throw Exception('لم يتم العثور على معرف المستخدم');

      final appointments = await _dbService.getAppointments(doctorId: userId);
      setState(() => _appointments = appointments);
    } catch (e) {
      _showErrorSnackbar('خطأ في تحميل المواعيد: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Appointment> get _filteredAppointments {
    List<Appointment> filtered;
    if (_selectedFilter == 'all') {
      filtered = _appointments;
    } else {
      filtered = _appointments.where((apt) => apt.status == _selectedFilter).toList();
    }
    
    filtered.sort((a, b) {
      final dateCompare = a.appointmentDate.compareTo(b.appointmentDate);
      if (dateCompare != 0) return dateCompare;
      return a.createdAt.compareTo(b.createdAt);
    });
    
    return filtered;
  }

  int _calculateQueueNumber(Appointment apt) {
    final sameDay = _filteredAppointments
        .where((a) => a.appointmentDate.year == apt.appointmentDate.year &&
            a.appointmentDate.month == apt.appointmentDate.month &&
            a.appointmentDate.day == apt.appointmentDate.day &&
            (a.status == 'active' || a.status == 'scheduled' || a.status == 'ongoing'))
        .toList();
    return sameDay.indexWhere((a) => a.id == apt.id) + 1;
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

  Future<void> _handleConfirmAppointment(Appointment apt) async {
    try {
      await _dbService.confirmAppointment(apt.id);
      _showSuccessSnackbar('تم تأكيد الموعد');
      _loadAppointments();
    } catch (e) {
      _showErrorSnackbar('خطأ: $e');
    }
  }

  Future<void> _handleCancelAppointment(Appointment apt) async {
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
                await _dbService.cancelAppointment(apt.id);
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

  Future<void> _handleCompleteAppointment(Appointment apt) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء الموعد'),
        content: const Text('هل تريد إنهاء هذا الموعد؟ سيتم حساب التكاليف وإنشاء الفاتورة تلقائياً'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                context.pop();
                await _dbService.completeAppointment(apt.id);
                _showSuccessSnackbar('تم إنهاء الموعد وإنشاء الفاتورة');
                _loadAppointments();
              } catch (e) {
                _showErrorSnackbar('خطأ في إنهاء الموعد: $e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('إنهاء الموعد'),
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
      case 'active':
        return Colors.blue;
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
        title: const Text('إدارة المواعيد'),
        toolbarHeight: 70,
        elevation: 1,
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                          return _buildAppointmentCard(apt, queueNum);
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

  Widget _buildAppointmentCard(Appointment apt, int queueNum) {
    final isPending = apt.status == 'ongoing';
    final isScheduled = apt.status == 'active';
    final isCompleted = apt.status == 'completed';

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
                              apt.patientName,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        apt.reason ?? 'لا يوجد سبب محدد',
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
                    color: _getStatusColor(apt.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getStatusLabel(apt.status),
                    style: TextStyle(
                      color: _getStatusColor(apt.status),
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
                  DateFormat('dd/MM/yyyy').format(apt.appointmentDate),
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
                  apt.time,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (apt.completedAt != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.check_circle,
                      size: 16,
                      color: Colors.green.shade600),
                  const SizedBox(width: 8),
                  Text(
                    'انتهى في: ${DateFormat('HH:mm:ss').format(apt.completedAt!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green.shade600,
                        ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPending)
                  ElevatedButton(
                    onPressed: () => _handleConfirmAppointment(apt),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('تأكيد'),
                  )
                else
                  const SizedBox.shrink(),
                const SizedBox(width: 8),
                if (isScheduled)
                  ElevatedButton(
                    onPressed: () => _handleCompleteAppointment(apt),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    child: const Text('إنهاء الموعد'),
                  )
                else
                  const SizedBox.shrink(),
                const SizedBox(width: 8),
                if ((isPending || isScheduled) && !isCompleted)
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

  @override
  void dispose() {
    super.dispose();
  }
}
