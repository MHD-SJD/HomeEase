import 'package:flutter/material.dart';

/// Central singleton service managing App Lock state and 6-digit PIN
class AppLockService extends ChangeNotifier {
  static final AppLockService instance = AppLockService._();
  AppLockService._();

  bool _isLockEnabled = false;
  String _pin = '';
  bool _isSessionUnlocked = false;

  bool get isLockEnabled => _isLockEnabled;
  String get pin => _pin;
  bool get isSessionUnlocked => _isSessionUnlocked;

  /// Check whether app lock is active and currently locked
  bool get shouldLock => _isLockEnabled && !_isSessionUnlocked;

  /// Enable App Lock with a 6-digit PIN
  void enableLock(String newPin) {
    if (newPin.length == 6) {
      _pin = newPin;
      _isLockEnabled = true;
      _isSessionUnlocked = true;
      notifyListeners();
    }
  }

  /// Disable App Lock
  void disableLock() {
    _isLockEnabled = false;
    _pin = '';
    _isSessionUnlocked = false;
    notifyListeners();
  }

  /// Verify entered PIN
  bool verifyPin(String inputPin) {
    return _pin.isNotEmpty && inputPin == _pin;
  }

  /// Mark session unlocked
  void unlockSession() {
    _isSessionUnlocked = true;
    notifyListeners();
  }

  /// Re-lock session on app background or fresh launch
  void lockSession() {
    _isSessionUnlocked = false;
    notifyListeners();
  }
}
