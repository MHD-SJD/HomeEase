/// Central Application Form Validators
/// Provides standardized validation rules across the CareConnect app.
class AppValidators {
  AppValidators._();

  // ─────────────────────────────────────────────────────────────────────────
  //  Phone Number Validation (Max 10 digits, numeric)
  // ─────────────────────────────────────────────────────────────────────────
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }

    final trimmed = value.trim();
    // Extract only digit characters
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.isEmpty) {
      return 'Phone number must contain numbers';
    }

    // Maximum 10 numbers check (or 11 with country code 94)
    if (digitsOnly.length > 10 && !digitsOnly.startsWith('94')) {
      return 'Phone number cannot exceed 10 digits';
    }

    // Standard Sri Lankan 10 digit or 9 digit local format
    if (digitsOnly.length < 9) {
      return 'Phone number must have at least 9 or 10 digits';
    }

    if (digitsOnly.length > 10 && digitsOnly.startsWith('94') && digitsOnly.length != 11) {
      return 'International phone number must be 11 digits (e.g. 94771234567)';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Email Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }

    final trimmed = value.trim();
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
    );

    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address (e.g. name@example.com)';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Password Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }

    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }

    if (value.length > 32) {
      return 'Password cannot exceed 32 characters';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Confirm Password Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateConfirmPassword(String? value, String originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != originalPassword) {
      return 'Passwords do not match';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Full Name Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters';
    }

    if (trimmed.length > 50) {
      return 'Full name cannot exceed 50 characters';
    }

    final nameRegex = RegExp(r"^[a-zA-Z\s\.\'-]+$");
    if (!nameRegex.hasMatch(trimmed)) {
      return 'Full name can only contain letters and spaces';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Age Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateAge(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your age';
    }

    final trimmed = value.trim();
    final age = int.tryParse(trimmed);

    if (age == null) {
      return 'Please enter a valid numeric age';
    }

    if (age < 18) {
      return 'You must be at least 18 years old to register';
    }

    if (age > 100) {
      return 'Please enter a valid age under 100';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  City Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateCity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your city';
    }

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return 'City name must be at least 2 characters';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Hometown Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateHometown(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your home town';
    }

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return 'Home town must be at least 2 characters';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Full Address Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateFullAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full address';
    }

    final trimmed = value.trim();
    if (trimmed.length < 5) {
      return 'Full address must be at least 5 characters';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  6-Digit PIN Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validatePin(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a 6-digit PIN';
    }

    final trimmed = value.trim();
    if (trimmed.length != 6 || int.tryParse(trimmed) == null) {
      return 'PIN must be exactly 6 numeric digits';
    }

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Generic Required Field Validation
  // ─────────────────────────────────────────────────────────────────────────
  static String? validateRequired(
    String? value,
    String fieldName, {
    int minLength = 1,
    int maxLength = 255,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }

    final trimmed = value.trim();
    if (trimmed.length < minLength) {
      return '$fieldName must be at least $minLength characters';
    }

    if (trimmed.length > maxLength) {
      return '$fieldName cannot exceed $maxLength characters';
    }

    return null;
  }
}
