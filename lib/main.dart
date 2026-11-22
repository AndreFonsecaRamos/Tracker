import 'package:flutter/material.dart';
import 'home_page.dart';
import 'package:provider/provider.dart';
import 'exp_gps.dart';
import 'services/workout_diagnostic.dart';
import 'movement_analyzer.dart';
import 'heart_rate_controller.dart';
import 'package:permission_handler/permission_handler.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized(); 

  await Permission.notification.request();

  runApp(
    // O teu MultiProvider continua igual...
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WorkoutDiagnostic()),
        ChangeNotifierProvider(create: (context) => GPSController(diagnostic: context.read<WorkoutDiagnostic>())),
        ChangeNotifierProvider(create: (context) => ImprovedMovementAnalyzer(diagnostic: context.read<WorkoutDiagnostic>())),
        ChangeNotifierProvider(create: (_) => HeartRateController()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rowing tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Rowing tracker Home Page'),
    );
  }
}