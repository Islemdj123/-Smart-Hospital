import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/notification_service.dart';
import '../services/doctor_auth_service.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationService _notificationService = NotificationService();
  final DoctorAuthService _authService = DoctorAuthService();
  int _unreadCount = 0;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
    _subscribeToNotifications();
  }

  Future<void> _loadUnreadCount() async {
    _userId = await _authService.getCurrentUserId();
    if (_userId != null) {
      final count = await _notificationService.getUnreadCount(_userId!, 'doctor');
      if (mounted) {
        setState(() {
          _unreadCount = count;
        });
      }
    }
  }

  void _subscribeToNotifications() async {
    _userId = await _authService.getCurrentUserId();
    if (_userId != null) {
      _notificationService.subscribeToNotifications(_userId!).listen((event) {
        _loadUnreadCount();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF64748B), size: 24),
          onPressed: () {
            context.push('/notifications').then((_) => _loadUnreadCount());
          },
        ),
        if (_unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                _unreadCount > 9 ? '9+' : '$_unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
