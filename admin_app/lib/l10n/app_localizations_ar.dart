// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'لوحة التحكم الإدارية';

  @override
  String get adminPanel => 'لوحة الإدارة';

  @override
  String get login => 'دخول';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get users => 'المستخدمون';

  @override
  String get doctors => 'الأطباء';

  @override
  String get patients => 'المرضى';

  @override
  String get approveDoctor => 'الموافقة على الطبيب';

  @override
  String get rejectDoctor => 'رفض الطبيب';

  @override
  String get manageUsers => 'إدارة المستخدمين';

  @override
  String get hospitalSettings => 'إعدادات المستشفى';

  @override
  String get systemConfiguration => 'إعدادات النظام';

  @override
  String get reports => 'التقارير';

  @override
  String get analytics => 'التحليلات';

  @override
  String get backups => 'النسخ الاحتياطية';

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
