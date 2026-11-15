/// Central API Configuration for the Service Provider App.
/// Change [baseUrl] to your backend server address when connecting to the live API.
class ApiConfig {
  /// Base URL of the backend REST API.
  /// - Android Emulator: 'http://10.0.2.2:8000/api'
  /// - iOS Simulator / Web / Desktop: 'http://localhost:8000/api'
  /// - Production: 'https://your-domain.com/api'
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );

  /// Request timeout duration.
  static const Duration timeout = Duration(seconds: 15);

  /// Keep `true` while developing frontend without the backend server running.
  /// When `true`, if an HTTP request fails because the backend server is offline,
  /// the services gracefully fall back to local mock data so UI testing continues smoothly.
  /// Set to `false` to enforce strict live API responses only.
  static bool enableMockFallback = true;

  // --- Auth Endpoints ---
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String socialLogin = '/auth/social-login';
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

