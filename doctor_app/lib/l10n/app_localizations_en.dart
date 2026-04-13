// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Doctor App';

  @override
  String get doctorLogin => 'Doctor Login';

  @override
  String get doctorRegistration => 'New Doctor Registration';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get fullName => 'Full Name';

  @override
  String get specialty => 'Specialty';

  @override
  String get institution => 'Institution Name';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get noAccount => 'Don\'t have an account? Register now';

  @override
  String get haveAccount => 'Already have an account? Login now';

  @override
  String error(Object message) {
    return 'Error: $message';
  }

  @override
  String get smartWorkspace => 'Smart Workspace';

  @override
  String get userProfile => 'User Profile';

  @override
  String get appointmentManagement => 'Appointment Management';

  @override
  String get institutionSettings => 'Institution Settings';

  @override
  String get logout => 'Logout';

  @override
  String get todayOverview => 'Today\'s Overview';

  @override
  String get totalPatients => 'Total Patients';

  @override
  String get todayAppointments => 'Today\'s Appointments';

  @override
  String get reports => 'Reports';

  @override
  String get searchPatient => 'Search Patient';

  @override
  String get searchByNameOrEmail => 'Search by name or email...';

  @override
  String get criticalCaseAlerts => 'Critical Case Alerts';

  @override
  String registeredPatients(Object count) {
    return 'Registered Patients ($count)';
  }

  @override
  String get noResults => 'No results';

  @override
  String get newAppointment => 'New Appointment';

  @override
  String get aiSummaryToday => 'AI Summary for Today';

  @override
  String get noAlertsAllPatientsFine =>
      'No alerts. All patients are in good condition.';

  @override
  String get userIdNotFound => 'User ID not found';

  @override
  String get accountNotFound => 'This account does not exist';

  @override
  String get accountNotActive =>
      'Your account has not been activated yet by the administration';

  @override
  String get retryButton => 'Retry';

  @override
  String get dashboardTitle => 'Doctor Dashboard';
}
