import 'package:flutter/material.dart';
import '../pages/login_page.dart';
import '../pages/home_page.dart';

/// All named route constants for the app.
class AppRoutes {
  AppRoutes._(); // prevent instantiation

  static const String login = '/login';
  static const String home = '/home';

  /// Route generator — pass this to [MaterialApp.onGenerateRoute].
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(
          builder: (_) => const LoginPage(),
          settings: settings,
        );

      case home:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );

      default:
        // Fallback: unknown route → back to login
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for "${settings.name}"'),
            ),
          ),
        );
    }
  }
}
