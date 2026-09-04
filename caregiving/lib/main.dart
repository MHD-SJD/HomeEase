import 'package:flutter/material.dart';
import 'routes/app_routes.dart';
import 'services/app_lock_service.dart';

void main() {
  runApp(const CareConnectApp());
}

class CareConnectApp extends StatelessWidget {
  const CareConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareConnect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A3C5E),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      // Starting route (App Lock if enabled, otherwise VeryFirst landing screen)
      initialRoute: AppLockService.instance.shouldLock ? AppRoutes.appLock : AppRoutes.veryFirst,
      // All routes handled centrally
      onGenerateRoute: AppRoutes.generateRoute,
    );
  }
}
