// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Admin Dashboard';

  @override
  String get adminPanel => 'Administration Panel';

  @override
  String get login => 'Login';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get logout => 'Logout';

  @override
  String get users => 'Users';

  @override
  String get doctors => 'Doctors';

  @override
  String get patients => 'Patients';

  @override
  String get approveDoctor => 'Approve Doctor';

  @override
  String get rejectDoctor => 'Reject Doctor';

  @override
  String get manageUsers => 'Manage Users';

  @override
  String get hospitalSettings => 'Hospital Settings';

  @override
  String get systemConfiguration => 'System Configuration';

  @override
  String get reports => 'Reports';

  @override
  String get analytics => 'Analytics';

  @override
  String get backups => 'Backups';

  @override
  String error(Object message) {
    return 'Error: $message';
  }

  @override
  String get success => 'Success';

  @override
  String get loading => 'Loading...';

  @override
  String get noResults => 'No results';

  @override
  String get dashboard => 'Dashboard';
}
