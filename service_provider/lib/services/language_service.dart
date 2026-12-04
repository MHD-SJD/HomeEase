import 'package:flutter/material.dart';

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

  AppLanguage _currentLanguage = AppLanguage.english;
  AppLanguage get currentLanguage => _currentLanguage;
  String get currentCode => _currentLanguage.code;

  void setLanguage(AppLanguage language) {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      notifyListeners();
    }
  }

  void setLanguageByCode(String code) {
    setLanguage(AppLanguage.fromCode(code));
  }

  String translate(String key) {
    final langCode = _currentLanguage.code;
    return _localizedValues[langCode]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  static String tr(String key) => instance.translate(key);

  static const Map<String, Map<String, String>> _localizedValues = {
    // 🇬🇧 English
    'en': {
      'app_name': 'HomeEase Partner',
      'language': 'Language',
      'select_language': 'Select App Language',
      'language_desc': 'Choose your preferred language for HomeEase Partner',
      'nav_home': 'Home',
      'nav_requests': 'Jobs',
      'nav_jobs': 'Jobs',
      'nav_services': 'Services',
      'nav_earnings': 'Earnings',
      'nav_profile': 'Profile',
      'provider_wallet': 'Provider Money Wallet',
      'active_deposit': 'Active Deposit',
      'wallet_balance': 'Wallet Balance',
      'top_up_wallet': 'Top-Up Wallet (Deposit Funds)',
      'wallet_desc': 'Deposit funds to keep your wallet active for customer bookings. A 10% platform fee is deducted upon quotation acceptance.',
      'available_payout': 'Available for Payout',
      'auto_payout': 'Weekly Auto-Payout',
      'lifetime_earned': 'Gross Lifetime Earned',
      'request_payout': 'Request Payout',
      'ez_cash': 'eZ Cash',
      'ez_cash_desc': 'Instant Dialog',
      'reload': 'Reload',
      'reload_desc': 'Carrier SIM',
      'bank_card': 'Bank Card',
      'bank_card_desc': 'Visa / MC',
      'bank_slip': 'Bank Slip',
      'bank_slip_desc': 'CEFT / Slip',
      'history_title': 'Wallet & Payment History',
      'filter_all': 'All Records',
      'filter_wallet': 'Wallet Top-Ups',
      'filter_jobs': 'Job Earnings',
      'filter_payouts': 'Payouts',
      'completed': 'Completed',
      'pending': 'Pending',
      'in_progress': 'In Progress',
      'apply_quote': 'Apply & Send Quotation',
      'quote_sent': 'Quotation Sent',
      'sign_out': 'Sign Out',
      'online': 'Online',
      'offline': 'Offline',
      'done': 'Done',
      'cancel': 'Cancel',
      'confirm': 'Confirm',
    },

    // 🇱🇰 Sinhala (සිංහල)
    'si': {
      'app_name': 'හෝම් ඊස් පාට්නර්',
      'language': 'භාෂාව',
      'select_language': 'යෙදුමේ භාෂාව තෝරන්න',
      'language_desc': 'HomeEase Partner සඳහා ඔබ කැමති භාෂාව තෝරන්න',
      'nav_home': 'මුල් පිටුව',
      'nav_requests': 'Jobs',
      'nav_jobs': 'Jobs',
      'nav_services': 'සේවාවන්',
      'nav_earnings': 'ආදායම',
      'nav_profile': 'පැතිකඩ',
      'provider_wallet': 'සේවාදායක මුදල් පසුම්බිය',
      'active_deposit': 'සක්‍රීය තැන්පතුව',
      'wallet_balance': 'පසුම්බි ශේෂය',
      'top_up_wallet': 'මුදල් තැන්පත් කරන්න (Top-Up)',
      'wallet_desc': 'පාරිභෝගික සේවාවන් ලබා ගැනීමට ඔබේ පසුම්බිය සක්‍රීයව තබා ගන්න. රැකියාවක් තහවුරු වූ පසු 10% ක සේවා ගාස්තුවක් මින් අය කෙරේ.',
      'available_payout': 'ලබාගත හැකි ආදායම',
      'auto_payout': 'සතිපතා ගෙවීම්',
      'lifetime_earned': 'මුළු උපයාගත් මුදල',
      'request_payout': 'මුදල් ලබාගැනීමට ඉල්ලන්න',
      'ez_cash': 'eZ Cash',
      'ez_cash_desc': 'ක්ෂණික Dialog',
      'reload': 'රීලෝඩ්',
      'reload_desc': 'මොබයිල් ශේෂය',
      'bank_card': 'බැංකු කාඩ්පත',
      'bank_card_desc': 'Visa / MC',
      'bank_slip': 'බැංකු පත්‍රිකාව',
      'bank_slip_desc': 'CEFT / Slip',
      'history_title': 'පසුම්බි සහ ගෙවීම් ඉතිහාසය',
      'filter_all': 'සියලු වාර්තා',
      'filter_wallet': 'මුදල් තැන්පතු (Top-Up)',
      'filter_jobs': 'සේවා ආදායම්',
      'filter_payouts': 'ලබාගත් මුදල්',
      'completed': 'සම්පූර්ණයි',
      'pending': 'තහවුරු වෙමින් පවතී',
      'in_progress': 'ක්‍රියාත්මක වෙමින් පවතී',
      'apply_quote': 'මිල ගණන් ඉදිරිපත් කරන්න',
      'quote_sent': 'මිල ගණන් යවන ලදි',
      'sign_out': 'ඉවත් වන්න',
      'online': 'ක්‍රියාකාරී',
      'offline': 'අක්‍රිය',
      'done': 'හරි',
      'cancel': 'අවලංගු කරන්න',
      'confirm': 'තහවුරු කරන්න',
    },

    // 🇱🇰 Tamil (தமிழ்)
    'ta': {
      'app_name': 'ஹோம் ஈஸ் பார்ட்னர்',
      'language': 'மொழி',
      'select_language': 'பயன்பாட்டு மொழியைத் தேர்ந்தெடுக்கவும்',
      'language_desc': 'HomeEase Partner பயன்பாட்டிற்கு உங்கள் விருப்பமான மொழியைத் தேர்ந்தெடுக்கவும்',
      'nav_home': 'முகப்பு',
      'nav_requests': 'Jobs',
      'nav_jobs': 'Jobs',
      'nav_services': 'சேவைகள்',
      'nav_earnings': 'வருவாய்',
      'nav_profile': 'சுயவிவரம்',
      'provider_wallet': 'வழங்குநர் பணப்பை',
      'active_deposit': 'செயலில் உள்ள வைப்பு',
      'wallet_balance': 'பணப்பை இருப்பு',
      'top_up_wallet': 'பணம் டெபாசிட் செய்க (Top-Up)',
      'wallet_desc': 'வாடிக்கையாளர் வேலைகளைப் பெற உங்கள் பணப்பையை செயலில் வைத்திருங்கள். வேலை உறுதியானதும் 10% கட்டணம் கழிக்கப்படும்.',
      'available_payout': 'பணம் எடுக்கக்கூடிய இருப்பு',
      'auto_payout': 'வாராந்திர செலுத்துதல்',
      'lifetime_earned': 'மொத்த வாழ்நாள் வருவாய்',
      'request_payout': 'பணம் கோருதல்',
      'ez_cash': 'ஈசி கேஷ்',
      'ez_cash_desc': 'உடனடி Dialog',
      'reload': 'ரீலோட்',
      'reload_desc': 'மொபைல் சிம்',
      'bank_card': 'வங்கி அட்டை',
      'bank_card_desc': 'Visa / MC',
      'bank_slip': 'வங்கி சீட்டு',
      'bank_slip_desc': 'CEFT / சீட்டு',
      'history_title': 'பணப்பை மற்றும் கட்டண வரலாறு',
      'filter_all': 'அனைத்து பதிவுகள்',
      'filter_wallet': 'டாப்-அப் வைப்பு',
      'filter_jobs': 'வேலை வருவாய்',
      'filter_payouts': 'பணம் எடுத்தல்',
      'completed': 'நிறைவடைந்தது',
      'pending': 'நிலுவையில்',
      'in_progress': 'செயலில் உள்ளது',
      'apply_quote': 'விலைப்புள்ளி அனுப்பு',
      'quote_sent': 'விலைப்புள்ளி அனுப்பப்பட்டது',
      'sign_out': 'வெளியேறு',
      'online': 'செயலில்',
      'offline': 'ஆஃப்லைன்',
      'done': 'முடிந்தது',
      'cancel': 'ரத்து செய்',
      'confirm': 'உறுதிப்படுத்து',
    },
  };
}

