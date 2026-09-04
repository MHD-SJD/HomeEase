import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  UserProfile — holds the registered user's personal details
// ─────────────────────────────────────────────────────────────────────────────
class UserProfile {
  String fullName;
  String email;
  String phone;
  String age;
  String streetNo;
  String city;
  String hometown;
  String fullAddress;

  UserProfile({
    this.fullName    = '',
    this.email       = '',
    this.phone       = '',
    this.age         = '',
    this.streetNo    = '',
    this.city        = '',
    this.hometown    = '',
    this.fullAddress = '',
  });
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

  // Stores all registered accounts keyed by lowercase email
  final Map<String, RegisteredAccount> _accounts = {};

  UserProfile _profile = UserProfile();

  UserProfile get profile => _profile;

  bool get hasProfile => _profile.email.isNotEmpty;

  bool get hasRegisteredUsers => _accounts.isNotEmpty;

  /// Register a new account with profile data and password
  void registerAccount({
    required String fullName,
    required String email,
    required String phone,
    required String age,
    required String streetNo,
    required String city,
    required String hometown,
    required String fullAddress,
    required String password,
  }) {
    final newProfile = UserProfile(
      fullName    : fullName.trim(),
      email       : email.trim(),
      phone       : phone.trim(),
      age         : age.trim(),
      streetNo    : streetNo.trim(),
      city        : city.trim(),
      hometown    : hometown.trim(),
      fullAddress : fullAddress.trim(),
    );

    final account = RegisteredAccount(
      email: email.trim().toLowerCase(),
      password: password,
      profile: newProfile,
    );

    _accounts[email.trim().toLowerCase()] = account;
    _profile = newProfile;
    notifyListeners();
  }

  /// Backward compatible saveRegistration
  void saveRegistration({
    required String fullName,
    required String email,
    required String phone,
    required String age,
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

  /// Validates login credentials against registered accounts.
  /// Returns null if credentials are valid, or an error message string if invalid.
  String? validateLogin({
    required String email,
    required String password,
  }) {
    final cleanEmail = email.trim().toLowerCase();

    if (_accounts.isEmpty) {
      return 'No registered accounts found. Please sign up first to create an account.';
    }

    final account = _accounts[cleanEmail];
    if (account == null) {
      return 'No account found for "$email". Please sign up first.';
    }

    if (account.password != password) {
      return 'Incorrect password. Please enter the password used when registering.';
    }

    // Successful login: load user's profile
    _profile = account.profile;
    notifyListeners();
    return null;
  }

  /// Clear current active session on logout
  void clearProfile() {
    _profile = UserProfile();
    notifyListeners();
  }
}
