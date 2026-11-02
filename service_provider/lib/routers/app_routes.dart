import 'package:flutter/material.dart';
import '../pages/login_page.dart';
import '../pages/signup_page.dart';
import '../pages/home_page.dart';
import '../pages/requests.dart';
import '../pages/my_jobs.dart';
import '../pages/kyc/kyc_intro_page.dart';
import '../pages/kyc/personal_details_page.dart';
import '../pages/kyc/identity_documents_page.dart';
import '../pages/kyc/address_details_page.dart';
import '../pages/kyc/service_skills_page.dart';
import '../pages/kyc/bank_details_page.dart';
import '../pages/kyc/kyc_review_page.dart';
import '../pages/kyc/kyc_status_page.dart';
import '../pages/kyc/verified_profile_page.dart';

import '../pages/availability_settings_page.dart';
import '../pages/job_details_page.dart';
import '../pages/submit_quotation_page.dart';
import '../pages/warranty_generator_page.dart';
import '../pages/profile/my_services_page.dart';
import '../pages/profile/my_personal_details_page.dart';
import '../pages/profile/change_password_page.dart';
import '../pages/welcome_page.dart';
import '../models/customer_order.dart';

class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String requests = '/requests';
  static const String myJobs = '/my-jobs';
  static const String availability = '/availability';
  static const String jobDetails = '/job-details';
  static const String submitQuotation = '/submit-quotation';
  static const String warrantyGenerator = '/warranty-generator';
  static const String myServices = '/my-services';
  static const String myPersonalDetails = '/my-personal-details';
  static const String changePassword = '/change-password';

  // KYC Routes
  static const String kycIntro = '/kyc/intro';
  static const String kycPersonal = '/kyc/step1-personal';
  static const String kycDocuments = '/kyc/step2-documents';
  static const String kycAddress = '/kyc/step3-address';
  static const String kycSkills = '/kyc/step4-skills';
  static const String kycBank = '/kyc/step5-bank';
  static const String kycReview = '/kyc/step6-review';
  static const String kycStatus = '/kyc/status';
  static const String kycProfile = '/kyc/profile';

  // Set to welcome page so it displays upon opening the application
  static const String initialRoute = welcome;

  static Map<String, WidgetBuilder> get routes => {
        welcome: (context) => const WelcomePage(),
        login: (context) => const LoginPage(),
        signup: (context) => const SignupPage(),
        home: (context) => const HomePage(),
        requests: (context) => const RequestsPage(showAppBar: true),
        myJobs: (context) => const MyJobsPage(showAppBar: true),
        availability: (context) => const AvailabilitySettingsPage(),
        kycIntro: (context) => const KycIntroPage(),
        kycPersonal: (context) => const PersonalDetailsPage(),
        kycDocuments: (context) => const IdentityDocumentsPage(),
        kycAddress: (context) => const AddressDetailsPage(),
        kycSkills: (context) => const ServiceSkillsPage(),
        kycBank: (context) => const BankDetailsPage(),
        kycReview: (context) => const KycReviewPage(),
        kycStatus: (context) => const KycStatusPage(),
        kycProfile: (context) => const VerifiedProfilePage(),
        myServices: (context) => const MyServicesPage(),
        myPersonalDetails: (context) => const MyPersonalDetailsPage(),
        changePassword: (context) => const ChangePasswordPage(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case welcome:
        return MaterialPageRoute(builder: (_) => const WelcomePage());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case signup:
        return MaterialPageRoute(builder: (_) => const SignupPage());
      case home:
        return MaterialPageRoute(builder: (_) => const HomePage());
      case requests:
        return MaterialPageRoute(builder: (_) => const RequestsPage(showAppBar: true));
      case myJobs:
        return MaterialPageRoute(builder: (_) => const MyJobsPage(showAppBar: true));
      case availability:
        return MaterialPageRoute(builder: (_) => const AvailabilitySettingsPage());
      case jobDetails:
        if (settings.arguments is CustomerOrder) {
          return MaterialPageRoute(
            builder: (_) => JobDetailsPage(order: settings.arguments as CustomerOrder),
          );
        }
        return MaterialPageRoute(builder: (_) => const HomePage());
      case submitQuotation:
        if (settings.arguments is CustomerOrder) {
          return MaterialPageRoute(
            builder: (_) => SubmitQuotationPage(order: settings.arguments as CustomerOrder),
          );
        }
        return MaterialPageRoute(builder: (_) => const HomePage());
      case warrantyGenerator:
        if (settings.arguments is CustomerOrder) {
          return MaterialPageRoute(
            builder: (_) => WarrantyGeneratorPage(order: settings.arguments as CustomerOrder),
          );
        }
        return MaterialPageRoute(builder: (_) => const HomePage());
      case kycIntro:
        return MaterialPageRoute(builder: (_) => const KycIntroPage());
      case kycPersonal:
        return MaterialPageRoute(builder: (_) => const PersonalDetailsPage());
      case kycDocuments:
        return MaterialPageRoute(builder: (_) => const IdentityDocumentsPage());
      case kycAddress:
        return MaterialPageRoute(builder: (_) => const AddressDetailsPage());
      case kycSkills:
        return MaterialPageRoute(builder: (_) => const ServiceSkillsPage());
      case kycBank:
        return MaterialPageRoute(builder: (_) => const BankDetailsPage());
      case kycReview:
        return MaterialPageRoute(builder: (_) => const KycReviewPage());
      case kycStatus:
        return MaterialPageRoute(builder: (_) => const KycStatusPage());
      case kycProfile:
        return MaterialPageRoute(builder: (_) => const VerifiedProfilePage());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
