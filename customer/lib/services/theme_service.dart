import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode {
  system('system', 'System Default', Icons.brightness_auto_rounded),
  light('light', 'Light Mode', Icons.light_mode_rounded),
  dark('dark', 'Dark Mode', Icons.dark_mode_rounded);

  final String code;
  final String label;
  final IconData icon;

  const AppThemeMode(this.code, this.label, this.icon);

  static AppThemeMode fromCode(String code) {
    switch (code) {
      case 'light':
        return AppThemeMode.light;
      case 'dark':
        return AppThemeMode.dark;
      case 'system':
      default:
        return AppThemeMode.system;
    }
  }

  ThemeMode get flutterThemeMode {
    switch (this) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}

class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  static ThemeService get instance => _instance;

  ThemeService._internal();

  static const String _prefKey = 'app_appearance_mode';
  AppThemeMode _currentTheme = AppThemeMode.light;
  AppThemeMode get currentTheme => _currentTheme;
  ThemeMode get themeMode => _currentTheme.flutterThemeMode;

  bool get isDarkMode {
    if (_currentTheme == AppThemeMode.dark) return true;
    if (_currentTheme == AppThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  }

  // Dynamic Theme Colors getter based on current active theme
  Color get bg => isDarkMode ? const Color(0xFF0A1F1B) : const Color(0xFFF4F7FB);
  Color get card => isDarkMode ? const Color(0xFF132F27) : Colors.white;
  Color get text => isDarkMode ? const Color(0xFFFFFFFF) : const Color(0xFF1A3C5E);
  Color get subtext => isDarkMode ? const Color(0xFF9ECEBE) : const Color(0xFF8FA3B1);
  Color get border => isDarkMode ? const Color(0xFF1C4438) : const Color(0xFFE2E8F0);
  Color get primaryGreen => const Color(0xFF2D6A4F);
  Color get navBg => isDarkMode ? const Color(0xFF0F261F) : const Color(0xFF1B3A2D);
  Color get serviceCardBg => isDarkMode ? const Color(0xFF132F27) : const Color(0xFFF4F7FB);

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_prefKey);
      if (code != null) {
        _currentTheme = AppThemeMode.fromCode(code);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[ThemeService] Error initializing theme: $e');
    }
  }

  Future<void> setThemeMode(AppThemeMode theme) async {
    if (_currentTheme != theme) {
      _currentTheme = theme;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKey, theme.code);
      } catch (e) {
        debugPrint('[ThemeService] Error saving theme: $e');
      }
    }
  }

  void toggleTheme() {
    if (isDarkMode) {
      setThemeMode(AppThemeMode.light);
    } else {
      setThemeMode(AppThemeMode.dark);
    }
  }

  void setThemeModeByCode(String code) {
    setThemeMode(AppThemeMode.fromCode(code));
  }
}

