// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Laboratory System';

  @override
  String get labPortal => 'Laboratory Portal';

  @override
  String get login => 'Login';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get logout => 'Logout';

  @override
  String get tests => 'Tests';

  @override
  String get results => 'Results';

  @override
  String get requests => 'Requests';

  @override
  String get samples => 'Samples';

  @override
  String get uploadResults => 'Upload Results';

  @override
  String get viewTests => 'View Tests';

  @override
  String get manageRequests => 'Manage Requests';

  @override
  String get testResults => 'Test Results';

  @override
  String get patientName => 'Patient Name';

  @override
  String get testType => 'Test Type';

  @override
  String get status => 'Status';

  @override
  String get dateSubmitted => 'Date Submitted';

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
