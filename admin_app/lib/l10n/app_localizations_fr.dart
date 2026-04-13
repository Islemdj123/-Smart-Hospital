// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Tableau de bord administratif';

  @override
  String get adminPanel => 'Panneau d\'administration';

  @override
  String get login => 'Connexion';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get logout => 'Déconnexion';

  @override
  String get users => 'Utilisateurs';

  @override
  String get doctors => 'Médecins';

  @override
  String get patients => 'Patients';

  @override
  String get approveDoctor => 'Approuver médecin';

  @override
  String get rejectDoctor => 'Rejeter médecin';

  @override
  String get manageUsers => 'Gérer les utilisateurs';

  @override
  String get hospitalSettings => 'Paramètres de l\'hôpital';

  @override
  String get systemConfiguration => 'Configuration du système';

  @override
  String get reports => 'Rapports';

  @override
  String get analytics => 'Analytique';

  @override
  String get backups => 'Sauvegardes';

  @override
  String error(Object message) {
    return 'Erreur: $message';
  }

  @override
  String get success => 'Succès';

  @override
  String get loading => 'Chargement en cours...';

  @override
  String get noResults => 'Aucun résultat';

  @override
  String get dashboard => 'Tableau de bord';
}
