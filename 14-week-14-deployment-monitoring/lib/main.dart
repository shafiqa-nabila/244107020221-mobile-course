import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'features/beta_monitoring_page.dart';
import 'monitoring/monitoring_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  MonitoringBackend backend;
  var firebaseReady = false;

  try {
    await Firebase.initializeApp();
    backend = FirebaseMonitoringBackend();
    firebaseReady = true;
  } catch (_) {
    // Fallback ke demo lokal bila FirebaseOptions / google-services.json belum tersedia
    backend = LocalDemoMonitoringBackend();
  }

  final monitoringService = MonitoringService(
    backend: backend,
    isFirebaseConnected: firebaseReady,
  );

  // Hook global untuk error sinkron pada Flutter framework
  FlutterError.onError = (errorDetails) {
    monitoringService.recordFlutterError(errorDetails);
  };

  // Hook global untuk error asinkron di luar zona widget Flutter
  PlatformDispatcher.instance.onError = (error, stack) {
    monitoringService.recordError(
      error,
      stack,
      reason: 'Uncaught PlatformDispatcher error',
      fatal: true,
    );
    return true;
  };

  runApp(CampusBetaApp(monitoringService: monitoringService));
}

class CampusBetaApp extends StatelessWidget {
  final MonitoringService monitoringService;

  const CampusBetaApp({super.key, required this.monitoringService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Notify Beta (Week 14)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: BetaMonitoringPage(monitoringService: monitoringService),
    );
  }
}

