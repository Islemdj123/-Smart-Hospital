// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Système de laboratoire';

  @override
  String get labPortal => 'Portail du laboratoire';

  @override
  String get login => 'Connexion';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get logout => 'Déconnexion';

  @override
  String get tests => 'Tests';

  @override
  String get results => 'Résultats';

  @override
  String get requests => 'Demandes';

  @override
  String get samples => 'Échantillons';

  @override
  String get uploadResults => 'Télécharger les résultats';

  @override
  String get viewTests => 'Afficher les tests';

  @override
  String get manageRequests => 'Gérer les demandes';

  @override
  String get testResults => 'Résultats des tests';

  @override
  String get patientName => 'Nom du patient';

  @override
  String get testType => 'Type de test';

  @override
  String get status => 'Statut';

  @override
  String get dateSubmitted => 'Date de soumission';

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
