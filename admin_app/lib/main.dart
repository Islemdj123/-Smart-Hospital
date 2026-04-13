import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'theme/app_theme.dart';
import 'screens/admin_auth_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/patients_list_screen.dart';
import 'screens/doctor_verification_screen.dart';
import 'screens/appointments_management_screen.dart';
import 'screens/pricing_management_screen.dart';
import 'screens/branding_settings_screen.dart';
import 'screens/medical_records_screen.dart';
import 'screens/patient_registration_screen.dart';
import 'screens/announcements_management_screen.dart';
import 'providers/auth_provider.dart';
import 'l10n/app_localizations.dart';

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
          builder: (context, state) => const AdminAuthScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const AdminDashboardScreen(),
          routes: [
            GoRoute(
              path: 'patients',
              builder: (context, state) => const PatientsListScreen(),
            ),
            GoRoute(
              path: 'doctors',
              builder: (context, state) => const DoctorVerificationScreen(),
            ),
            GoRoute(
              path: 'appointments',
              builder: (context, state) => const AdminAppointmentsManagementScreen(),
            ),
            GoRoute(
              path: 'pricing',
              builder: (context, state) => const PricingManagementScreen(),
            ),
            GoRoute(
              path: 'branding',
              builder: (context, state) => const BrandingSettingsScreen(),
            ),
            GoRoute(
              path: 'medical-records',
              builder: (context, state) => const MedicalRecordsScreen(),
            ),
            GoRoute(
              path: 'register-patient',
              builder: (context, state) => const PatientRegistrationScreen(),
            ),
            GoRoute(
              path: 'announcements',
              builder: (context, state) => const AnnouncementsManagementScreen(),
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
      title: 'تطبيق الإدارة',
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
