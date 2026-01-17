import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/appointments_screen.dart';
import 'screens/doctor_detail_screen.dart';
import 'screens/medicines_screen.dart';
import 'screens/records_screen.dart';
import 'screens/emergency_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'screens/appointment_history_screen.dart';
import 'screens/rider_dashboard_screen.dart';
import 'models/doctor.dart';
import 'theme/app_theme.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    print('Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');
    runApp(const ProviderScope(child: MyApp()));
  } catch (e) {
    print('Error initializing Firebase: $e');
    runApp(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: Text('Failed to initialize app. Please try again later.'),
            ),
          ),
        ),
      ),
    );
  }
}

// Import providers from their respective files

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Set system UI overlay style for premium look
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'ClinicOS Patient',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/appointments': (context) => const AppointmentsScreen(),
        '/doctor-detail': (context) {
          final doctor = ModalRoute.of(context)!.settings.arguments as Doctor;
          return DoctorDetailScreen(doctor: doctor);
        },
        '/medicines': (context) => const MedicinesScreen(),
        '/records': (context) => const RecordsScreen(),
        '/emergency': (context) => const EmergencyScreen(),
        '/my-bookings': (context) => const MyBookingsScreen(),
        '/appointment-history': (context) => const AppointmentHistoryScreen(),
        '/rider-dashboard': (context) => const RiderDashboardScreen(),
      },
    );
  }
}
