import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'kyc_service.dart';
import 'order_service.dart';
import 'service_post_service.dart';
import 'wallet_service.dart';

/// Authentication Service handling Provider Login, Registration, and Session Token via REST API.
class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ApiClient _apiClient = ApiClient();

  bool _isLoading = false;
  String? _errorMessage;
  String? _providerId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get providerId => _providerId;
  bool get isAuthenticated => _apiClient.isAuthenticated;

  /// Authenticate provider via `POST /api/auth/login`
  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConfig.login,
        body: {
          'email': email.trim(),
          'password': password,
          'rememberMe': rememberMe,
        },
      );

      if (response is Map<String, dynamic>) {
        final token = (response['token'] ??
                response['accessToken'] ??
                response['access_token'] ??
                response['data']?['token'])
            ?.toString();
        if (token != null && token.isNotEmpty) {
          _apiClient.setAuthToken(token);
        }

        final user = response['user'] ?? response['provider'] ?? response['data'];
        if (user is Map<String, dynamic>) {
          _providerId = (user['id'] ?? user['_id'])?.toString();
          final kyc = KycService();
          kyc.updatePersonal(
            kyc.data.personal.copyWith(
              fullName: user['fullName']?.toString() ?? user['name']?.toString(),
              email: user['email']?.toString() ?? email.trim(),
              contactNumber: user['phone']?.toString() ??
                  user['contactNumber']?.toString(),
            ),
          );
        }
      }

      await Future.wait([
        KycService().fetchKycProfile(),
        WalletService.instance.fetchWallet(),
        OrderService().fetchOrders(),
        ServicePostService().fetchInquiries(),
      ]).catchError((_) => <Object?>[]);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is ApiException && e.statusCode == 403) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      if (ApiConfig.enableMockFallback) {
        // Fallback during frontend development when backend server is offline
        await Future.delayed(const Duration(milliseconds: 700));
        _apiClient.setAuthToken('mock-jwt-token-${DateTime.now().millisecondsSinceEpoch}');
        _providerId = 'PROV-1001';
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = e is ApiException ? e.message : 'Unable to connect to server.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register new service provider via `POST /api/auth/register`
  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConfig.register,
        body: {
          'fullName': fullName.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'password': password,
          'role': 'service_provider',
        },
      );

      if (response is Map<String, dynamic>) {
        final token = (response['token'] ??
                response['accessToken'] ??
                response['access_token'] ??
                response['data']?['token'])
            ?.toString();
        if (token != null && token.isNotEmpty) {
          _apiClient.setAuthToken(token);
        }
        final user = response['user'] ?? response['provider'] ?? response['data'];
        if (user is Map<String, dynamic>) {
          _providerId = (user['id'] ?? user['_id'])?.toString();
        }
      }

      // Sync with KYC personal details
      final kyc = KycService();
      kyc.updatePersonal(
        kyc.data.personal.copyWith(
          fullName: fullName.trim(),
          email: email.trim(),
          contactNumber: phone.trim(),
        ),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is ApiException && e.statusCode == 403) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      if (ApiConfig.enableMockFallback) {
        await Future.delayed(const Duration(milliseconds: 700));
        _apiClient.setAuthToken('mock-jwt-token-${DateTime.now().millisecondsSinceEpoch}');
        _providerId = 'PROV-${DateTime.now().millisecondsSinceEpoch}';

        final kyc = KycService();
        kyc.updatePersonal(
          kyc.data.personal.copyWith(
            fullName: fullName.trim(),
            email: email.trim(),
            contactNumber: phone.trim(),
          ),
        );

        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = e is ApiException ? e.message : 'Registration failed.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Request password reset via `POST /api/auth/forgot-password`
  Future<bool> forgotPassword(String email) async {
    try {
      await _apiClient.post(
        ApiConfig.forgotPassword,
        body: {'email': email.trim()},
      );
      return true;
    } catch (_) {
      return ApiConfig.enableMockFallback;
    }
  }

  /// Change current password via `POST /api/auth/change-password`
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.changePassword,
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is ApiException && e.statusCode == 403) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      if (ApiConfig.enableMockFallback) {
        await Future.delayed(const Duration(milliseconds: 700));
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _errorMessage = e is ApiException ? e.message : 'Failed to update password.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Sign out and clear session token via `POST /api/auth/logout`
  /// Sets provider session directly from OAuth 2.0 authentication result
  void setSessionFromOAuth({
    required String token,
    required String email,
    required String fullName,
    String? phone,
    String? providerId,
  }) {
    if (token.isNotEmpty) {
      _apiClient.setAuthToken(token);
    }
    _providerId = providerId ?? 'PROV-${DateTime.now().millisecondsSinceEpoch}';
    final kyc = KycService();
    kyc.updatePersonal(
      kyc.data.personal.copyWith(
        fullName: fullName.trim(),
        email: email.trim(),
        contactNumber: phone,
      ),
    );
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (_apiClient.isAuthenticated) {
        await _apiClient.post(ApiConfig.logout);
      }
    } catch (_) {
      // Ignore network errors on logout
    } finally {
      _apiClient.clearAuthToken();
      _providerId = null;
      notifyListeners();
    }
  }
}

