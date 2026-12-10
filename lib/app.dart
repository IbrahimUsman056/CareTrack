import 'package:flutter/material.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'screens/common/splash_screen.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/common/login_screen.dart';
import 'screens/doctor/doctor_home_screen.dart';
import 'screens/patient/patient_home_screen.dart';

class CareTrackApp extends StatelessWidget {
  const CareTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
    );
  }
}

// Decides which screen to show based on login state and role
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isInitializing) return const SplashScreen();
    if (!auth.isLoggedIn) return const LoginScreen();
    if (auth.user!.isDoctor) return const DoctorHomeScreen();
    return const PatientHomeScreen();
  }
}