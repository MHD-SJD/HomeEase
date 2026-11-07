import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const Map<String, Map<String, String>> _translations = {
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
      'Services': 'Services',
      'See All (10)': 'See All (10)',
      'All Services (10)': 'All Services (10)',
      'Available Services': 'Available Services',
      'Request This Service': 'Request This Service',
      'Post a Service Request': 'Post a Service Request',
      'Search for a service (e.g. Plumbing, Cleaning...)': 'Search for a service (e.g. Plumbing, Cleaning...)',
      'Home Services at Your Doorstep': 'Home Services at Your Doorstep',
      'Quick Actions': 'Quick Actions',
      'Add post': 'Add post',
      'Create a new care request or update': 'Create a new care request or update',
      'quick booking': 'quick booking',
      'Instantly schedule care assistance': 'Instantly schedule care assistance',
      'In-App SOS Protection': 'In-App SOS Protection',
      'Broadcast live GPS location & alert 119/contacts': 'Broadcast live GPS location & alert 119/contacts',
      'Select Your Service Location': 'Select Your Service Location',
      'Recent Posts': 'Recent Posts',
      'View All': 'View All',
      'My Bookings': 'My Bookings',
      'Active Bookings': 'Active Bookings',
      'No active bookings right now': 'No active bookings right now',
      'Confirmed Booking': 'Confirmed Booking',
      'Quotations': 'Quotations',
      'View Quotations': 'View Quotations',
      'Hello': 'Hello',
      'Care Requests & Posts': 'Care Requests & Posts',
      'Add Post': 'Add Post',
      'Active & Scheduled Bookings': 'Active & Scheduled Bookings',
      'See all': 'See all',
      'Post a Care Need': 'Post a Care Need',
      'Need a plumber, nurse, or carpenter? Tap to add.': 'Need a plumber, nurse, or carpenter? Tap to add.',
      'No Active Bookings': 'No Active Bookings',
      'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.': 'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.',
      'Live HomeEase SOS Protection Active': 'Live HomeEase SOS Protection Active',
      'Plumbing': 'Plumbing',
      'Electrical': 'Electrical',
      'Carpentry': 'Carpentry',
      'Painting': 'Painting',
      'Cleaning': 'Cleaning',
      'Gardening': 'Gardening',
      'AC Services': 'AC Services',
      'Appliance Repair': 'Appliance Repair',
      'Appliance\nRepair': 'Appliance\nRepair',
      'Masonry & Tiling': 'Masonry & Tiling',
      'Masonry &\nTiling': 'Masonry &\nTiling',
      'Caregiving': 'Caregiving',
    },

    // 🇱🇰 Sinhala (සිංහල)
    'si': {
      'app_name': 'HomeEase',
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
      'Hello': 'ආයුබෝවන්',
      'Services': 'සේවාවන්',
      'See All (10)': 'සියල්ල බලන්න (10)',
      'All Services (10)': 'සියලුම සේවාවන් (10)',
      'Available Services': 'ලබාගත හැකි සේවාවන්',
      'Request This Service': 'මෙම සේවාව ලබාගන්න',
      'Post a Service Request': 'සේවා ඉල්ලීමක් පළ කරන්න',
      'Search for a service (e.g. Plumbing, Cleaning...)': 'සේවාවක් සොයන්න (උදා: නල කාර්මික, පිරිසිදු කිරීම...)',
      'Home Services at Your Doorstep': 'ඔබේ නිවසටම විශ්වාසනීය සේවාවන්',
      'Quick Actions': 'ක්ෂණික ක්‍රියා',
      'Add post': 'නව ඉල්ලීමක් පළ කරන්න',
      'Create a new care request or update': 'ඔබට අවශ්‍ය සේවාව සඳහන් කර ඉල්ලීමක් එක්කරන්න',
      'quick booking': 'ක්ෂණික වෙන්කිරීම',
      'Instantly schedule care assistance': 'වහාම සේවකයෙකු වෙන්කරවා ගන්න',
      'In-App SOS Protection': 'හදිසි SOS ආරක්ෂාව',
      'Broadcast live GPS location & alert 119/contacts': 'හදිසි අනතුරු ඇඟවීම් සහ GPS තොරතුරු යවන්න',
      'Select Your Service Location': 'ඔබගේ සේවා ප්‍රදේශය තෝරන්න',
      'Recent Posts': 'මෑත ඉල්ලීම්',
      'View All': 'සියල්ල බලන්න',
      'My Bookings': 'මගේ වෙන්කිරීම්',
      'Active Bookings': 'සක්‍රීය වෙන්කිරීම්',
      'No active bookings right now': 'දැනට සක්‍රීය වෙන්කිරීම් නොමැත',
      'Confirmed Booking': 'තහවුරු කළ වෙන්කිරීම',
      'Quotations': 'මිල ගණන්',
      'View Quotations': 'මිල ගණන් බලන්න',

      'Care Requests & Posts': 'සත්කාර ඉල්ලීම් සහ ප්‍රකාශ',
      'Add Post': 'ඉල්ලීමක් එක්කරන්න',
      'Active & Scheduled Bookings': 'සක්‍රීය සහ නියමිත වෙන්කිරීම්',
      'See all': 'සියල්ල බලන්න',
      'Post a Care Need': 'සත්කාර ඉල්ලීමක් කරන්න',
      'Need a plumber, nurse, or carpenter? Tap to add.': 'නල කාර්මිකයෙකු, හෙදියෙකු හෝ වඩු කාර්මිකයෙකු අවශ්‍යද? ස්පර්ශ කරන්න.',
      'No Active Bookings': 'සක්‍රීය වෙන්කිරීම් නොමැත',
      'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.': 'සේවකයෙකු තෝරා "දැන් වෙන්කරන්න" ස්පර්ශ කර ඔබේ ඉල්ලීම ඉදිරිපත් කරන්න.',
      'Live HomeEase SOS Protection Active': 'HomeEase SOS ආරක්ෂාව සක්‍රීයයි',

      // 10 Core Services
      'Plumbing': 'නල කාර්මික',
      'Electrical': 'විදුලි කාර්මික',
      'Carpentry': 'වඩු කාර්මික',
      'Painting': 'තීන්ත ආලේපන',
      'Cleaning': 'පිරිසිදු කිරීම',
      'Gardening': 'ගෙවතු වගාව',
      'AC Services': 'වායුසමීකරණ',
      'Appliance Repair': 'උපකරණ අලුත්වැඩියාව',
      'Appliance\nRepair': 'උපකරණ\nඅලුත්වැඩියාව',
      'Masonry & Tiling': 'මේසන් සහ ටයිල්',
      'Masonry &\nTiling': 'මේසන් සහ\nටයිල්',
      'Caregiving': 'සත්කාරක සේවා',

      // Service Descriptions
      'Certified emergency leak repairs, pipe fitting & installations': 'හදිසි කාන්දු පිළිසකර, බට සවි කිරීම් සහ නල එලීම්',
      'Wiring, switchboard repairs, breaker fixes & electrical safety': 'වයරිං, ස්විච් පුවරු, ට්‍රිප් ස්විච් සහ විදුලි ආරක්ෂාව',
      'Furniture woodwork, door locks, hinges & timber repairs': 'ගෘහ භාණ්ඩ, දොර ලොක්, අගුල් සහ සියලු ලී වැඩ',
      'Interior & exterior wall painting, waterproof coats & touchups': 'අභ්‍යන්තර හා බාහිර බිත්ති තීන්ත, දිය කාන්දු වැළැක්වීම',
      'Comprehensive house sanitization, dusting & deep cleaning': 'සම්පූර්ණ නිවාස විෂබීජහරණය, දූවිලි පිසදැමීම හා ගැඹුරු පිරිසිදුකම',
      'Lawn mowing, tree trimming, garden weed cleanup & landscaping': 'තණකොළ කැපීම, ගස් අතු කප්පාදුව සහ භූමි අලංකරණය',
      'Air conditioner chemical wash, gas refill, filter clean & repairs': 'වායුසමීකරණ සර්විස් කිරීම, ගෑස් පිරවීම සහ අලුත්වැඩියාව',
      'Washing machines, refrigerators, microwave & cooker servicing': 'රෙදි සෝදන යන්ත්‍ර, ශීතකරණ, අවන් සහ කුකර් සර්විස් කිරීම',
      'Tile floor replacement, bathroom grouting & brick masonry fixes': 'ටයිල් ඇල්ලීම, බාත්රූම් ග්‍රවුට් කිරීම සහ මේසන් වැඩ',
      'Compassionate elderly companion assistance & daily living care': 'වැඩිහිටි සත්කාර, රෝගී සහය සහ දෛනික ජීවන උපකාර',

      // Sub-services
      'Pipe Repair': 'නල අලුත්වැඩියාව',
      'Fix leaking or damaged pipes': 'කාන්දු වන හෝ හානි වූ නල පිළිසකර කිරීම',
      'Water Leak Repair': 'ජල කාන්දු අලුත්වැඩියාව',
      'Detect and fix water leakages': 'ජල කාන්දුවීම් හඳුනාගෙන පිළිසකර කිරීම',
      'Tap Installation': 'කරාම සවිකිරීම',
      'Install new taps or replace existing ones': 'නව කරාම සවිකිරීම හෝ ප්‍රතිස්ථාපනය',
      'Drain Cleaning': 'කාණු පිරිසිදු කිරීම',
      'Clear blocked or slow drains': 'අවහිර වූ කාණු පද්ධති පිරිසිදු කිරීම',
      'Bathroom Fitting Installation': 'නානකාමර උපාංග සවිකිරීම',
      'Install sinks, toilets, showers and other fittings': 'සින්ක්, කොමඩ් සහ ෂවර් සවිකිරීම',

      'House Wiring': 'නිවාස වයරිං කිරීම',
      'Complete electrical wiring & rewiring for homes': 'සම්පූර්ණ නිවාස විදුලි රැහැන් ඇදීම',
      'Light Installation': 'විදුලි බුබුළු සවිකිරීම',
      'Ceiling lights, chandeliers, LED & outdoor lights': 'සිවිලිම් ලයිට්, LED හා එළිමහන් ලයිට් සවිකිරීම',
      'Fan Installation': 'විදුලි පංකා සවිකිරීම',
      'Ceiling fans, exhaust fans & wall fan mounting': 'සිවිලිම් ෆෑන්, එක්සෝස්ට් ෆෑන් සවිකිරීම',
      'Switch & Socket Repair': 'ස්විච් සහ සොකට් පිළිසකරය',
      'Broken outlets, burnt switches & board replacement': 'කැඩුණු හෝ පිළිස්සුණු ස්විච් මාරු කිරීම',
      'Electrical Fault Repair': 'විදුලි දෝෂ නිරාකරණය',
      'Short circuits, tripping breakers & power issues': 'විදුලි කාන්දු සහ ට්‍රිප් ස්විච් දෝෂ නිවැරදි කිරීම',

      'Furniture Repair': 'ගෘහ භාණ්ඩ අලුත්වැඩියාව',
      'Fix broken chairs, tables, beds & wardrobes': 'පුටු, මේස, ඇඳන් සහ අල්මාරි පිළිසකර කිරීම',
      'Door & Window Repair': 'දොර ජනෙල් අලුත්වැඩියාව',
      'Fix jammed doors, locks, hinges & frames': 'හිරවූ දොරවල්, ලොක් සහ අගුල් සකස් කිරීම',
      'Cabinet Installation': 'කැබිනට් සවිකිරීම',
      'Kitchen pantry cupboards & wall cabinets': 'පැන්ට්‍රි කබඩ් සහ බිත්ති කැබිනට් සවිකිරීම',
      'Furniture Assembly': 'ගෘහ භාණ්ඩ එකලස් කිරීම',
      'Flat-pack furniture, IKEA & modular sets': 'නව ගෘහ භාණ්ඩ කට්ටල එකලස් කිරීම',
      'Woodwork': 'ලී වැඩ සහ පොලිෂ් කිරීම',
      'Custom timber shelves, polish & general woodwork': 'රාක්ක සෑදීම, පොලිෂ් කිරීම සහ සියලු ලී වැඩ',

      'Interior Painting': 'අභ්‍යන්තර තීන්ත ආලේපය',
      'Living room, bedroom & ceiling wall coating': 'විසිත්ත කාමර, නිදන කාමර සහ සිවිලිම් තීන්ත ආලේපය',
      'Exterior Painting': 'බාහිර තීන්ත ආලේපය',
      'Weather-resistant outdoor boundary & home facade': 'අව්වට වැස්සට ඔරොත්තු දෙන බාහිර බිත්ති තීන්ත',
      'Wall Painting': 'බිත්ති තීන්ත ආලේපය',
      'Accent walls, texture finishes & color styling': 'අලංකාර වර්ණ ගැන්වීම් සහ ටෙක්ස්චර් මෝස්තර',
      'Waterproof Painting': 'දිය කාන්දු වැළැක්වීමේ තීන්ත',
      'Anti-damp sealing coats for rain-exposed walls': 'තෙතමනය සහ දිය කාන්දුව වළක්වන ආලේපන',
      'Wall Preparation': 'බිත්ති සකස් කිරීම (පුටි)',
      'Scraping, sanding, putty leveling & base primer': 'බිත්ති සුද්ද කිරීම, පුටි ඇදීම සහ ප්‍රයිමර් ගැසීම',

      'House Cleaning': 'නිවාස පිරිසිදු කිරීම',
      'Complete home dusting, sweeping & floor mopping': 'මුළු නිවසම අතුගෑම, පිසදැමීම සහ මොප් කිරීම',
      'Deep Cleaning': 'ගැඹුරු පිරිසිදු කිරීම',
      'Intensive scrub down for walls, tiles & corners': 'බිත්ති, ටයිල් සහ මුළු මුළුතැන්ගෙයම ගැඹුරින් පිරිසිදු කිරීම',
      'Bathroom Cleaning': 'නානකාමර පිරිසිදු කිරීම',
      'Scale removal, toilet descaling, glass & mirror shine': 'නානකාමර පැල්ලම් ඉවත් කිරීම සහ විෂබීජහරණය',
      'Kitchen Cleaning': 'මුළුතැන්ගෙයි පිරිසිදු කිරීම',
      'Grease removal from stove, exhaust hood & counters': 'තෙල් පැල්ලම්, ලිප, හුඩ් සහ කවුන්ටර පිරිසිදු කිරීම',
      'Sofa & Carpet Cleaning': 'සෝෆා සහ කාපට් පිරිසිදු කිරීම',
      'Vacuuming, shampoo wash & fabric stain extraction': 'වැකියුම් කිරීම, ෂැම්පු දමා සේදීම සහ පැල්ලම් ඉවත් කිරීම',

      'Lawn Mowing': 'තණකොළ කැපීම',
      'Neat turf cutting, edging & grass disposal': 'ලස්සනට තණකොළ කැපීම සහ පිරිසිදු කිරීම',
      'Tree Trimming': 'ගස් අතු කප්පාදු කිරීම',
      'Pruning overgrown branches, hedge shaping & hazard cuts': 'වැඩුණු අතු කපා හැඩ ගැන්වීම සහ අනතුරු වැළැක්වීම',
      'Garden Cleaning': 'වත්ත පිරිසිදු කිරීම',
      'Dry leaf raking, weed pulling & garden waste clearance': 'වියළි කොළ සහ වල් පැළෑටි ඉවත් කර පිරිසිදු කිරීම',
      'Plant Maintenance': 'පැලෑටි නඩත්තුව',
      'Fertilizer application, watering & pest checking': 'පොහොර දැමීම, වතුර දැමීම සහ කෘමි උවදුරු පරීක්ෂාව',
      'Landscaping': 'භූමි අලංකරණය',
      'Garden redesign, flower bed setup & stone pavers': 'මල් පාත්ති සැකසීම, ගල් ඇල්ලීම සහ මෝස්තර නිර්මාණය',

      'AC Installation': 'වායුසමීකරණ සවිකිරීම',
      'New split & inverter AC unit wall mounting & ducting': 'නව Split හා Inverter AC සවිකිරීම සහ නල එලීම',
      'AC Repair': 'වායුසමීකරණ අලුත්වැඩියාව',
      'Fix water leakages, compressor noise & cooling faults': 'වතුර කාන්දු, සද්ද සහ සිසිලන දෝෂ පිළිසකර කිරීම',
      'AC Cleaning': 'වායුසමීකරණ පිරිසිදු කිරීම',
      'Filter washing, coil sanitization & chemical clean': 'ෆිල්ටර් සේදීම, කොයිල් විෂබීජහරණය සහ සර්විස් කිරීම',
      'AC Gas Refilling': 'ගෑස් පිරවීම',
      'R32, R410a refrigerant pressure check & top-up': 'ශීතකාරක ගෑස් පීඩනය පරීක්ෂා කර නැවත පිරවීම',
      'Regular AC Maintenance': 'නියමිත AC නඩත්තුව',
      'Scheduled preventive checkups for optimal efficiency': 'විදුලි බිල අඩු කරන ක්‍රමවත් නඩත්තු පරීක්ෂාව',

      'Refrigerator Repair': 'ශීතකරණ අලුත්වැඩියාව',
      'Fix cooling failure, frost build-up & gas leakage': 'නොසිසිල් වීම, අයිස් බැඳීම සහ ගෑස් කාන්දු පිළිසකරය',
      'Washing Machine Repair': 'රෙදි සෝදන යන්ත්‍ර අලුත්වැඩියාව',
      'Drum balance, motor replacement & drainage error fixes': 'ඩ්‍රම් කැරකීම, මෝටර් සහ වතුර බැසීමේ දෝෂ පිළිසකරය',
      'Oven Repair': 'අවන් අලුත්වැඩියාව',
      'Heating element, thermostat & door glass repairs': 'රත්වීමේ දෝෂ, තර්මොස්ටැට් සහ දොරවල් සකස් කිරීම',
      'Water Pump Repair': 'වතුර මෝටර් අලුත්වැඩියාව',
      'Pressure pump, automatic switch & capacitor fixes': 'ප්‍රෙෂර් පම්ප්, ඔටෝ ස්විච් සහ ධාරිත්‍රක පිළිසකර කිරීම',
      'Other Appliance Repairs': 'වෙනත් උපකරණ අලුත්වැඩියාව',
      'Blenders, irons, kettles & small kitchen gadgets': 'බ්ලෙන්ඩර්, ඉස්ත්‍රික්ක, කේතල සහ අනෙකුත් ගෘහ උපකරණ',

      'Wall Repair': 'බිත්ති අලුත්වැඩියාව',
      'Crack stitching, damp wall replastering & brick fixes': 'ඉරිතැලීම් පිරවීම, තෙත බිත්ති සහ ගඩොල් පිළිසකරය',
      'Floor Tiling': 'බිම ටයිල් ඇල්ලීම',
      'Porcelain, ceramic & granite tile lay with leveling': 'පෝසිලේන්, සෙරමික් හා ග්‍රැනයිට් ටයිල් ලෙවල් කර ඇල්ලීම',
      'Bathroom Tiling': 'නානකාමර ටයිල් ඇල්ලීම',
      'Non-slip floor tiles, wall tiling & waterproof grouting': 'ලිස්සා නොයන බිම් ටයිල්, බිත්ති ටයිල් හා ග්‍රවුට් කිරීම',
      'Plastering': 'ප්ලාස්ටර් දැමීම',
      'Smooth interior plaster, rough cast & exterior finish': 'සිනිඳු බිත්ති ප්ලාස්ටරය සහ බාහිර රළු ප්ලාස්ටර් දැමීම',
      'Concrete Repair': 'කොන්ක්‍රීට් අලුත්වැඩියාව',
      'Spalling fix, step repairs, lintels & slab touchups': 'කොන්ක්‍රීට් ඉරිතැලීම්, පඩිපෙළ සහ ස්ලැබ් පිළිසකරය',

      'Elderly Care': 'වැඩිහිටි සත්කාර',
      'Compassionate mobility support, feeding & supervision': 'කරුණාවන්ත වැඩිහිටි රැකවරණය සහ අධීක්ෂණය',
      'Patient Assistance': 'රෝගී සත්කාර සහ උපකාර',
      'Bedridden patient turning, hygiene & recovery assist': 'රෝගී සනීපාරක්ෂාව සහ සුවපත්වීමේ සහය',
      'Daily Living Assistance': 'දෛනික කටයුතු සඳහා උපකාර',
      'Bathing, grooming, dressing & personal care routine': 'නාන කාමර සහය, ඇඳුම් ඇඳීම සහ පෞද්ගලික සත්කාරය',
      'Companionship': 'සහයෝගීතාව සහ ඇසුර',
      'Friendly social interaction, reading & conversation': 'සුහද කතාබහ, කියවීම සහ මිත්‍රශීලී ඇසුර',
      'Respite Care': 'තාවකාලික විවේක සත්කාර',
      'Temporary relief care for primary family caregivers': 'පවුලේ සාමාජිකයන්ට විවේකයක් ලබාදෙන තාවකාලික සත්කාරය',

      // Hero Titles
      'Plumbing Services': 'නල කාර්මික සේවාවන්',
      'Professional plumbing solutions for your home.': 'ඔබේ නිවස සඳහා විශ්වාසනීය නල කාර්මික විසඳුම්.',
      'Electrical Services': 'විදුලි කාර්මික සේවාවන්',
      'Safe & certified electrical installations and repairs.': 'ආරක්ෂිත සහ තහවුරු කළ විදුලි සවිකිරීම් සහ පිළිසකර කිරීම්.',
      'Carpentry Services': 'වඩු කාර්මික සේවාවන්',
      'High-quality woodwork, furniture repair & assembly.': 'උසස් තත්ත්වයේ ලී වැඩ, ගෘහ භාණ්ඩ පිළිසකර සහ එකලස් කිරීම.',
      'Painting Services': 'තීන්ත ආලේපන සේවාවන්',
      'Interior, exterior & protective waterproofing coats.': 'අභ්‍යන්තර, බාහිර සහ ජල කාන්දු වැළැක්වීමේ තීන්ත.',
      'Cleaning Services': 'පිරිසිදු කිරීමේ සේවාවන්',
      'Impeccable house cleaning, deep scrubbing & dusting.': 'විශ්වාසනීය නිවාස පිරිසිදුකම, ගැඹුරු ස්ක්‍රබ් කිරීම සහ පිසදැමීම.',
      'Gardening Services': 'ගෙවතු වගා සේවාවන්',
      'Lawn care, pruning, garden tidying & maintenance.': 'තණකොළ නඩත්තුව, කප්පාදුව සහ ලස්සන ගෙවතු පාලනය.',
      'AC & Appliance': 'වායුසමීකරණ සහ උපකරණ',
      'Cooling solutions, repairs, gas refills & servicing.': 'සිසිලන විසඳුම්, අලුත්වැඩියාව, ගෑස් පිරවීම සහ සර්විස් කිරීම.',
      'Appliance Repair Services': 'ගෘහ උපකරණ අලුත්වැඩියාව',
      'Prompt repair for washing machines, fridges & ovens.': 'රෙදි සෝදන යන්ත්‍ර, ශීතකරණ සහ අවන් සඳහා කඩිනම් සේවා.',
      'Masonry & Tiling Services': 'මේසන් සහ ටයිල් සේවාවන්',
      'Precise tile placement, plastering & structural fixes.': 'නිවැරදි ටයිල් ඇල්ලීම, ප්ලාස්ටර් දැමීම සහ බිත්ති පිළිසකර.',
      'Caregiving Services': 'සත්කාරක සහ හෙද සේවාවන්',
      'Trained & caring support for your loved ones.': 'ඔබගේ ආදරණීයයන් සඳහා පුහුණු සහ දයාබර රැකවරණය.',

      // General Buttons & Titles
      'My Profile': 'මගේ පැතිකඩ',
      'Personal Details': 'පෞද්ගලික විස්තර',
      'Emergency SOS Contacts': 'හදිසි ඇමතුම් අංක',
      'App Settings': 'යෙදුම් සැකසුම්',
      'Sign Out': 'ඉවත් වන්න',
      'Cancel': 'අවලංගු කරන්න',
      'Confirm': 'තහවුරු කරන්න',
      'Save': 'සුරකින්න',
      'Close': 'වසන්න',
      'Done': 'හරි',
      'Call': 'අමතන්න',
      'Message': 'පණිවිඩ',
      'Verified': 'තහවුරු කළ',
      'Reviews': 'ප්‍රතිචාර',
      'Experience': 'පළපුරුද්ද',
      'Book Now': 'වෙන්කරවා ගන්න',
      'Free': 'ලබාගත හැක',
      'Busy': 'කාර්යබහුලයි',
    },

    // 🇱🇰 Tamil (தமிழ்)
    'ta': {
      'app_name': 'HomeEase',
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
      'Hello': 'வணக்கம்',
      'Services': 'சேவைகள்',
      'See All (10)': 'அனைத்தும் (10)',
      'All Services (10)': 'அனைத்து சேவைகள் (10)',
      'Available Services': 'கிடைக்கும் சேவைகள்',
      'Request This Service': 'இந்த சேவையை கோருங்கள்',
      'Post a Service Request': 'சேவை கோரிக்கையை இடுகையிடவும்',
      'Search for a service (e.g. Plumbing, Cleaning...)': 'சேவையைத் தேடுங்கள் (எ.கா: பிளம்பிங், சுத்தம்...)',
      'Home Services at Your Doorstep': 'உங்கள் வீட்டு வாசலில் வீட்டு சேவைகள்',
      'Quick Actions': 'விரைவு நடவடிக்கைகள்',
      'Add post': 'பதிவு சேர்க்க',
      'Create a new care request or update': 'புதிய சேவை கோரிக்கையை உருவாக்கவும்',
      'quick booking': 'விரைவு முன்பதிவு',
      'Instantly schedule care assistance': 'உடனடியாக முன்பதிவு செய்யுங்கள்',
      'In-App SOS Protection': 'பயன்பாட்டு SOS பாதுகாப்பு',
      'Broadcast live GPS location & alert 119/contacts': 'அவசர எச்சரிக்கை & GPS தகவல்',
      'Select Your Service Location': 'உங்கள் சேவை இடத்தை தேர்வு செய்யவும்',
      'Recent Posts': 'சமீபத்திய இடுகைகள்',
      'View All': 'அனைத்தையும் பார்',
      'My Bookings': 'எனது முன்பதிவுகள்',
      'Active Bookings': 'செயலில் உள்ள முன்பதிவுகள்',
      'No active bookings right now': 'தற்போது செயலில் உள்ள முன்பதிவுகள் இல்லை',
      'Confirmed Booking': 'உறுதிப்படுத்தப்பட்ட முன்பதிவு',
      'Quotations': 'விலைப்புள்ளிகள்',
      'View Quotations': 'விலைப்புள்ளிகளைப் பார்',

      'Care Requests & Posts': 'கவலை கோரிக்கைகள் மற்றும் இடுகைகள்',
      'Add Post': 'இடுகை சேர்க்கவும்',
      'Active & Scheduled Bookings': 'செயலில் மற்றும் திட்டமிடப்பட்ட முன்பதிவுகள்',
      'See all': 'அனைத்தையும் பார்',
      'Post a Care Need': 'ஒரு கவலை தேவையை இடுகையிடுக',
      'Need a plumber, nurse, or carpenter? Tap to add.': 'பிளம்பர், தாதி அல்லது தச்சர் வேண்டுமா? தட்டவும்.',
      'No Active Bookings': 'செயலில் உள்ள முன்பதிவுகள் இல்லை',
      'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.': 'பராமரிப்பாளரை தேர்ந்தெடுத்து "இப்போது முன்பதிவு செய்யுங்கள்" என்பதை தட்டவும்.',
      'Live HomeEase SOS Protection Active': 'HomeEase SOS பாதுகாப்பு செயலில் உள்ளது',

      // 10 Core Services
      'Plumbing': 'பிளம்பிங்',
      'Electrical': 'மின்சார வேலை',
      'Carpentry': 'தச்சு வேலை',
      'Painting': 'வர்ணம் பூசுதல்',
      'Cleaning': 'சுத்தம் செய்தல்',
      'Gardening': 'தோட்டக்கலை',
      'AC Services': 'ஏசி சேவைகள்',
      'Appliance Repair': 'உபகரண பழுது',
      'Appliance\nRepair': 'உபகரண\nபழுது',
      'Masonry & Tiling': 'மேசன் & டைலிங்',
      'Masonry &\nTiling': 'மேசன் &\nடைலிங்',
      'Caregiving': 'பராமரிப்பு',

      // Sub-services
      'Pipe Repair': 'குழாய் பழுது',
      'Fix leaking or damaged pipes': 'கசிவு அல்லது உடைந்த குழாய்களை சரிசெய்தல்',
      'Water Leak Repair': 'நீர் கசிவு பழுது',
      'Detect and fix water leakages': 'நீர் கசிவுகளை கண்டறிந்து சரிசெய்தல்',
      'Tap Installation': 'குழாய் பொருத்துதல்',
      'Install new taps or replace existing ones': 'புதிய குழாய்களை பொருத்துதல் அல்லது மாற்றுதல்',
      'Drain Cleaning': 'வடிகால் சுத்தம்',
      'Clear blocked or slow drains': 'அடைக்கப்பட்ட வடிகால்களை சுத்தம் செய்தல்',
      'Bathroom Fitting Installation': 'குளியலறை பொருத்துதல்கள்',
      'Install sinks, toilets, showers and other fittings': 'சிங்க், கழிப்பறை, ஷவர் பொருத்துதல்',

      'House Wiring': 'வீட்டு வயரிங்',
      'Complete electrical wiring & rewiring for homes': 'முழுமையான வீட்டு மின் வயரிங்',
      'Light Installation': 'விளக்கு பொருத்துதல்',
      'Ceiling lights, chandeliers, LED & outdoor lights': 'சீலிங் விளக்குகள், எல்இடி பொருத்துதல்',
      'Fan Installation': 'விசிறி பொருத்துதல்',
      'Ceiling fans, exhaust fans & wall fan mounting': 'சீலிங் பேன், எக்ஸாஸ்ட் பேன் பொருத்துதல்',
      'Switch & Socket Repair': 'சுவிட்ச் & சாக்கெட் பழுது',
      'Broken outlets, burnt switches & board replacement': 'உடைந்த சாக்கெட்டுகள், சுவிட்ச் மாற்றுதல்',
      'Electrical Fault Repair': 'மின் கோளாறு பழுது',
      'Short circuits, tripping breakers & power issues': 'ஷார்ட் சர்க்யூட், ட்ரிப்பிங் பிரேக்கர் பழுது',

      'Furniture Repair': 'தளபாடங்கள் பழுது',
      'Fix broken chairs, tables, beds & wardrobes': 'நாற்காலிகள், மேசைகள் பழுதுபார்த்தல்',
      'Door & Window Repair': 'கதவு & ஜன்னல் பழுது',
      'Fix jammed doors, locks, hinges & frames': 'பூட்டுகள், கீல்கள் பழுதுபார்த்தல்',
      'Cabinet Installation': 'கேபினெட் பொருத்துதல்',
      'Kitchen pantry cupboards & wall cabinets': 'சமையலறை கேபினெட் பொருத்துதல்',
      'Furniture Assembly': 'தளபாடங்கள் அசெம்பிளி',
      'Flat-pack furniture, IKEA & modular sets': 'தளபாடங்கள் செட்களை அசெம்பிள் செய்தல்',
      'Woodwork': 'மரவேலை',
      'Custom timber shelves, polish & general woodwork': 'தனிப்பயன் அலமாரிகள், பாலிஷ் வேலைகள்',

      'Interior Painting': 'உட்புற வர்ணம் பூசுதல்',
      'Exterior Painting': 'வெளிப்புற வர்ணம் பூசுதல்',
      'Wall Painting': 'சுவர் வர்ணம் பூசுதல்',
      'Waterproof Painting': 'நீர்ப்புகா வர்ணம் பூசுதல்',
      'Wall Preparation': 'சுவர் தயாரிப்பு',

      'House Cleaning': 'வீடு சுத்தம் செய்தல்',
      'Deep Cleaning': 'ஆழமான சுத்தம் செய்தல்',
      'Bathroom Cleaning': 'குளியலறை சுத்தம் செய்தல்',
      'Kitchen Cleaning': 'சமையலறை சுத்தம் செய்தல்',
      'Sofa & Carpet Cleaning': 'சோபா & கார்பெட் சுத்தம்',

      'Lawn Mowing': 'புல் வெட்டுதல்',
      'Tree Trimming': 'மரங்களை கவாத்து செய்தல்',
      'Garden Cleaning': 'தோட்டத்தை சுத்தம் செய்தல்',
      'Plant Maintenance': 'தாவர பராமரிப்பு',
      'Landscaping': 'இயற்கை வடிவமைப்பு',

      'AC Installation': 'ஏசி பொருத்துதல்',
      'AC Repair': 'ஏசி பழுதுபார்த்தல்',
      'AC Cleaning': 'ஏசி சுத்தம் செய்தல்',
      'AC Gas Refilling': 'ஏசி கேஸ் நிரப்புதல்',
      'Regular AC Maintenance': 'வழக்கமான ஏசி பராமரிப்பு',

      'Refrigerator Repair': 'குளிர்சாதன பெட்டி பழுது',
      'Washing Machine Repair': 'சலவை இயந்திரம் பழுது',
      'Oven Repair': 'அடுப்பு பழுது',
      'Water Pump Repair': 'நீர் பம்ப் பழுது',
      'Other Appliance Repairs': 'பிற உபகரண பழுது',

      'Wall Repair': 'சுவர் பழுது',
      'Floor Tiling': 'தரை டைலிங்',
      'Bathroom Tiling': 'குளியலறை டைலிங்',
      'Plastering': 'பூச்சு வேலை',
      'Concrete Repair': 'கான்கிரீட் பழுது',

      'Elderly Care': 'முதியோர் பராமரிப்பு',
      'Patient Assistance': 'நோயாளி உதவி',
      'Daily Living Assistance': 'தினசரி வாழ்க்கை உதவி',
      'Companionship': 'தோழமை',
      'Respite Care': 'ஓய்வு பராமரிப்பு',

      'Plumbing Services': 'பிளம்பிங் சேவைகள்',
      'Professional plumbing solutions for your home.': 'உங்கள் வீட்டிற்கான தொழில்முறை பிளம்பிங் தீர்வுகள்.',
      'Electrical Services': 'மின்சார சேவைகள்',
      'Safe & certified electrical installations and repairs.': 'பாதுகாப்பான மற்றும் சான்றளிக்கப்பட்ட மின் வேலைகள்.',
      'Carpentry Services': 'தச்சு சேவைகள்',
      'High-quality woodwork, furniture repair & assembly.': 'உயர்தர மரவேலை, தளபாடங்கள் பழுது & அசெம்பிளி.',
      'Painting Services': 'வர்ணம் பூசும் சேவைகள்',
      'Interior, exterior & protective waterproofing coats.': 'உட்புற, வெளிப்புற மற்றும் நீர்ப்புகா பூச்சுகள்.',
      'Cleaning Services': 'சுத்தம் செய்யும் சேவைகள்',
      'Impeccable house cleaning, deep scrubbing & dusting.': 'வீட்டு சுத்தம், ஆழமான துடைத்தல் மற்றும் தூசி அகற்றுதல்.',
      'Gardening Services': 'தோட்டக்கலை சேவைகள்',
      'Lawn care, pruning, garden tidying & maintenance.': 'புல்வெளி பராமரிப்பு மற்றும் தோட்ட நேர்த்தி.',
      'AC & Appliance': 'ஏசி & உபகரணங்கள்',
      'Cooling solutions, repairs, gas refills & servicing.': 'குளிர்விப்பு தீர்வுகள், பழுது & சேவை.',
      'Appliance Repair Services': 'உபகரண பழுதுபார்க்கும் சேவைகள்',
      'Prompt repair for washing machines, fridges & ovens.': 'சலவை இயந்திரங்கள், பிரிட்ஜ் & ஓவன்களுக்கான விரைவான பழுது.',
      'Masonry & Tiling Services': 'மேசன் & டைலிங் சேவைகள்',
      'Precise tile placement, plastering & structural fixes.': 'துல்லியமான டைல்ஸ் அமைத்தல், பூச்சு வேலைகள்.',
      'Caregiving Services': 'பராமரிப்பு சேவைகள்',
      'Trained & caring support for your loved ones.': 'உங்கள் அன்புக்குரியவர்களுக்கு பயிற்சி பெற்ற ஆதரவு.',

      'My Profile': 'எனது சுயவிவரம்',
      'Personal Details': 'தனிப்பட்ட விவரங்கள்',
      'Emergency SOS Contacts': 'அவசர SOS தொடர்புகள்',
      'App Settings': 'அமைப்புகள்',
      'Sign Out': 'வெளியேறு',
      'Cancel': 'ரத்து செய்',
      'Confirm': 'உறுதிப்படுத்து',
      'Save': 'சேமிக்க',
      'Close': 'மூடு',
      'Done': 'முடிந்தது',
      'Call': 'அழைக்கவும்',
      'Message': 'செய்தி',
      'Verified': 'சரிபார்க்கப்பட்டது',
      'Reviews': 'மதிப்புரைகள்',
      'Experience': 'அனுபவம்',
      'Book Now': 'இப்போதே பதிவு செய்',
      'Free': 'இலவசம்',
      'Busy': 'பிஸியாக',
    },
  };
}

extension TranslationExtension on String {
  String get tr => LanguageService.instance.translate(this);
}
