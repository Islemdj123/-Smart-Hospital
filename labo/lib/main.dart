import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'theme/app_theme.dart';
import 'screens/labo_auth_screen.dart';
import 'screens/labo_dashboard_screen.dart';
import 'screens/lab_history_screen.dart';
import 'screens/hospital_settings_screen.dart';
import 'screens/direct_analysis_screen.dart';
import 'screens/patient_details_screen.dart';
import 'screens/lab_results_screen.dart';
import 'screens/notifications_screen.dart';
import 'models/lab_request_model.dart';
import 'models/patient_with_requests.dart';
import 'providers/auth_provider.dart';
import 'l10n/app_localizations.dart';
import 'services/labo_database_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    _router = GoRouter(
      refreshListenable: authProvider,
      initialLocation: '/',
      redirect: (context, state) {
        final bool isLoading = authProvider.isLoading;
        final bool isAuthenticated = authProvider.isAuthenticated;
        final bool isLoggingIn = state.matchedLocation == '/login';

        if (isLoading) return null;

        if (!isAuthenticated) {
          return isLoggingIn ? null : '/login';
        }

        if (isLoggingIn) {
          return '/';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LaboAuthScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) {
            if (authProvider.userProfile == null) {
               return const Scaffold(body: Center(child: Text('User Profile missing')));
            }
            return LaboDashboardScreen(user: LaboUser.fromJson(authProvider.userProfile!));
          },
          routes: [
            GoRoute(
              path: 'history',
              builder: (context, state) => LabHistoryScreen(laboUser: LaboUser.fromJson(authProvider.userProfile!)),
            ),
            GoRoute(
              path: 'settings',
              builder: (context, state) => const HospitalSettingsScreen(),
            ),
            GoRoute(
              path: 'direct-analysis',
              builder: (context, state) => DirectAnalysisScreen(laboUser: LaboUser.fromJson(authProvider.userProfile!)),
            ),
            GoRoute(
              path: 'patient/:id',
              builder: (context, state) {
                final patientId = state.pathParameters['id']!;
                final patient = state.extra as PatientWithRequests?;
                final laboUser = authProvider.userProfile != null 
                  ? LaboUser.fromJson(authProvider.userProfile!) 
                  : null;

                if (laboUser == null) return const Scaffold(body: Center(child: Text('Labo User not found')));

                if (patient != null) {
                  return PatientDetailsScreen(patient: patient, laboUser: laboUser);
                }

                return FutureBuilder<PatientWithRequests?>(
                  future: LaboDatabaseService().getPatientWithRequestsById(patientId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(body: Center(child: CircularProgressIndicator()));
                    }
                    if (snapshot.hasError || !snapshot.hasData) {
                      return const Scaffold(body: Center(child: Text('Patient not found')));
                    }
                    return PatientDetailsScreen(patient: snapshot.data!, laboUser: laboUser);
                  },
                );
              },
            ),
            GoRoute(
              path: 'notifications',
              builder: (context, state) => const NotificationsScreen(),
            ),
            GoRoute(
              path: 'results',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;
                return LabResultsScreen(
                  request: extra['request'] as LabRequestModel,
                  laboUser: extra['laboUser'] as LaboUser,
                  testPrices: extra['testPrices'] as Map<String, double>,
                );
              },
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(child: Text('Page not found: ${state.error}')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LaboAppTheme.lightTheme,
        home: const Scaffold(
          body: SafeArea(
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'تطبيق المخبر',
      debugShowCheckedModeBanner: false,
      theme: LaboAppTheme.lightTheme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }
}
