import 'package:flutter/material.dart';
import 'api_client.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  UserProfile — holds the registered user's personal details
// ─────────────────────────────────────────────────────────────────────────────
class UserProfile {
  String id;
  String fullName;
  String email;
  String phone;
  String age;
  String streetNo;
  String city;
  String hometown;
  String fullAddress;

  UserProfile({
    this.id          = '',
    this.fullName    = '',
    this.email       = '',
    this.phone       = '',
    this.age         = '',
    this.streetNo    = '',
    this.city        = '',
    this.hometown    = '',
    this.fullAddress = '',
  });

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? age,
    String? streetNo,
    String? city,
    String? hometown,
    String? fullAddress,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      streetNo: streetNo ?? this.streetNo,
      city: city ?? this.city,
      hometown: hometown ?? this.hometown,
      fullAddress: fullAddress ?? this.fullAddress,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  RegisteredAccount — holds the credentials & profile of registered users
// ─────────────────────────────────────────────────────────────────────────────
class RegisteredAccount {
  final String email;
  final String password;
  final UserProfile profile;

  RegisteredAccount({
    required this.email,
    required this.password,
    required this.profile,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  UserService — Central Singleton Authentication & Profile State Manager
// ─────────────────────────────────────────────────────────────────────────────
class UserService extends ChangeNotifier {
  static final UserService instance = UserService._();
  UserService._();

  final Map<String, RegisteredAccount> _accounts = {};
  UserProfile _profile = UserProfile();

  UserProfile get profile => _profile;
  bool get hasProfile => _profile.email.isNotEmpty;
  bool get hasRegisteredUsers => _accounts.isNotEmpty || ApiClient.instance.isAuthenticated;

  /// Register a new account with profile data and password
  Future<String?> registerAccount({
    required String fullName,
    required String email,
    required String phone,
    String age = '',
    required String streetNo,
    required String city,
    required String hometown,
    required String fullAddress,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final parts = fullName.trim().split(' ');
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : 'User';

    // 1. Call Backend API
    try {
      final response = await ApiClient.instance.post(
        '/auth/register',
        body: {
          'email': cleanEmail,
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
          'full_name': fullName.trim(),
          'phone': phone.trim().isNotEmpty ? phone.trim() : null,
          'account_type': 'customer',
          'street_no': streetNo.trim().isNotEmpty ? streetNo.trim() : null,
          'city': city.trim().isNotEmpty ? city.trim() : 'Colombo',
          'hometown': hometown.trim().isNotEmpty ? hometown.trim() : null,
          'full_address': fullAddress.trim().isNotEmpty ? fullAddress.trim() : null,
        },
        authenticated: false,
      );

      if (response.isSuccess && response.data is Map) {
        final data = response.data as Map;
        final accessToken = data['access_token']?.toString() ?? '';
        final refreshToken = data['refresh_token']?.toString() ?? '';
        final userId = data['user']?['id']?.toString() ?? '';

        if (accessToken.isNotEmpty) {
          await ApiClient.instance.setTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );

          // Update customer profile on backend with location details
          await ApiClient.instance.put(
            '/profiles/me',
            body: {
              'profile_type': 'customer',
              'service_area': city.trim().isNotEmpty ? city.trim() : 'Colombo',
              'city': city.trim().isNotEmpty ? city.trim() : 'Colombo',
              'street_no': streetNo.trim(),
              'hometown': hometown.trim(),
              'full_address': fullAddress.trim(),
              'bio': fullAddress.trim(),
            },
          );
        }

        final newProfile = UserProfile(
          id: userId,
          fullName: fullName.trim(),
          email: cleanEmail,
          phone: phone.trim(),
          age: age.trim(),
          streetNo: streetNo.trim(),
          city: city.trim(),
          hometown: hometown.trim(),
          fullAddress: fullAddress.trim(),
        );

        _accounts[cleanEmail] = RegisteredAccount(
          email: cleanEmail,
          password: password,
          profile: newProfile,
        );
        _profile = newProfile;
        notifyListeners();
        return null;
      } else if (response.statusCode == 409) {
        return 'An account with this email or phone is already registered. Please login.';
      } else if (response.errorMessage != null && !response.errorMessage!.contains('Connection error')) {
        return response.errorMessage;
      }
    } catch (e) {
      debugPrint('[UserService] API registration error: $e');
    }

    // Fallback: Local offline registration if server is unreachable
    final fallbackProfile = UserProfile(
      fullName: fullName.trim(),
      email: cleanEmail,
      phone: phone.trim(),
      age: age.trim(),
      streetNo: streetNo.trim(),
      city: city.trim(),
      hometown: hometown.trim(),
      fullAddress: fullAddress.trim(),
    );
    _accounts[cleanEmail] = RegisteredAccount(
      email: cleanEmail,
      password: password,
      profile: fallbackProfile,
    );
    _profile = fallbackProfile;
    notifyListeners();
    return null;
  }

  /// Backward compatible saveRegistration
  void saveRegistration({
    required String fullName,
    required String email,
    required String phone,
    String age = '',
    required String streetNo,
    required String city,
    required String hometown,
    required String fullAddress,
    String password = '',
  }) {
    registerAccount(
      fullName    : fullName,
      email       : email,
      phone       : phone,
      age         : age,
      streetNo    : streetNo,
      city        : city,
      hometown    : hometown,
      fullAddress : fullAddress,
      password    : password,
    );
  }

  /// Validates login credentials against backend API with local cache fallback
  Future<String?> validateLogin({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    // 1. Try Backend authentication
    try {
      final response = await ApiClient.instance.post(
        '/auth/login',
        body: {
          'email': cleanEmail,
          'password': password,
        },
        authenticated: false,
      );

      if (response.isSuccess && response.data is Map) {
        final data = response.data as Map;
        final accessToken = data['access_token']?.toString() ?? '';
        final refreshToken = data['refresh_token']?.toString() ?? '';

        await ApiClient.instance.setTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );

        // Fetch authenticated user details
        final meRes = await ApiClient.instance.get('/auth/me');
        String name = cleanEmail.split('@').first;
        String phone = '';
        String userId = '';

        if (meRes.isSuccess && meRes.data is Map) {
          final userMap = meRes.data as Map;
          userId = userMap['id']?.toString() ?? '';
          final first = userMap['first_name']?.toString() ?? '';
          final last = userMap['last_name']?.toString() ?? '';
          if (first.isNotEmpty) name = '$first $last'.trim();
          phone = userMap['phone']?.toString() ?? '';
        }

        // Fetch profile details
        String city = 'Colombo';
        String fullAddress = '';
        final profileRes = await ApiClient.instance.get('/profiles/me');
        if (profileRes.isSuccess && profileRes.data is Map) {
          final pMap = profileRes.data as Map;
          city = pMap['service_area']?.toString() ?? 'Colombo';
          fullAddress = pMap['bio']?.toString() ?? '';
        }

        _profile = UserProfile(
          id: userId,
          fullName: name,
          email: cleanEmail,
          phone: phone,
          city: city,
          fullAddress: fullAddress,
        );

        _accounts[cleanEmail] = RegisteredAccount(
          email: cleanEmail,
          password: password,
          profile: _profile,
        );

        notifyListeners();
        return null;
      } else if (response.statusCode == 401) {
        return 'Incorrect email or password. Please try again.';
      }
    } catch (e) {
      debugPrint('[UserService] API login error: $e');
    }

    // 2. Fallback to local accounts
    if (_accounts.containsKey(cleanEmail)) {
      final acc = _accounts[cleanEmail]!;
      if (acc.password == password) {
        _profile = acc.profile;
        notifyListeners();
        return null;
      }
      return 'Incorrect password. Please enter the password used when registering.';
    }

    return 'No account found for "$email". Please sign up first.';
  }

  /// Update user profile both locally and on backend
  Future<bool> updateProfile(UserProfile newProfile) async {
    _profile = newProfile;
    notifyListeners();

    try {
      if (ApiClient.instance.isAuthenticated) {
        await ApiClient.instance.put(
          '/profiles/me',
          body: {
            'profile_type': 'customer',
            'service_area': newProfile.city,
            'bio': newProfile.fullAddress,
          },
        );
      }
    } catch (e) {
      debugPrint('[UserService] Error syncing profile update: $e');
    }
    return true;
  }

  /// Clear current active session on logout
  Future<void> clearProfile() async {
    await ApiClient.instance.clearTokens();
    _profile = UserProfile();
    notifyListeners();
  }
}
