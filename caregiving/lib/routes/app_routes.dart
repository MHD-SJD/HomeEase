import 'package:flutter/material.dart';
import '../pages/login_page.dart';
import '../pages/home_page.dart';
<<<<<<< HEAD
<<<<<<< HEAD
import '../pages/profile_page.dart';
import '../pages/peoples_page.dart';
=======
>>>>>>> 50fb1c3 (Login and Home)
=======
import '../pages/profile_page.dart';
import '../pages/peoples_page.dart';
>>>>>>> fa88c79 (comit 4)

/// All named route constants for the app.
class AppRoutes {
  AppRoutes._(); // prevent instantiation

  static const String login = '/login';
  static const String home = '/home';
<<<<<<< HEAD
<<<<<<< HEAD
  static const String profile = '/profile';
  static const String peoples = '/peoples';
=======
>>>>>>> 50fb1c3 (Login and Home)
=======
  static const String profile = '/profile';
  static const String peoples = '/peoples';
>>>>>>> fa88c79 (comit 4)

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

<<<<<<< HEAD
<<<<<<< HEAD
=======
>>>>>>> fa88c79 (comit 4)
      case peoples:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const PeoplesPage(),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            final curvedAnim = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(curvedAnim),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
        );

      case profile:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const ProfilePage(),
          transitionDuration: const Duration(milliseconds: 400),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            final curvedAnim = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
              reverseCurve: Curves.easeInQuart,
            );

            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0), // slides in smoothly from the right
                end: Offset.zero,
              ).animate(curvedAnim),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
        );

<<<<<<< HEAD
=======
>>>>>>> 50fb1c3 (Login and Home)
=======
>>>>>>> fa88c79 (comit 4)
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
