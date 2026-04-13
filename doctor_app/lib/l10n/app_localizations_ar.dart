// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'تطبيق الطبيب';

  @override
  String get doctorLogin => 'دخول الطبيب';

  @override
  String get doctorRegistration => 'تسجيل طبيب جديد';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get specialty => 'التخصص';

  @override
  String get institution => 'اسم المؤسسة';

  @override
  String get login => 'دخول';

  @override
  String get register => 'تسجيل';

  @override
  String get noAccount => 'ليس لديك حساب؟ سجل الآن';

  @override
  String get haveAccount => 'هل لديك حساب؟ ادخل الآن';

  @override
  String error(Object message) {
    return 'خطأ: $message';
  }

  @override
  String get smartWorkspace => 'مساحة العمل الذكية';

  @override
  String get userProfile => 'الملف الشخصي';

  @override
  String get appointmentManagement => 'إدارة المواعيد';

  @override
  String get institutionSettings => 'إعدادات المؤسسة';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get todayOverview => 'نظرة عامة اليوم';

  @override
  String get totalPatients => 'إجمالي المرضى';

  @override
  String get todayAppointments => 'مواعيد اليوم';

  @override
  String get reports => 'التقارير';

  @override
  String get searchPatient => 'البحث عن مريض';

  @override
  String get searchByNameOrEmail => 'ابحث بالاسم أو البريد الإلكتروني...';

  @override
  String get criticalCaseAlerts => 'تنبيهات الحالات الحرجة';

  @override
  String registeredPatients(Object count) {
    return 'المرضى المسجلين ($count)';
  }

  @override
  String get noResults => 'لا توجد نتائج';

  @override
  String get newAppointment => 'موعد جديد';

  @override
  String get aiSummaryToday => 'ملخص AI لليوم';

  @override
  String get noAlertsAllPatientsFine =>
      'لا توجد تنبيهات. جميع المرضى بحالة جيدة';

  @override
  String get userIdNotFound => 'لم يتم العثور على معرف المستخدم';

  @override
  String get accountNotFound => 'هذا الحساب غير موجود';

  @override
  String get accountNotActive => 'حسابك لم يتم تفعيله بعد من قبل الإدارة';

  @override
  String get retryButton => 'إعادة محاولة';

  @override
  String get dashboardTitle => 'لوحة تحكم الطبيب';
}
