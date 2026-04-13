import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/notification_service.dart';
import '../services/admin_auth_service.dart';
import '../models/app_notification.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();
  final AdminAuthService _authService = AdminAuthService();
  List<AppNotification> _notifications = [];
  bool _isLoading = true;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    _userId = await _authService.getCurrentUserId();
    if (_userId != null) {
      final notifs = await _notificationService.getNotifications(_userId!, 'admin');
      if (mounted) {
        setState(() {
          _notifications = notifs;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAsRead(String id) async {
    await _notificationService.markAsRead(id);
    _loadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        toolbarHeight: 80,
        title: Text(
          'التنبيهات',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () async {
                for (var n in _notifications.where((n) => !n.isRead)) {
                  await _notificationService.markAsRead(n.id);
                }
                _loadNotifications();
              },
              child: const Text('تحديد الكل كمقروء'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final notif = _notifications[index];
                    return _buildNotificationCard(notif);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا توجد تنبيهات حالياً',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification notif) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: notif.isRead ? Colors.transparent : const Color(0xFF3B82F6).withOpacity(0.3),
          width: 1,
        ),
      ),
      color: notif.isRead ? Colors.white : const Color(0xFFEFF6FF),
      child: InkWell(
        onTap: () => _markAsRead(notif.id),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTypeIcon(notif.type),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          notif.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.w800,
                            fontSize: 15,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          _formatDate(notif.createdAt),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.body,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (!notif.isRead)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF3B82F6),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn().slideX(begin: 0.1, end: 0);
  }

  Widget _buildTypeIcon(String type) {
    IconData iconData;
    Color bgColor;
    Color iconColor;

    switch (type) {
      case 'lab_request':
        iconData = Icons.science_outlined;
        bgColor = Colors.purple[50]!;
        iconColor = Colors.purple;
        break;
      case 'lab_result':
        iconData = Icons.biotech_outlined;
        bgColor = Colors.green[50]!;
        iconColor = Colors.green;
        break;
      case 'prescription':
        iconData = Icons.medication_outlined;
        bgColor = Colors.blue[50]!;
        iconColor = Colors.blue;
        break;
      case 'invoice':
        iconData = Icons.receipt_long_outlined;
        bgColor = Colors.orange[50]!;
        iconColor = Colors.orange;
        break;
      case 'activity':
      default:
        iconData = Icons.notifications_outlined;
        bgColor = Colors.blueGrey[50]!;
        iconColor = Colors.blueGrey;
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(iconData, color: iconColor, size: 20),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 60) {
      return 'منذ ${difference.inMinutes} دقيقة';
    } else if (difference.inHours < 24) {
      return 'منذ ${difference.inHours} ساعة';
    } else {
      return '${date.year}/${date.month}/${date.day}';
    }
  }
}
