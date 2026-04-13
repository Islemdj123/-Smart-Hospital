import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/doctor_user.dart';

class ProfileScreen extends StatelessWidget {
  final DoctorUser user;

  const ProfileScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('الملف الشخصي', style: GoogleFonts.notoSansArabic()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 50,
              child: Icon(Icons.person, size: 50),
            ),
            const SizedBox(height: 20),
            Text(
              user.fullName,
              style: GoogleFonts.notoSansArabic(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              user.specialty,
              style: GoogleFonts.notoSansArabic(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            _buildInfoCard(context),
            const SizedBox(height: 20),
            _buildScheduleCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('معلومات العمل', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 18)),
            const Divider(),
            _buildInfoRow(Icons.business, 'القسم', user.department ?? 'غير محدد'),
            _buildInfoRow(Icons.room, 'القاعة / الغرفة', user.roomNumber ?? 'غير محدد'),
            _buildInfoRow(Icons.email, 'البريد الإلكتروني', user.email),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(BuildContext context) {
    if (user.workSchedule == null || user.workSchedule!.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('لم يتم تحديد جدول العمل بعد', style: GoogleFonts.notoSansArabic()),
        ),
      );
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('جدول العمل الأسبوعي', style: GoogleFonts.notoSansArabic(fontWeight: FontWeight.bold, fontSize: 18)),
            const Divider(),
            ...user.workSchedule!.keys.map((day) {
              final data = user.workSchedule![day];
              if (data['enabled'] == false) return const SizedBox.shrink();
              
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
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(dayAr!, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (data['morning'].isNotEmpty) Text('صباحاً: ${data['morning']}'),
                        if (data['evening'].isNotEmpty) Text('مساءاً: ${data['evening']}'),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
