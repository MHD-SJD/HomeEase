import 'package:flutter/foundation.dart';

/// Central API Configuration for the Service Provider App.
class ApiConfig {
  /// Strict live PostgreSQL Backend mode by default (`false`).
  static const bool frontendDemoMode = bool.fromEnvironment(
    'FRONTEND_DEMO_MODE',
    defaultValue: false,
  );

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _productionBaseUrl =
      'https://homeease-production-95bf7e91.up.railway.app/api/v1';

  /// Base URL of the backend REST API.
  /// Defaults to the live Railway production backend so APKs work on any phone
  /// out of the box (override anytime with --dart-define=API_BASE_URL=...).
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (kDebugMode && (kIsWeb || defaultTargetPlatform == TargetPlatform.windows)) {
      return 'http://localhost:8000/api/v1';
    }
    return _productionBaseUrl;
  }

  /// Request timeout duration (handles mobile data & Railway cold starts).
  static const Duration timeout = Duration(seconds: 35);

  /// Strict live API responses from PostgreSQL (`false`).
  static bool enableMockFallback = false;

  // --- Auth Endpoints ---
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String changePassword = '/auth/change-password';

  // --- Provider Status & Dashboard Endpoints ---
  static const String providerProfile = '/provider/profile';
  static const String providerOnlineStatus = '/provider/online-status';
  static const String providerEarnings = '/provider/earnings';
  static const String providerServices = '/provider/services';
  static String providerServiceById(String id) => '/provider/services/$id';

  // --- Orders / Jobs Endpoints ---
  static const String orders = '/orders';
  static String orderById(String id) => '/orders/$id';
  static String acceptOrder(String id) => '/orders/$id/accept';
  static String declineOrder(String id) => '/orders/$id/decline';
  static String completeOrder(String id) => '/orders/$id/complete';
  static String submitQuotation(String id) => '/orders/$id/quotation';
  static String generateWarranty(String id) => '/orders/$id/warranty';

  // --- KYC Endpoints ---
  static const String kycProfile = '/kyc';
  static const String kycSaveDraft = '/kyc/draft';
  static const String kycSubmit = '/kyc/submit';
  static const String kycUploadDocument = '/kyc/documents/upload';
}
