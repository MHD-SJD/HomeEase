import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'routers/app_routes.dart';
import 'services/api_client.dart';
import 'services/language_service.dart';
import 'theme/app_colors.dart';
import 'services/local_state_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStateStore.instance.initialize();
  ApiClient().restoreAuthToken();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final String initialRoute;

  const MyApp({super.key, this.initialRoute = AppRoutes.initialRoute});

  @override
  Widget build(BuildContext context) {
    const primaryColor = AppColors.primaryGreen;

    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Service Provider Portal',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _AppScrollBehavior(),
          builder: (context, child) => ValueListenableBuilder<String?>(
            valueListenable: LocalStateStore.instance.error,
            builder: (_, error, _) => Column(
              children: [
                if (error != null)
                  Material(
                    color: Colors.orange.shade100,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(error),
                      ),
                    ),
                  ),
                Expanded(child: child ?? const SizedBox()),
              ],
            ),
          ),
          theme: ThemeData(
            useMaterial3: true,
            primaryColor: AppColors.slateBlue,
            scaffoldBackgroundColor: AppColors.surfaceBg,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.slateBlue,
              primary: AppColors.slateBlue,
              secondary: AppColors.skyCyan,
              tertiary: AppColors.amberOrange,
              surface: Colors.white,
              brightness: Brightness.light,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primaryColor, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Colors.redAccent,
                  width: 1.5,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent, width: 2),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          initialRoute: initialRoute,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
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
