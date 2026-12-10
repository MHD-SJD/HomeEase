import 'dart:convert';
import 'dart:typed_data';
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
  String avatarPath;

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
    this.avatarPath  = '',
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
    String? avatarPath,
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
      avatarPath: avatarPath ?? this.avatarPath,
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
  UserService._() {
    syncProfileFromDb();
  }

  final Map<String, RegisteredAccount> _accounts = {};
  UserProfile _profile = UserProfile();

  /// Syncs the active customer's profile strictly from PostgreSQL (`/auth/me` & `/profiles/me`)
  Future<void> syncProfileFromDb() async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) return;
    try {
      final meRes = await ApiClient.instance.get('/auth/me');
      final profileRes = await ApiClient.instance.get('/profiles/me');
      if (meRes.isSuccess && meRes.data is Map) {
        final u = meRes.data as Map;
        final firstName = u['first_name']?.toString() ?? '';
        final lastName = u['last_name']?.toString() ?? '';
        final p = (profileRes.isSuccess && profileRes.data is Map)
            ? profileRes.data as Map
            : <String, dynamic>{};
        final pAvatar = p['avatar_url']?.toString().trim() ?? '';
        final uAvatar = u['avatar_url']?.toString().trim() ?? '';
        final rawBio = p['bio']?.toString().trim() ?? '';
        final isDefaultBio = rawBio.toLowerCase() == 'customer looking for trusted home services.';
        final resolvedFullAddress = (p['full_address']?.toString().trim().isNotEmpty == true)
            ? p['full_address'].toString().trim()
            : (isDefaultBio ? '' : rawBio);
        _profile = UserProfile(
          id: u['id']?.toString() ?? '',
          fullName: '$firstName $lastName'.trim(),
          email: u['email']?.toString() ?? '',
          phone: u['phone']?.toString() ?? '',
          streetNo: p['street_no']?.toString() ?? '',
          city: p['city']?.toString().trim() ?? '',
          hometown: p['hometown']?.toString().trim() ?? '',
          fullAddress: resolvedFullAddress,
          avatarPath: resolveAvatarUrl(pAvatar.isNotEmpty ? pAvatar : uAvatar),
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  UserProfile get profile => _profile;
  bool get hasProfile => _profile.email.isNotEmpty;
  bool get hasRegisteredUsers => _accounts.isNotEmpty || ApiClient.instance.isAuthenticated;

  /// Register a new account with profile data and password
  Future<String?> registerAccount({
    required String fullName,
    required String email,
    required String phone,
    String age = "",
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
          'phone': phone.trim().isNotEmpty ? phone.trim() : null,
          'account_type': 'customer',
          'street_no': streetNo.trim().isNotEmpty ? streetNo.trim() : null,
          'city': city.trim().isNotEmpty ? city.trim() : (hometown.trim().isNotEmpty ? hometown.trim() : null),
          'hometown': hometown.trim().isNotEmpty ? hometown.trim() : null,
          'full_address': fullAddress.trim().isNotEmpty ? fullAddress.trim() : null,
        },
        authenticated: false,
      );

      if (response.isSuccess && response.data is Map) {
        final data = response.data as Map;
        final bool requiresApproval = data['requires_approval'] == true || data['approval_status'] == 'pending';
        final message = data['message']?.toString();

        if (requiresApproval) {
          return 'PENDING_APPROVAL:${message ?? "Your registration was submitted and is pending Admin approval. You can log in once approved."}';
        }

        final accessToken = data['access_token']?.toString() ?? '';
        final refreshToken = data['refresh_token']?.toString() ?? '';
        final userId = data['user']?['id']?.toString() ?? '';

        if (accessToken.isNotEmpty) {
          await ApiClient.instance.setTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );

          // Update customer profile on backend with all registered location details
          await ApiClient.instance.put(
            '/profiles/me',
            body: {
              'profile_type': 'customer',
              'street_no': streetNo.trim().isNotEmpty ? streetNo.trim() : null,
              'city': city.trim().isNotEmpty ? city.trim() : (hometown.trim().isNotEmpty ? hometown.trim() : null),
              'hometown': hometown.trim().isNotEmpty ? hometown.trim() : null,
              'full_address': fullAddress.trim().isNotEmpty ? fullAddress.trim() : null,
              'service_area': city.trim().isNotEmpty ? city.trim() : hometown.trim(),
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
    String age = "",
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

        String meAvatar = '';
        if (meRes.isSuccess && meRes.data is Map) {
          final userMap = meRes.data as Map;
          userId = userMap['id']?.toString() ?? '';
          final first = userMap['first_name']?.toString() ?? '';
          final last = userMap['last_name']?.toString() ?? '';
          if (first.isNotEmpty) name = '$first $last'.trim();
          phone = userMap['phone']?.toString() ?? '';
          meAvatar = userMap['avatar_url']?.toString().trim() ?? '';
        }

        // Fetch profile details
        String city = '';
        String fullAddress = '';
        String streetNo = '';
        String hometown = '';
        String profAvatar = '';
        final profileRes = await ApiClient.instance.get('/profiles/me');
        if (profileRes.isSuccess && profileRes.data is Map) {
          final pMap = profileRes.data as Map;
          city = pMap['city']?.toString().trim() ?? pMap['service_area']?.toString().trim() ?? '';
          final rawBio = pMap['bio']?.toString().trim() ?? '';
          final isDefaultBio = rawBio.toLowerCase() == 'customer looking for trusted home services.';
          fullAddress = (pMap['full_address']?.toString().trim().isNotEmpty == true)
              ? pMap['full_address'].toString().trim()
              : (isDefaultBio ? '' : rawBio);
          streetNo = pMap['street_no']?.toString().trim() ?? '';
          hometown = pMap['hometown']?.toString().trim() ?? '';
          profAvatar = pMap['avatar_url']?.toString().trim() ?? '';
        }

        _profile = UserProfile(
          id: userId,
          fullName: name,
          email: cleanEmail,
          phone: phone,
          streetNo: streetNo,
          city: city,
          hometown: hometown,
          fullAddress: fullAddress,
          avatarPath: resolveAvatarUrl(profAvatar.isNotEmpty ? profAvatar : meAvatar),
        );

        _accounts[cleanEmail] = RegisteredAccount(
          email: cleanEmail,
          password: password,
          profile: _profile,
        );

        notifyListeners();
        return null;
      } else if (response.statusCode == 403) {
        return response.errorMessage ?? 'Your registration is currently pending Administrator approval. You will receive access once approved.';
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

  /// Converts a relative `/api/v1/...` avatar path from the backend into a full HTTP URL.
  String resolveAvatarUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      final baseUri = Uri.parse(ApiClient.instance.baseUrl);
      return '${baseUri.scheme}://${baseUri.authority}$trimmed';
    }
    return '';
  }

  /// Upload compressed profile photo bytes to PostgreSQL (`POST /profiles/me/avatar`)
  /// Returns `null` on success, or an error message if upload fails.
  Future<String?> uploadAvatarBytes(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) {
      return 'Please sign in to upload your profile picture.';
    }
    if (bytes.isEmpty) {
      return 'Selected image is empty.';
    }
    if (bytes.length > 5 * 1024 * 1024) {
      return 'Profile picture is too large (max 5 MB). Please choose a smaller photo.';
    }

    try {
      final res = await ApiClient.instance.post(
        '/profiles/me/avatar',
        body: {
          'image_base64': base64Encode(bytes),
          'mime_type': mimeType,
        },
      );
      if (!res.isSuccess || res.data is! Map) {
        return res.errorMessage ?? 'Could not upload profile photo.';
      }
      final rawUrl =
          (res.data['avatar_url'] ?? res.data['avatarUrl'] ?? '').toString();
      final resolved = resolveAvatarUrl(rawUrl);
      if (resolved.isNotEmpty) {
        _profile = _profile.copyWith(avatarPath: resolved);
        notifyListeners();
      }
      return null;
    } catch (e) {
      debugPrint('[UserService] Error uploading avatar: $e');
      return 'Network error while uploading profile photo.';
    }
  }

  /// Update user profile avatar URL/path locally (prefer [uploadAvatarBytes] for persistence)
  Future<void> updateAvatar(String path) async {
    _profile = _profile.copyWith(avatarPath: resolveAvatarUrl(path));
    notifyListeners();
  }

  Future<bool> updateProfile(UserProfile newProfile) async {
    _profile = newProfile;
    notifyListeners();

    try {
      if (ApiClient.instance.isAuthenticated) {
        await ApiClient.instance.put(
          '/profiles/me',
          body: {
            'profile_type': 'customer',
            'first_name': newProfile.fullName.split(' ').first,
            'last_name': newProfile.fullName.split(' ').length > 1 ? newProfile.fullName.split(' ').sublist(1).join(' ') : 'Customer',
            'phone': newProfile.phone,
            'street_no': newProfile.streetNo,
            'city': newProfile.city,
            'hometown': newProfile.hometown,
            'full_address': newProfile.fullAddress,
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

  /// Authenticate or register customer via Google, Facebook, or Apple
  Future<String?> socialLogin({
    required String provider,
    required String email,
    required String fullName,
    String? avatarUrl,
    String? socialId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    String cleanName = fullName.trim();
    if (cleanName.isEmpty) {
      final prefix = cleanEmail.split('@').first;
      cleanName = prefix.isNotEmpty ? (prefix[0].toUpperCase() + prefix.substring(1)) : 'Customer';
    }

    try {
      final response = await ApiClient.instance.post(
        '/auth/social-login',
        body: {
          'provider': provider,
          'email': cleanEmail,
          'fullName': cleanName,
          'role': 'customer',
          'avatarUrl': avatarUrl,
          'socialId': socialId,
        },
        authenticated: false,
      );

      if (response.isSuccess && response.data is Map) {
        final data = response.data as Map;
        final accessToken = data['access_token']?.toString() ?? '';
        final refreshToken = data['refresh_token']?.toString() ?? '';
        final userId = data['user']?['id']?.toString() ?? '';
        final returnedName = data['user']?['fullName']?.toString() ?? cleanName;
        final phone = data['user']?['phone']?.toString() ?? '';
        final avatar = data['user']?['avatar_url']?.toString() ?? avatarUrl ?? '';

        if (accessToken.isNotEmpty) {
          await ApiClient.instance.setTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );
        }

        final profile = UserProfile(
          id: userId,
          fullName: returnedName,
          email: cleanEmail,
          phone: phone,
          avatarPath: avatar,
        );

        _accounts[cleanEmail] = RegisteredAccount(
          email: cleanEmail,
          password: 'social-auth',
          profile: profile,
        );
        _profile = profile;
        notifyListeners();
        return null;
      } else if (response.errorMessage != null && !response.errorMessage!.contains('Connection error')) {
        return response.errorMessage;
      }
    } catch (e) {
      debugPrint('[UserService] Social authentication error: ');
    }

    // Offline / Mock fallback
    final fallbackProfile = UserProfile(
      fullName: cleanName,
      email: cleanEmail,
      phone: '+94 77 123 4567',
      avatarPath: avatarUrl ?? '',
    );
    _accounts[cleanEmail] = RegisteredAccount(
      email: cleanEmail,
      password: 'social-auth',
      profile: fallbackProfile,
    );
    _profile = fallbackProfile;
    notifyListeners();
    return null;
  }

  /// Sets session from real OAuth response
  Future<void> setSessionFromOAuth({
    required String token,
    required String email,
    required String fullName,
    String? phone,
    String? avatarUrl,
    String? refreshToken,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = fullName.trim().isNotEmpty ? fullName.trim() : 'Customer';
    await ApiClient.instance.setTokens(
      accessToken: token,
      refreshToken: refreshToken ?? '',
    );

    final profile = UserProfile(
      fullName: cleanName,
      email: cleanEmail,
      phone: phone ?? '',
      avatarPath: avatarUrl ?? '',
    );

    _accounts[cleanEmail] = RegisteredAccount(
      email: cleanEmail,
      password: 'oauth-session',
      profile: profile,
    );
    _profile = profile;
    notifyListeners();
  }

  /// Clear current active session on logout
  Future<void> clearProfile() async {
    await ApiClient.instance.clearTokens();
    _profile = UserProfile();
    notifyListeners();
  }
}
