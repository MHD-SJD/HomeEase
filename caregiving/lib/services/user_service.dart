import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  UserProfile — holds the registered user data
// ─────────────────────────────────────────────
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

// ─────────────────────────────────────────────
//  UserService — singleton ChangeNotifier
// ─────────────────────────────────────────────
class UserService extends ChangeNotifier {
  static final UserService instance = UserService._();
  UserService._();

  UserProfile _profile = UserProfile();

  UserProfile get profile => _profile;

  bool get hasProfile => _profile.email.isNotEmpty;

  /// Called on successful registration — saves all form data
  void saveRegistration({
    required String fullName,
    required String email,
    required String phone,
    required String age,
    required String streetNo,
    required String city,
    required String hometown,
    required String fullAddress,
  }) {
    _profile = UserProfile(
      fullName    : fullName,
      email       : email,
      phone       : phone,
      age         : age,
      streetNo    : streetNo,
      city        : city,
      hometown    : hometown,
      fullAddress : fullAddress,
    );
    notifyListeners();
  }

  /// Clear on logout
  void clearProfile() {
    _profile = UserProfile();
    notifyListeners();
  }
}
