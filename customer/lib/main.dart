import 'package:flutter/material.dart';
import 'routes/app_routes.dart';
import 'services/app_lock_service.dart';
import 'services/api_client.dart';
import 'services/language_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.init();
  await LanguageService.instance.init();
  runApp(const CareConnectApp());
}

class CareConnectApp extends StatelessWidget {
  const CareConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Home Ease',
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
          initialRoute: AppLockService.instance.shouldLock
              ? AppRoutes.appLock
              : AppRoutes.veryFirst,
          // All routes handled centrally
          onGenerateRoute: AppRoutes.generateRoute,
        );
      },
    );
  }
}
