import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'theme/app_theme.dart';
import 'screens/doctor_auth_screen.dart';
import 'screens/doctor_dashboard_screen.dart';
import 'screens/appointments_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/hospital_settings_screen.dart';
import 'screens/patient_detail_screen.dart';
import 'screens/create_appointment_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/lab_request_screen.dart';
import 'providers/auth_provider.dart';
import 'l10n/app_localizations.dart';
import 'models/doctor_user.dart';
import 'models/patient_record.dart';
import 'services/doctor_database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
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
          builder: (context, state) => const DoctorAuthScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const DoctorDashboardScreen(),
          routes: [
            GoRoute(
              path: 'appointments',
              builder: (context, state) => const DoctorAppointmentsScreen(),
            ),
            GoRoute(
              path: 'settings',
              builder: (context, state) => const HospitalSettingsScreen(),
            ),
            GoRoute(
              path: 'profile',
              builder: (context, state) {
                final user = authProvider.userProfile != null 
                  ? DoctorUser.fromJson(authProvider.userProfile!) 
                  : null;
                if (user == null) return const Scaffold(body: Center(child: Text('User not found')));
                return ProfileScreen(user: user);
              },
            ),
            GoRoute(
              path: 'patient/:id',
              builder: (context, state) {
                final patientId = state.pathParameters['id']!;
                final patient = state.extra as PatientRecord?;
                final doctorUser = authProvider.userProfile != null 
                  ? DoctorUser.fromJson(authProvider.userProfile!) 
                  : null;

                if (doctorUser == null) return const Scaffold(body: Center(child: Text('Doctor not found')));

                if (patient != null) {
                  return PatientDetailScreen(patient: patient, doctorUser: doctorUser);
                }

                return FutureBuilder<PatientRecord?>(
                  future: DoctorDatabaseService().getPatientById(patientId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(body: Center(child: CircularProgressIndicator()));
                    }
                    if (snapshot.hasError || !snapshot.hasData) {
                      return const Scaffold(body: Center(child: Text('Patient not found')));
                    }
                    return PatientDetailScreen(patient: snapshot.data!, doctorUser: doctorUser);
                  },
                );
              },
            ),
            GoRoute(
              path: 'create-appointment',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;
                return CreateAppointmentScreen(
                  doctorUser: extra['doctorUser'] as DoctorUser,
                  patients: extra['patients'] as List<PatientRecord>,
                  onAppointmentCreated: extra['onAppointmentCreated'] as VoidCallback,
                );
              },
            ),
            GoRoute(
              path: 'notifications',
              builder: (context, state) => const NotificationsScreen(),
            ),
            GoRoute(
              path: 'lab-request',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;
                return LabRequestScreen(
                  patient: extra['patient'] as PatientRecord,
                  doctorUser: extra['doctorUser'] as DoctorUser,
                );
              },
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text('Page not found: ${state.error}'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('جاري التحقق من الجلسة...'),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'تطبيق الطبيب',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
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
