import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';
import 'caregiver_detail_page.dart';
import 'peoples_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  QuickBookingPage — Filter & Book Service Providers with Live Date Availability
// ─────────────────────────────────────────────────────────────────────────────

Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kPrimary     => ThemeService.instance.text;
const _kThemeGreen  = Color(0xFF0B132B);
const _kHeaderGreen = Color(0xFF1C2541);
const _kGreenActive = Color(0xFF3A506B);
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kGold        = Color(0xFFD97706);

class QuickBookingPage extends StatefulWidget {
  final String? initialCategory;
  final String? initialCustomService;
  const QuickBookingPage({
    super.key,
    this.initialCategory,
    this.initialCustomService,
  });

  @override
  State<QuickBookingPage> createState() => _QuickBookingPageState();
}

class _QuickBookingPageState extends State<QuickBookingPage> {
  String _selectedCategory = 'All';
  String _selectedLocation = 'All';
  String _searchQuery = '';
  String _customService = '';
  final TextEditingController _customServiceCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _onlyFree = true;
  bool _isLoading = false;

  List<CaregiverPerson> _liveProviders = [];

  final List<String> _categories = [
    'All',
    'Plumber',
    'Carpenter',
    'Electrician',
    'Home Nurse',
    'Elderly Care',
    'Baby Care',
    'House Cleaner',
    'Painter',
    'Gardener',
    'General Handyman',
    'Other',
  ];

  final List<String> _locations = [
    'All',
    'Colombo',
    'Colombo 03',
    'Colombo 05',
    'Colombo 07',
    'Gampaha',
    'Kandy',
    'Kurunegala',
    'Negombo',
    'Battaramulla',
    'Nugegoda',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && _categories.contains(widget.initialCategory)) {
      _selectedCategory = widget.initialCategory!;
    }
    if (widget.initialCustomService != null && widget.initialCustomService!.trim().isNotEmpty) {
      _customService = widget.initialCustomService!.trim();
      _customServiceCtrl.text = _customService;
    }
    _fetchProviders();
  }

  @override
  void dispose() {
    _customServiceCtrl.dispose();
    super.dispose();
  }

  String get _formattedDateParam {
    final y = _selectedDate.year.toString();
    final m = _selectedDate.month.toString().padLeft(2, '0');
    final d = _selectedDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get _displayDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final now = DateTime.now();
    if (_selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day) {
      return 'Today (${months[_selectedDate.month - 1]} ${_selectedDate.day})';
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (_selectedDate.year == tomorrow.year &&
        _selectedDate.month == tomorrow.month &&
        _selectedDate.day == tomorrow.day) {
      return 'Tomorrow (${months[_selectedDate.month - 1]} ${_selectedDate.day})';
    }
    return '${months[_selectedDate.month - 1]} ${_selectedDate.day}, ${_selectedDate.year}';
  }

  Future<void> _fetchProviders() async {
    setState(() => _isLoading = true);
    try {
      final queryParams = <String, String>{
        'date': _formattedDateParam,
        'only_free': 'true',
      };
      if (_selectedCategory != 'All' && _selectedCategory != 'Other') {
        queryParams['category'] = _selectedCategory;
      }
      if (_selectedLocation != 'All') queryParams['city'] = _selectedLocation;
      if (_searchQuery.isNotEmpty) queryParams['search'] = _searchQuery;

      final res = await ApiClient.instance.get(
        '/profiles/providers',
        queryParams: queryParams,
        authenticated: false,
      );

      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        final List<CaregiverPerson> parsed = [];
        for (var item in list) {
          if (item is Map) {
            final firstName = item['first_name']?.toString() ?? '';
            final lastName = item['last_name']?.toString() ?? '';
            final name = '$firstName $lastName'.trim();
            final headline = item['headline']?.toString() ?? 'Home Specialist';
            final city = item['city']?.toString() ?? 'Colombo';
            final rating = (item['rating'] as num?)?.toDouble() ?? 0.0;
            final reviewCount = (item['review_count'] as num?)?.toInt() ?? 0;
            final yearsExp = (item['years_of_experience'] as num?)?.toInt() ?? 0;
            final profileId = item['profile_id']?.toString();
            final isBusy = item['is_busy'] == true;
            final busyReason = item['busy_reason']?.toString();
            final availStatus = item['availability_status']?.toString() ?? (isBusy ? 'Busy' : 'Free');
            final verStatus = (item['verification_status'] ?? '').toString().trim();
            final isVerified = verStatus.toLowerCase() == 'verified';
            final rawTags = (item['tags'] is List)
                ? (item['tags'] as List)
                    .map((e) => e.toString().trim())
                    .where((e) => e.isNotEmpty && (isVerified || e.toLowerCase() != 'verified'))
                    .toList()
                : <String>[];
            final tags = isVerified
                ? (rawTags.any((t) => t.toLowerCase() == 'verified') ? rawTags : ['Verified', ...rawTags])
                : rawTags;

            parsed.add(
              CaregiverPerson(
                profileId: profileId,
                name: name,
                role: headline,
                category: item['category']?.toString() ?? 'General Care',
                rating: rating,
                reviewsCount: reviewCount,
                experience: '$yearsExp+ yrs exp',
                location: city,
                rate: '',
                isAvailable: !isBusy,
                tags: tags,
                avatarIcon: _categoryIcon(item['category']?.toString() ?? headline),
                avatarGradient: _avatarGradient(name),
                isBusy: isBusy,
                busyReason: busyReason,
                availabilityStatus: availStatus,
                isVerified: isVerified,
              ),
            );
          }
        }
        if (mounted) {
          setState(() {
            _liveProviders = parsed;
            _isLoading = false;
          });
        }
        return;
      }
    } catch (_) {}

    // Fallback if backend offline
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('plumb')) return Icons.plumbing_rounded;
    if (lower.contains('carpent')) return Icons.carpenter_rounded;
    if (lower.contains('electr')) return Icons.electrical_services_rounded;
    if (lower.contains('nurse')) return Icons.medical_services_rounded;
    if (lower.contains('elder')) return Icons.elderly_rounded;
    if (lower.contains('baby')) return Icons.child_care_rounded;
    if (lower.contains('clean')) return Icons.cleaning_services_rounded;
    if (lower.contains('paint')) return Icons.format_paint_rounded;
    if (lower.contains('garden')) return Icons.yard_rounded;
    return Icons.handyman_rounded;
  }

  List<Color> _avatarGradient(String name) {
    final code = name.codeUnits.fold(0, (a, b) => a + b);
    final palettes = [
      [const Color(0xFF00838F), const Color(0xFF004D40)],
      [const Color(0xFFD97706), const Color(0xFFB26B00)],
      [const Color(0xFFE53935), const Color(0xFFB71C1C)],
      [const Color(0xFF3A506B), const Color(0xFF1B4D27)],
      [const Color(0xFF6C63FF), const Color(0xFF3D35CC)],
      [const Color(0xFF8E24AA), const Color(0xFF4A148C)],
    ];
    return palettes[code % palettes.length];
  }

  List<CaregiverPerson> get _filteredProviders {
    final source = _liveProviders;

    final baseMatches = source.where((p) {
      final matchesCategory = _selectedCategory == 'All' ||
          _selectedCategory == 'Other' ||
          p.category.toLowerCase().contains(_selectedCategory.toLowerCase());

      final matchesLocation = _selectedLocation == 'All' ||
          p.location.toLowerCase().contains(_selectedLocation.toLowerCase());

      final matchesSearch = _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.role.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.tags.any((t) => t.toLowerCase().contains(_searchQuery.toLowerCase()));

      final isFree = !p.isBusy;

      return matchesCategory && matchesLocation && matchesSearch && isFree;
    }).toList();

    if (_selectedCategory == 'Other' && _customService.isNotEmpty) {
      final q = _customService.toLowerCase();
      final customMatches = baseMatches.where((p) {
        return p.category.toLowerCase().contains(q) ||
            p.role.toLowerCase().contains(q) ||
            p.name.toLowerCase().contains(q) ||
            p.tags.any((t) => t.toLowerCase().contains(q));
      }).toList();
      if (customMatches.isNotEmpty) {
        return customMatches;
      }
    }

    return baseMatches;
  }

  Future<void> _pickDate() async {
    HapticFeedback.lightImpact();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        final isDark = ThemeService.instance.isDarkMode;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: _kHeaderGreen,
                    onPrimary: Colors.white,
                    surface: _kCard,
                    onSurface: _kText,
                  )
                : ColorScheme.light(
                    primary: _kHeaderGreen,
                    onPrimary: Colors.white,
                    onSurface: _kText,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _fetchProviders();
    }
  }

  void _resetFilters() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedCategory = 'All';
      _selectedLocation = 'All';
      _searchQuery = '';
      _customService = '';
      _customServiceCtrl.clear();
      _selectedDate = DateTime.now();
      _onlyFree = true;
    });
    _fetchProviders();
  }

  Widget _buildQuickDateChips() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dayAfter = today.add(const Duration(days: 2));
    final dayAfter3 = today.add(const Duration(days: 3));

    final dates = [
      {'label': 'Today', 'date': today},
      {'label': 'Tomorrow', 'date': tomorrow},
      {'label': '+2 Days', 'date': dayAfter},
      {'label': '+3 Days', 'date': dayAfter3},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...dates.map((item) {
            final dt = item['date'] as DateTime;
            final isSelected = _selectedDate.year == dt.year &&
                _selectedDate.month == dt.month &&
                _selectedDate.day == dt.day;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDate = dt);
                  _fetchProviders();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected ? _kHeaderGreen : _kBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? _kHeaderGreen : _kBorder,
                    ),
                  ),
                  child: Text(
                    item['label'] as String,
                    style: TextStyle(
                      color: isSelected ? Colors.white : _kText,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: _kBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.calendar_today_rounded, size: 13, color: _kHeaderGreen),
                  SizedBox(width: 5),
                  Text(
                    'Pick Date',
                    style: TextStyle(
                      color: _kHeaderGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final isDark = ThemeService.instance.isDarkMode;
        final providers = _filteredProviders;
        final bool hasActiveFilters = _selectedCategory != 'All' ||
            _selectedLocation != 'All' ||
            _searchQuery.isNotEmpty ||
            _onlyFree;

        return Scaffold(
      backgroundColor: _kBg,
      body: CustomScrollView(
        slivers: [
          // ── 1. Top Header ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 12,
                20,
                24,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kThemeGreen, _kHeaderGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Quick Booking',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Check Live Availability & Book Directly',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    onPressed: _fetchProviders,
                    tooltip: 'Refresh Providers',
                  ),
                ],
              ),
            ),
          ),

          // ── 2. Filter Bar Card ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _kCard,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune_rounded, color: _kHeaderGreen, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Availability & Filters',
                              style: TextStyle(
                                color: _kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (hasActiveFilters)
                          GestureDetector(
                            onTap: _resetFilters,
                            child: const Text(
                              'Reset Filters',
                              style: TextStyle(
                                color: Color(0xFFE53935),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Date Selection Banner
                    GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? _kBg : const Color(0xFFEAF4FA),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: _kHeaderGreen, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Service Date',
                                    style: TextStyle(
                                      color: isDark ? const Color(0xFF5BC0DE) : _kHeaderGreen,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _displayDate,
                                    style: TextStyle(
                                      color: _kText,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _kHeaderGreen,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Change Date',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Quick Date Chips (Today, Tomorrow, +2 Days, +3 Days)
                    _buildQuickDateChips(),

                    const SizedBox(height: 14),

                    // Filter Dropdowns Row: Location & Category
                    Row(
                      children: [
                        // Location Filter Dropdown
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location',
                                style: TextStyle(
                                  color: _kSubtext,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildDropdownContainer(
                                icon: Icons.location_on_outlined,
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedLocation,
                                    dropdownColor: _kCard,
                                    isExpanded: true,
                                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                        size: 18, color: _kHeaderGreen),
                                    style: TextStyle(
                                      color: _kText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    items: _locations.map((loc) {
                                      return DropdownMenuItem(
                                        value: loc,
                                        child: Text(
                                          loc == 'All' ? 'All Locations' : loc,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedLocation = val);
                                        _fetchProviders();
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Category Filter Dropdown
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Category',
                                style: TextStyle(
                                  color: _kSubtext,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildDropdownContainer(
                                icon: Icons.cleaning_services_outlined,
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedCategory,
                                    dropdownColor: _kCard,
                                    isExpanded: true,
                                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                        size: 18, color: _kHeaderGreen),
                                    style: TextStyle(
                                      color: _kText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    items: _categories.map((cat) {
                                      return DropdownMenuItem(
                                        value: cat,
                                        child: Text(
                                          cat == 'All' ? 'All Services' : cat,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _selectedCategory = val;
                                          if (val != 'Other') {
                                            _customService = '';
                                            _customServiceCtrl.clear();
                                          }
                                        });
                                        _fetchProviders();
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Custom Service Input Box when "Other" is selected
                    if (_selectedCategory == 'Other' || _customService.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Required Service (Other)',
                        style: TextStyle(
                          color: _kHeaderGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? _kBg : const Color(0xFFFFF8EE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _kHeaderGreen.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: TextField(
                          controller: _customServiceCtrl,
                          onChanged: (val) {
                            setState(() => _customService = val.trim());
                          },
                          style: TextStyle(
                            color: _kText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter the service you need (e.g. CCTV, Roof repair...)',
                            hintStyle: TextStyle(color: _kSubtext, fontSize: 12),
                            prefixIcon: const Icon(
                              Icons.edit_note_rounded,
                              size: 20,
                              color: _kHeaderGreen,
                            ),
                            suffixIcon: _customService.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _customService = '';
                                        _customServiceCtrl.clear();
                                      });
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: _kSubtext,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Search input box
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TextField(
                        onChanged: (val) {
                          setState(() => _searchQuery = val.trim());
                        },
                        onSubmitted: (_) => _fetchProviders(),
                        style: TextStyle(color: _kText, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Search provider by name, skill, or trade...',
                          hintStyle: TextStyle(color: _kSubtext, fontSize: 12),
                          prefixIcon: Icon(Icons.search_rounded,
                              size: 18, color: _kSubtext),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    setState(() => _searchQuery = '');
                                    _fetchProviders();
                                  },
                                  child: Icon(Icons.close_rounded,
                                      size: 16, color: _kSubtext),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Active Free-Only Status Banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? _kGreenActive.withValues(alpha: 0.16) : const Color(0xFFEAF4FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isDark ? _kGreenActive.withValues(alpha: 0.4) : const Color(0xFFB8D8EB)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: isDark ? const Color(0xFF5BC0DE) : _kGreenActive, size: 15),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Showing only service providers free on $_displayDate',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF5BC0DE) : _kGreenActive,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── 3. Results Header ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Providers on $_formattedDateParam (${providers.length})',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_isLoading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _kHeaderGreen),
                    )
                  else if (hasActiveFilters)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kHeaderGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Filtered',
                        style: TextStyle(
                          color: _kHeaderGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── 4. Provider Cards List ─────────────────────────────────
          if (_isLoading && _liveProviders.isEmpty)
            const SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: _kHeaderGreen),
                ),
              ),
            )
          else if (providers.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: _kCard,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: _kBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.person_search_rounded,
                          color: _kSubtext,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Service Providers Found',
                        style: TextStyle(
                          color: _kText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No service providers matched your filters for $_displayDate. Try choosing another date or resetting filters.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _kSubtext,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Reset All Filters'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kHeaderGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final c = providers[i];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CaregiverDetailPage(
                                caregiver: c,
                                initialDate: _selectedDate,
                                initialNote: _customService.isNotEmpty
                                    ? 'Service Needed: $_customService'
                                    : null,
                                isQuickBooking: true,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _kCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? _kBorder : const Color(0xFFB8D8EB),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _kPrimary.withValues(alpha: 0.05),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Row: Avatar + Info + Free Badge
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Avatar with active green dot
                                  Stack(
                                    alignment: Alignment.bottomRight,
                                    children: [
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: c.avatarGradient,
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                        ),
                                        child: Icon(c.avatarIcon, color: Colors.white, size: 28),
                                      ),
                                      Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: _kGreenActive,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 14),

                                  // Name, Role & Reviews
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                c.name,
                                                style: TextStyle(
                                                  color: _kText,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            if (c.isVerified) ...[
                                              const SizedBox(width: 4),
                                              const Icon(Icons.verified_rounded,
                                                  size: 16, color: Color(0xFF5BC0DE)),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          c.role,
                                          style: TextStyle(
                                            color: _kSubtext,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            const Icon(Icons.star_rounded, size: 15, color: _kGold),
                                            const SizedBox(width: 3),
                                            Text(
                                              '${c.rating.toStringAsFixed(1)} (${c.reviewsCount})',
                                              style: TextStyle(
                                                color: _kText,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '• ${c.experience}',
                                              style: TextStyle(
                                                  color: _kSubtext, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Free Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF4FA),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: _kGreenActive.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 12,
                                          color: _kGreenActive,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Free',
                                          style: TextStyle(
                                            color: _kGreenActive,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // Tags row
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: c.tags.map((tag) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8F8F8),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      tag,
                                      style: const TextStyle(
                                        color: Color(0xFF2BAAAA),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),

                              const SizedBox(height: 14),
                              Divider(height: 1, color: _kBorder),
                              const SizedBox(height: 12),

                              // Bottom Action Row: Location + Free Tag + Book Button (No session rate)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.location_on_outlined,
                                          size: 14, color: _kSubtext),
                                      const SizedBox(width: 4),
                                      Text(
                                        c.location,
                                        style: TextStyle(
                                          color: _kSubtext,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEAF4FA),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: const [
                                            Icon(Icons.event_available_rounded, size: 11, color: _kGreenActive),
                                            SizedBox(width: 3),
                                            Text(
                                              'Free',
                                              style: TextStyle(
                                                color: _kGreenActive,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CaregiverDetailPage(
                                            caregiver: c,
                                            initialDate: _selectedDate,
                                            initialNote: _customService.isNotEmpty
                                                ? 'Service Needed: $_customService'
                                                : null,
                                            isQuickBooking: true,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.calendar_month_rounded, size: 14),
                                    label: const Text(
                                      'Book Service',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _kHeaderGreen,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: providers.length,
                ),
              ),
            ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildDropdownContainer({required Widget child, required IconData icon}) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _kHeaderGreen),
          const SizedBox(width: 6),
          Expanded(child: child),
        ],
      ),
    );
  }
}
