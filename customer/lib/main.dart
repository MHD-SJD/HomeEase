import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'routes/app_routes.dart';
import 'services/app_lock_service.dart';
import 'services/api_client.dart';
import 'services/language_service.dart';
import 'services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.init();  
  await LanguageService.instance.init();
  await ThemeService.instance.init();
  runApp(const CareConnectApp());  // runthe flutter application
}

class CareConnectApp extends StatelessWidget {
  const CareConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        LanguageService.instance,
        ThemeService.instance,
      ]),
      builder: (context, _) {
        return MaterialApp(
          title: 'Home Ease',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _AppScrollBehavior(),
          themeMode: ThemeService.instance.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1C2541),
              primary: const Color(0xFF1C2541),
              secondary: const Color(0xFFD97706),
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF4F7FB),
            cardColor: Colors.white,
            fontFamily: 'Roboto',
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF5BC0DE),
              primary: const Color(0xFF5BC0DE),
              secondary: const Color(0xFFD97706),
              brightness: Brightness.dark,
              surface: const Color(0xFF1C2541),
            ),
            scaffoldBackgroundColor: const Color(0xFF0B132B),
            cardColor: const Color(0xFF1C2541),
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

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}
