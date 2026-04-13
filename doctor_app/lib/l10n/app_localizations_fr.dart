// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Application Médecin';

  @override
  String get doctorLogin => 'Connexion Médecin';

  @override
  String get doctorRegistration => 'Inscription Nouveau Médecin';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get fullName => 'Nom complet';

  @override
  String get specialty => 'Spécialité';

  @override
  String get institution => 'Nom de l\'établissement';

  @override
  String get login => 'Connexion';

  @override
  String get register => 'S\'inscrire';

  @override
  String get noAccount =>
      'Vous n\'avez pas de compte? Inscrivez-vous maintenant';

  @override
  String get haveAccount => 'Vous avez un compte? Connectez-vous maintenant';

  @override
  String error(Object message) {
    return 'Erreur: $message';
  }

  @override
  String get smartWorkspace => 'Espace de travail intelligent';

  @override
  String get userProfile => 'Profil utilisateur';

  @override
  String get appointmentManagement => 'Gestion des rendez-vous';

  @override
  String get institutionSettings => 'Paramètres de l\'établissement';

  @override
  String get logout => 'Déconnexion';

  @override
  String get todayOverview => 'Aperçu d\'aujourd\'hui';

  @override
  String get totalPatients => 'Nombre total de patients';

  @override
  String get todayAppointments => 'Rendez-vous d\'aujourd\'hui';

  @override
  String get reports => 'Rapports';

  @override
  String get searchPatient => 'Rechercher un patient';

  @override
  String get searchByNameOrEmail => 'Rechercher par nom ou email...';

  @override
  String get criticalCaseAlerts => 'Alertes de cas critiques';

  @override
  String registeredPatients(Object count) {
    return 'Patients enregistrés ($count)';
  }

  @override
  String get noResults => 'Aucun résultat';

  @override
  String get newAppointment => 'Nouveau rendez-vous';

  @override
  String get aiSummaryToday => 'Résumé IA pour aujourd\'hui';

  @override
  String get noAlertsAllPatientsFine =>
      'Aucune alerte. Tous les patients vont bien';

  @override
  String get userIdNotFound => 'ID utilisateur introuvable';

  @override
  String get accountNotFound => 'Ce compte n\'existe pas';

  @override
  String get accountNotActive =>
      'Votre compte n\'a pas encore été activé par l\'administration';

  @override
  String get retryButton => 'Réessayer';

  @override
  String get dashboardTitle => 'Tableau de bord du médecin';
}
