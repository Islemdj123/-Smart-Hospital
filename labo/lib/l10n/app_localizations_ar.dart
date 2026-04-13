// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'نظام المختبر';

  @override
  String get labPortal => 'بوابة المختبر';

  @override
  String get login => 'دخول';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get tests => 'الاختبارات';

  @override
  String get results => 'النتائج';

  @override
  String get requests => 'الطلبات';

  @override
  String get samples => 'العينات';

  @override
  String get uploadResults => 'رفع النتائج';

  @override
  String get viewTests => 'عرض الاختبارات';

  @override
  String get manageRequests => 'إدارة الطلبات';

  @override
  String get testResults => 'نتائج الاختبار';

  @override
  String get patientName => 'اسم المريض';

  @override
  String get testType => 'نوع الاختبار';

  @override
  String get status => 'الحالة';

  @override
  String get dateSubmitted => 'تاريخ التقديم';

  @override
  String error(Object message) {
    return 'خطأ: $message';
  }

  @override
  String get success => 'نجح';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get noResults => 'لا توجد نتائج';

  @override
  String get dashboard => 'لوحة التحكم';
}
