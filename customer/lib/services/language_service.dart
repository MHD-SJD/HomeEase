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

  // Quick helper
  static String tr(String key) => instance.translate(key);

  static const Map<String, Map<String, String>> _localizedValues = {
    // 🇬🇧 English
    'en': {
      'app_name': 'HomeEase',
      'language': 'Language',
      'select_language': 'Select App Language',
      'language_desc': 'Choose your preferred language for HomeEase',
      'nav_home': 'Home',
      'nav_requests': 'Requests',
      'nav_bookings': 'Bookings',
      'nav_profile': 'Profile',
      'greeting_morning': 'Good Morning',
      'greeting_afternoon': 'Good Afternoon',
      'greeting_evening': 'Good Evening',
      'find_services': 'Find Trusted Care & Services',
      'find_services_subtitle': 'Professional verified specialists at your doorstep',
      'search_placeholder': 'Search plumbing, nursing, cleaning, electrical...',
      'categories': 'Top Services',
      'cat_plumber': 'Plumbing',
      'cat_electrician': 'Electrical',
      'cat_carpenter': 'Carpentry',
      'cat_nurse': 'Home Nurse',
      'cat_elderly': 'Elderly Care',
      'cat_baby': 'Baby Care',
      'cat_cleaning': 'House Cleaning',
      'cat_ac': 'AC Servicing',
      'book_now': 'Book Service',
      'view_all': 'View All',
      'featured_specialists': 'Verified Caregivers & Technicians',
      'sos_title': 'In-App Safety & SOS Protection',
      'sos_desc': 'Emergency alerts dispatched directly with your booked provider',
      'sos_button': 'SOS Emergency Help',
      'active_bookings': 'Active Bookings',
      'no_active_bookings': 'No active bookings right now',
      'call': 'Call',
      'message': 'Message',
      'verified': 'Verified',
      'reviews': 'Reviews',
      'experience': 'Experience',
      'post_request': 'Post a Service Request',
      'post_request_desc': 'Describe what you need and receive quotes from providers',
      'my_profile': 'My Profile',
      'personal_details': 'Personal Details',
      'emergency_contacts': 'Emergency SOS Contacts',
      'settings': 'App Settings',
      'sign_out': 'Sign Out',
      'cancel': 'Cancel',
      'confirm': 'Confirm',
      'save': 'Save',
      'close': 'Close',
      'done': 'Done',
    },

    // 🇱🇰 Sinhala (සිංහල)
    'si': {
      'app_name': 'හෝම් ඊස්',
      'language': 'භාෂාව',
      'select_language': 'යෙදුමේ භාෂාව තෝරන්න',
      'language_desc': 'HomeEase සඳහා ඔබ කැමති භාෂාව තෝරන්න',
      'nav_home': 'මුල් පිටුව',
      'nav_requests': 'ඉල්ලීම්',
      'nav_bookings': 'වෙන්කිරීම්',
      'nav_profile': 'පැතිකඩ',
      'greeting_morning': 'සුභ උදෑසනක්',
      'greeting_afternoon': 'සුභ දහවලක්',
      'greeting_evening': 'සුභ සන්ධ්‍යාවක්',
      'find_services': 'විශ්වාසනීය සේවා සහ විශේෂඥයින් සොයන්න',
      'find_services_subtitle': 'තහවුරු කරන ලද වෘත්තීය ශිල්පීන් ඔබේ නිවසටම',
      'search_placeholder': 'නල කාර්මිකයන්, විදුලි කාර්මිකයන්, හෙදියන් සොයන්න...',
      'categories': 'ප්‍රධාන සේවාවන්',
      'cat_plumber': 'නල කාර්මික',
      'cat_electrician': 'විදුලි කාර්මික',
      'cat_carpenter': 'වඩු කාර්මික',
      'cat_nurse': 'ගෘහස්ථ හෙද',
      'cat_elderly': 'වැඩිහිටි සත්කාර',
      'cat_baby': 'ළදරු සත්කාර',
      'cat_cleaning': 'නිවාස පිරිසිදු කිරීම',
      'cat_ac': 'වායුසමීකරණ සේවා',
      'book_now': 'වෙන්කරවා ගන්න',
      'view_all': 'සියල්ල බලන්න',
      'featured_specialists': 'තහවුරු කළ සේවා සපයන්නන්',
      'sos_title': 'හදිසි ආරක්ෂාව සහ SOS ආධාර',
      'sos_desc': 'ඔබ වෙන්කරවා ගත් සේවාදායකයා සමඟ සෘජුව සම්බන්ධ වන හදිසි සහන',
      'sos_button': 'හදිසි SOS ආපදා සහන',
      'active_bookings': 'සක්‍රීය වෙන්කිරීම්',
      'no_active_bookings': 'දැනට සක්‍රීය වෙන්කිරීම් නොමැත',
      'call': 'අමතන්න',
      'message': 'පණිවිඩ',
      'verified': 'තහවුරු කළ',
      'reviews': 'ප්‍රතිචාර',
      'experience': 'පළපුරුද්ද',
      'post_request': 'නව සේවා ඉල්ලීමක් එක්කරන්න',
      'post_request_desc': 'ඔබට අවශ්‍ය සේවාව සඳහන් කර මිල ගණන් ලබාගන්න',
      'my_profile': 'මගේ පැතිකඩ',
      'personal_details': 'පෞද්ගලික විස්තර',
      'emergency_contacts': 'හදිසි ආපදා ඇමතුම් අංක',
      'settings': 'යෙදුම් සැකසුම්',
      'sign_out': 'ඉවත් වන්න',
      'cancel': 'අවලංගු කරන්න',
      'confirm': 'තහවුරු කරන්න',
      'save': 'සුරකින්න',
      'close': 'වසන්න',
      'done': 'හරි',
    },

    // 🇱🇰 Tamil (தமிழ்)
    'ta': {
      'app_name': 'ஹோம் ஈஸ்',
      'language': 'மொழி',
      'select_language': 'பயன்பாட்டு மொழியைத் தேர்ந்தெடுக்கவும்',
      'language_desc': 'HomeEase பயன்பாட்டிற்கு உங்கள் விருப்பமான மொழியைத் தேர்ந்தெடுக்கவும்',
      'nav_home': 'முகப்பு',
      'nav_requests': 'கோரிக்கைகள்',
      'nav_bookings': 'முன்பதிவுகள்',
      'nav_profile': 'சுயவிவரம்',
      'greeting_morning': 'காலை வணக்கம்',
      'greeting_afternoon': 'மதிய வணக்கம்',
      'greeting_evening': 'மாலை வணக்கம்',
      'find_services': 'நம்பகமான சேவைகள் மற்றும் நிபுணர்களைக் கண்டறியுங்கள்',
      'find_services_subtitle': 'சரிபார்க்கப்பட்ட தொழில்முறை நிபுணர்கள் உங்கள் வீட்டு வாசலில்',
      'search_placeholder': 'பிளம்பர்கள், எலக்ட்ரீஷியன்கள், செவிலியர்களைத் தேடுங்கள்...',
      'categories': 'முக்கிய சேவைகள்',
      'cat_plumber': 'பிளம்பிங்',
      'cat_electrician': 'மின்சார வேலை',
      'cat_carpenter': 'தச்சு வேலை',
      'cat_nurse': 'வீட்டு செவிலியர்',
      'cat_elderly': 'முதியோர் பராமரிப்பு',
      'cat_baby': 'குழந்தை பராமரிப்பு',
      'cat_cleaning': 'வீடு சுத்தம்',
      'cat_ac': 'ஏசி சேவை',
      'book_now': 'முன்பதிவு செய்',
      'view_all': 'அனைத்தையும் பார்',
      'featured_specialists': 'சரிபார்க்கப்பட்ட சேவை வழங்குநர்கள்',
      'sos_title': 'பயன்பாட்டில் பாதுகாப்பு மற்றும் SOS உதவி',
      'sos_desc': 'உங்கள் முன்பதிவு செய்யப்பட்ட வழங்குனருடன் நேரடி அவசர எச்சரிக்கை',
      'sos_button': 'அவசர SOS உதவி',
      'active_bookings': 'செயலில் உள்ள முன்பதிவுகள்',
      'no_active_bookings': 'தற்போது செயலில் உள்ள முன்பதிவுகள் இல்லை',
      'call': 'அழைக்கவும்',
      'message': 'செய்தி',
      'verified': 'சரிபார்க்கப்பட்டது',
      'reviews': 'மதிப்புரைகள்',
      'experience': 'அனுபவம்',
      'post_request': 'சேவை கோரிக்கையை இடுகையிடவும்',
      'post_request_desc': 'உங்கள் தேவையை குறிப்பிட்டு விலைப்புள்ளிகளைப் பெறுங்கள்',
      'my_profile': 'எனது சுயவிவரம்',
      'personal_details': 'தனிப்பட்ட விவரங்கள்',
      'emergency_contacts': 'அவசர SOS தொடர்புகள்',
      'settings': 'அமைப்புகள்',
      'sign_out': 'வெளியேறு',
      'cancel': 'ரத்து செய்',
      'confirm': 'உறுதிப்படுத்து',
      'save': 'சேமிக்க',
      'close': 'மூடு',
      'done': 'முடிந்தது',
    },
  };
}
