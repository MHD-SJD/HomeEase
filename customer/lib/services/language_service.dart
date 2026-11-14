import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../localization/app_translations.dart';

enum AppLanguage {
  english('en', 'English', '🇬🇧'),
  sinhala('si', 'සිංහල', '🇱🇰'),
  tamil('ta', 'தமிழ்', '🇱🇰');

  final String code;
  final String label;
  final String flag;

  const AppLanguage(this.code, this.label, this.flag);

  static AppLanguage fromCode(String code) {
    switch (code) {
      case 'si':
        return AppLanguage.sinhala;
      case 'ta':
        return AppLanguage.tamil;
      case 'en':
      default:
        return AppLanguage.english;
    }
  }
}

class LanguageService extends ChangeNotifier {
  static final LanguageService _instance = LanguageService._internal();
  factory LanguageService() => _instance;
  static LanguageService get instance => _instance;

  LanguageService._internal();

  static const String _prefKey = 'app_language_code';
  AppLanguage _currentLanguage = AppLanguage.english;
  AppLanguage get currentLanguage => _currentLanguage;
  String get currentCode => _currentLanguage.code;

  final Map<String, Map<String, String>> _translations = {
    'en': enTranslations,
    'si': siTranslations,
    'ta': taTranslations,
  };

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_prefKey);
      if (code != null) {
        _currentLanguage = AppLanguage.fromCode(code);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[LanguageService] Error loading language: $e');
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKey, language.code);
      } catch (e) {
        debugPrint('[LanguageService] Error saving language: $e');
      }
    }
  }

  void setLanguageByCode(String code) {
    setLanguage(AppLanguage.fromCode(code));
  }

  String translate(String textOrKey) {
    if (_currentLanguage == AppLanguage.english) {
      return _translations['en']?[textOrKey] ?? textOrKey;
    }
    final langCode = _currentLanguage.code;
    final direct = _translations[langCode]?[textOrKey];
    if (direct != null) return direct;

    final trimmed = _translations[langCode]?[textOrKey.trim()];
    if (trimmed != null) return trimmed;

    return textOrKey;
  }

  static String tr(String key) => instance.translate(key);
}

extension TranslationExtension on String {
  String get tr => LanguageService.instance.translate(this);
}
