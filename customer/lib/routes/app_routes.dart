import 'package:flutter/material.dart';
import '../pages/auth_flow_page.dart';
import '../pages/login_page.dart';
import '../pages/signup_page.dart';
import '../pages/home_page.dart';
import '../pages/profile_page.dart';
import '../pages/peoples_page.dart';
import '../pages/schedule_page.dart';
import '../pages/caregiver_detail_page.dart';
import '../pages/active_bookings_page.dart';
import '../pages/monthly_calendar_page.dart';
import '../pages/personal_details_page.dart';
import '../pages/add_post_page.dart';
import '../pages/quick_booking_page.dart';
import '../pages/app_lock_page.dart';
import '../pages/inbox_page.dart';
import '../pages/emergency_contacts_page.dart';
import '../pages/sos_live_emergency_page.dart';
import '../pages/service_category_detail_page.dart';
import '../components/services_section.dart';
import '../services/sos_service.dart';
import '../services/app_lock_service.dart';

/// All named route constants for the app.
class AppRoutes {
  AppRoutes._(); // prevent instantiation

  static const String appLock         = '/app-lock';
  static const String veryFirst       = '/';
  static const String welcome         = '/welcome';
  static const String signup          = '/signup';
  static const String login           = '/login';
  static const String home            = '/home';
  static const String profile         = '/profile';
  static const String peoples         = '/peoples';
  static const String schedule        = '/schedule';
  static const String caregiverDetail = '/caregiver-detail';
  static const String activeBookings  = '/active-bookings';
  static const String monthlyCalendar = '/monthly-calendar';
  static const String personalDetails = '/personal-details';
  static const String addPost         = '/add-post';
  static const String quickBooking    = '/quick-booking';
  static const String inbox           = '/inbox';
  static const String emergencyContacts = '/emergency-contacts';
  static const String sosEmergency     = '/sos-emergency';
  static const String serviceDetail    = '/service-detail';

  /// Route generator — pass this to [MaterialApp.onGenerateRoute].
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case appLock:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const AppLockPage(),
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        );

      case veryFirst:
        if (AppLockService.instance.shouldLock) {
          return MaterialPageRoute(
            builder: (_) => const AppLockPage(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const AuthFlowPage(initialPage: 0),
          settings: settings,
        );

      case welcome:
        if (AppLockService.instance.shouldLock) {
          return MaterialPageRoute(
            builder: (_) => const AppLockPage(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const AuthFlowPage(initialPage: 1),
          settings: settings,
        );

      case login:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const LoginPage(),
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            final curvedAnim = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0), // slides straight in from right side to left side
                end: Offset.zero,
              ).animate(curvedAnim),
              child: child,
            );
          },
        );

      case signup:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const SignupPage(),
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            final curvedAnim = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0), // slides straight in from right side to left side
                end: Offset.zero,
              ).animate(curvedAnim),
              child: child,
            );
          },
        );

      case home:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );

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

      case schedule:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const SchedulePage(),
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
                begin: const Offset(1.0, 0.0),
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

      case caregiverDetail:
        final caregiver = settings.arguments as CaregiverPerson;
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => CaregiverDetailPage(caregiver: caregiver),
          transitionDuration: const Duration(milliseconds: 400),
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
              child: child,
            );
          },
        );

      case activeBookings:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const ActiveBookingsPage(),
          transitionDuration: const Duration(milliseconds: 400),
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
              child: child,
            );
          },
        );

      case monthlyCalendar:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const MonthlyCalendarPage(),
          transitionDuration: const Duration(milliseconds: 400),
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
              child: child,
            );
          },
        );

      case personalDetails:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const PersonalDetailsPage(),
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

      case addPost:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const AddPostPage(),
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
                begin: const Offset(0.0, 1.0),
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

      case serviceDetail:
        final service = settings.arguments as CareService;
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => ServiceCategoryDetailPage(service: service),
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
              child: child,
            );
          },
        );

      case quickBooking:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const QuickBookingPage(),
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

      case inbox:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const InboxPage(),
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

      case emergencyContacts:
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (_, a, b) => const EmergencyContactsPage(),
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            );
          },
        );

      case sosEmergency:
        final incident = settings.arguments is SosIncident
            ? settings.arguments as SosIncident
            : (SosService.instance.activeIncident ??
                SosIncident(
                  id: 'SOS-EMERGENCY',
                  triggeredAt: DateTime.now(),
                  bookingId: 'MANUAL',
                  serviceTitle: 'On-Demand Household Service',
                  providerName: 'On-Site Specialist',
                  providerCategory: 'Home Service',
                  providerPhone: '+94 77 123 4567',
                  customerName: 'Customer',
                  customerPhone: '',
                  locationAddress: 'Colombo / Kurunegala, Sri Lanka',
                  gpsCoordinates: '6.8924° N, 79.8562° E',
                  emergencyContactsNotified: ['Emergency Services (119)'],
                ));
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => SosLiveEmergencyPage(incident: incident),
        );

      default:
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
