import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';
import 'caregiver_detail_page.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens
// ─────────────────────────────────────────────
Color get _kBg      => ThemeService.instance.bg;
Color get _kCard    => ThemeService.instance.card;
Color get _kPrimary => ThemeService.instance.text;
Color get _kText    => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
const _kHeaderGreen = Color(0xFF1C2541);
const _kGold        = Color(0xFFD97706);
const _kGreenActive = Color(0xFF3A506B);

class CaregiverPerson {
  final String? profileId;
  final String name;
  final String role;
  final String category;
  final double rating;
  final int reviewsCount;
  final String experience;
  final String location;
  final String rate;
  final bool isAvailable;
  final bool isRequested;
  final List<String> tags;
  final IconData avatarIcon;
  final List<Color> avatarGradient;
  final bool isBusy;
  final String? busyReason;
  final String availabilityStatus;
  final bool isVerified;

  const CaregiverPerson({
    this.profileId,
    required this.name,
    required this.role,
    required this.category,
    required this.rating,
    required this.reviewsCount,
    required this.experience,
    required this.location,
    required this.rate,
    required this.isAvailable,
    this.isRequested = false,
    required this.tags,
    required this.avatarIcon,
    required this.avatarGradient,
    this.isBusy = false,
    this.busyReason,
    this.availabilityStatus = 'Free',
    this.isVerified = false,
  });
}

const kCaregiversList = [
  CaregiverPerson(
    name: 'Kasun Bandara',
    role: 'Licensed Master Plumber & Pipeline Specialist',
    category: 'Plumbing',
    rating: 4.9,
    reviewsCount: 142,
    experience: '8+ yrs exp',
    location: 'Colombo 03',
    rate: 'LKR 3,500/session',
    isAvailable: true,
    tags: ['Verified', 'Leak Detection', 'Pipe Fitting'],
    avatarIcon: Icons.plumbing_rounded,
    avatarGradient: [Color(0xFF00838F), Color(0xFF004D40)],
  ),
  CaregiverPerson(
    name: 'Ruwan Kumara',
    role: 'Certified Industrial & Domestic Electrician',
    category: 'Electrical',
    rating: 4.85,
    reviewsCount: 98,
    experience: '6+ yrs exp',
    location: 'Kurunegala',
    rate: 'LKR 3,200/session',
    isAvailable: true,
    tags: ['Verified', 'Short Circuit Fixes', 'Rewiring'],
    avatarIcon: Icons.electrical_services_rounded,
    avatarGradient: [Color(0xFFE53935), Color(0xFFB71C1C)],
  ),
  CaregiverPerson(
    name: 'Dinesh Perera',
    role: 'Master Woodworker & Furniture Restoration',
    category: 'Carpentry',
    rating: 4.8,
    reviewsCount: 54,
    experience: '4+ yrs exp',
    location: 'Kandy',
    rate: 'LKR 3,000/session',
    isAvailable: true,
    tags: ['Verified', 'Pantry Cupboards', 'Door Locks'],
    avatarIcon: Icons.carpenter_rounded,
    avatarGradient: [Color(0xFFD97706), Color(0xFFB26B00)],
  ),
  CaregiverPerson(
    name: 'Sunil Weerakkody',
    role: 'Interior & Exterior Wall Painter',
    category: 'Painting',
    rating: 4.88,
    reviewsCount: 115,
    experience: '9+ yrs exp',
    location: 'Gampaha',
    rate: 'LKR 4,000/session',
    isAvailable: true,
    tags: ['Verified', 'Weather Coat', 'Spray Painting'],
    avatarIcon: Icons.format_paint_rounded,
    avatarGradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  ),
  CaregiverPerson(
    name: 'Sanduni Fernando',
    role: 'Professional Home & House Cleaner',
    category: 'Cleaning',
    rating: 4.9,
    reviewsCount: 142,
    experience: '7+ yrs exp',
    location: 'Colombo 03',
    rate: 'LKR 3,500/session',
    isAvailable: true,
    tags: ['Verified', 'Sanitization', 'Housekeeping'],
    avatarIcon: Icons.cleaning_services_rounded,
    avatarGradient: [Color(0xFF2BAAAA), Color(0xFF1A3C5E)],
  ),
  CaregiverPerson(
    name: 'Kavinda Gamage',
    role: 'Landscaping & Garden Maintenance',
    category: 'Gardening',
    rating: 4.82,
    reviewsCount: 65,
    experience: '5+ yrs exp',
    location: 'Battaramulla',
    rate: 'LKR 3,200/session',
    isAvailable: true,
    tags: ['Lawn Mowing', 'Pruning', 'Landscape'],
    avatarIcon: Icons.yard_rounded,
    avatarGradient: [Color(0xFF1C2541), Color(0xFF1B4332)],
  ),
  CaregiverPerson(
    name: 'Charith Wickrama',
    role: 'AC Repair, Gas Refill & Servicing Specialist',
    category: 'AC Services',
    rating: 4.91,
    reviewsCount: 95,
    experience: '7+ yrs exp',
    location: 'Colombo 05',
    rate: 'LKR 4,200/session',
    isAvailable: true,
    tags: ['Chemical Wash', 'Gas Refill', 'Certified'],
    avatarIcon: Icons.ac_unit_rounded,
    avatarGradient: [Color(0xFF0288D1), Color(0xFF01579B)],
  ),
  CaregiverPerson(
    name: 'Sanjeewa Silva',
    role: 'Home Appliance & Washing Machine Technician',
    category: 'Appliance Repair',
    rating: 4.87,
    reviewsCount: 88,
    experience: '8+ yrs exp',
    location: 'Dehiwala',
    rate: 'LKR 3,500/session',
    isAvailable: true,
    tags: ['Appliances', 'Fast Fix', 'Spare Parts'],
    avatarIcon: Icons.local_laundry_service_rounded,
    avatarGradient: [Color(0xFF6366F1), Color(0xFF3730A3)],
  ),
  CaregiverPerson(
    name: 'Anura Bandara',
    role: 'Expert Masonry, Brick & Tile Specialist',
    category: 'Masonry & Tiling',
    rating: 4.84,
    reviewsCount: 72,
    experience: '11+ yrs exp',
    location: 'Malabe',
    rate: 'LKR 4,000/session',
    isAvailable: true,
    tags: ['Floor Tiling', 'Waterproofing', 'Masonry'],
    avatarIcon: Icons.grid_view_rounded,
    avatarGradient: [Color(0xFFDC2626), Color(0xFF991B1B)],
  ),
  CaregiverPerson(
    name: 'Nimali Jayasinghe',
    role: 'Registered Home Nurse & Healthcare Aide',
    category: 'Caregiving',
    rating: 4.95,
    reviewsCount: 210,
    experience: '10+ yrs exp',
    location: 'Colombo 07',
    rate: 'LKR 4,800/session',
    isAvailable: true,
    tags: ['Verified', 'RN Licensed', 'Post-Op Care'],
    avatarIcon: Icons.volunteer_activism_rounded,
    avatarGradient: [Color(0xFF3A506B), Color(0xFF1B4D27)],
  ),
  CaregiverPerson(
    name: 'Pradeep Silva',
    role: 'Custom & Specialized Home Solutions',
    category: 'Other',
    rating: 4.85,
    reviewsCount: 44,
    experience: '6+ yrs exp',
    location: 'Colombo 05',
    rate: 'LKR 3,500/session',
    isAvailable: true,
    tags: ['Custom Tasks', 'Multi-skilled', 'Verified'],
    avatarIcon: Icons.category_rounded,
    avatarGradient: [Color(0xFF6D4C41), Color(0xFF3E2723)],
  ),
];


class PeoplesPage extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onNavigateTab;
  final String? initialCategory;

  const PeoplesPage({
    super.key,
    this.showBottomNav = true,
    this.onNavigateTab,
    this.initialCategory,
  });

  @override
  State<PeoplesPage> createState() => _PeoplesPageState();
}

class _PeoplesPageState extends State<PeoplesPage>
    with SingleTickerProviderStateMixin {
  int _navIndex = 1; // Peoples tab is index 1
  late String _selectedCategory;
  String _searchQuery = '';

  late final Set<String> _requestedCaregivers = {};

  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final TextEditingController _searchCtrl = TextEditingController();

  static const List<String> _defaultCategories = [
    'All',
    'Plumbing',
    'Electrical',
    'Carpentry',
    'Painting',
    'Cleaning',
    'Gardening',
    'AC Services',
    'Appliance Repair',
    'Masonry & Tiling',
    'Caregiving',
    'Other',
  ];

  List<String> _categories = List<String>.from(_defaultCategories);

  List<CaregiverPerson> _liveCaregivers = [];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? 'All';
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    _fetchLiveCategories();
    _fetchLiveProviders();
  }

  Future<void> _fetchLiveCategories() async {
    try {
      final res = await ApiClient.instance.get('/services/categories', authenticated: false);
      if (res.isSuccess && res.data is List) {
        final names = <String>['All'];
        for (final item in (res.data as List)) {
          if (item is Map) {
            final name = (item['name'] ?? '').toString().trim();
            if (name.isNotEmpty && !names.any((e) => e.toLowerCase() == name.toLowerCase())) {
              names.add(name);
            }
          }
        }
        // Include any provider categories already loaded
        for (final p in _liveCaregivers) {
          final c = p.category.trim();
          if (c.isNotEmpty && !names.any((e) => e.toLowerCase() == c.toLowerCase())) {
            names.add(c);
          }
        }
        // Keep default service categories if backend returned none
        if (names.length <= 1) {
          names
            ..clear()
            ..addAll(_defaultCategories);
        }
        String resolvedSelected = _selectedCategory;
        if (resolvedSelected != 'All' &&
            !names.any((e) => e.toLowerCase() == resolvedSelected.toLowerCase())) {
          final selCanon = _detectCategory('', resolvedSelected).toLowerCase();
          final matched = names.firstWhere(
            (e) => _detectCategory('', e).toLowerCase() == selCanon,
            orElse: () => '',
          );
          if (matched.isNotEmpty) {
            resolvedSelected = matched;
          } else {
            names.add(resolvedSelected);
          }
        }
        if (mounted) {
          setState(() {
            _categories = names;
            _selectedCategory = resolvedSelected;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _refreshAllData() async {
    await Future.wait([
      _fetchLiveCategories(),
      _fetchLiveProviders(),
    ]);
  }

  Future<void> _fetchLiveProviders() async {
    try {
      final res = await ApiClient.instance.get('/profiles/providers', authenticated: false);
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
            final rate = (item['hourly_rate'] as num?)?.toDouble() ?? 3500.0;
            final profileId = item['profile_id']?.toString();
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

            final isBusy = item['is_busy'] == true;
            final busyReason = item['busy_reason']?.toString();
            final availStatus = item['availability_status']?.toString() ?? (isBusy ? 'Busy' : 'Free');

            final rawCat = (item['category']?.toString() ?? '').trim();
            final dbCategory = rawCat.isNotEmpty
                ? rawCat
                : _detectCategory(headline, rawCat);

            parsed.add(
              CaregiverPerson(
                profileId: profileId,
                name: name,
                role: headline,
                category: dbCategory,
                rating: rating,
                reviewsCount: reviewCount,
                experience: '$yearsExp+ yrs exp',
                location: city,
                rate: 'LKR ${rate.toStringAsFixed(0)}/session',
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
          final updatedCats = List<String>.from(_categories);
          for (final p in parsed) {
            final c = p.category.trim();
            if (c.isNotEmpty && !updatedCats.any((e) => e.toLowerCase() == c.toLowerCase())) {
              updatedCats.add(c);
            }
          }
          setState(() {
            _liveCaregivers = parsed;
            _categories = updatedCats;
          });
        }
      }
    } catch (_) {}
  }

  static String _detectCategory(String headline, [String? rawCategory]) {
    final combined = '${rawCategory ?? ""} $headline'.toLowerCase();
    if (combined.contains('plumb') || combined.contains('pipe') || combined.contains('leak')) {
      return 'Plumbing';
    }
    if (combined.contains('electr') || combined.contains('wiring') || combined.contains('breaker')) {
      return 'Electrical';
    }
    if (combined.contains('carpenter') || combined.contains('carpentr') || combined.contains('wood') || combined.contains('furniture')) {
      return 'Carpentry';
    }
    if (combined.contains('paint') || combined.contains('color')) {
      return 'Painting';
    }
    if (combined.contains('clean') || combined.contains('housekeep') || combined.contains('maid')) {
      return 'Cleaning';
    }
    if (combined.contains('garden') || combined.contains('lawn') || combined.contains('landscap') || combined.contains('tree')) {
      return 'Gardening';
    }
    if (combined.contains('ac ') || combined.contains('a/c') || combined.contains('air condition') || combined.contains('hvac') || combined.contains('ac service') || combined.contains('ac repair')) {
      return 'AC Services';
    }
    if (combined.contains('appliance') || combined.contains('washing') || combined.contains('fridge') || combined.contains('refrigerator')) {
      return 'Appliance Repair';
    }
    if (combined.contains('mason') || combined.contains('tile') || combined.contains('tiling') || combined.contains('brick')) {
      return 'Masonry & Tiling';
    }
    if (combined.contains('nurse') || combined.contains('medical') || combined.contains('elder') || combined.contains('senior') || combined.contains('baby') || combined.contains('child') || combined.contains('caregiv')) {
      return 'Caregiving';
    }
    if (rawCategory != null && rawCategory.trim().isNotEmpty && rawCategory.trim().toLowerCase() != 'general') {
      return rawCategory.trim();
    }
    return 'Other';
  }

  static IconData _categoryIcon(String text) {
    final s = text.toLowerCase();
    if (s.contains('plumb') || s.contains('pipe')) return Icons.plumbing_rounded;
    if (s.contains('carpenter') || s.contains('wood')) return Icons.carpenter_rounded;
    if (s.contains('electr') || s.contains('wiring')) return Icons.electrical_services_rounded;
    if (s.contains('nurse') || s.contains('medical')) return Icons.medical_services_rounded;
    if (s.contains('elder') || s.contains('senior')) return Icons.elderly_rounded;
    if (s.contains('baby') || s.contains('child')) return Icons.child_care_rounded;
    if (s.contains('clean')) return Icons.cleaning_services_rounded;
    if (s.contains('paint')) return Icons.format_paint_rounded;
    if (s.contains('garden') || s.contains('lawn')) return Icons.yard_rounded;
    if (s.contains('handyman')) return Icons.handyman_rounded;
    return Icons.build_rounded;
  }

  static List<Color> _avatarGradient(String name) {
    final colors = [
      [const Color(0xFF2BAAAA), const Color(0xFF1A3C5E)],
      [const Color(0xFF6C63FF), const Color(0xFF3D35CC)],
      [const Color(0xFFE85D7A), const Color(0xFFCC2B50)],
      [const Color(0xFF1C2541), const Color(0xFF1B4332)],
      [const Color(0xFFD97706), const Color(0xFFB26B00)],
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    } else {
      if (index == _navIndex) return;
      if (index == 0) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      } else if (index == 3) {
        Navigator.pushNamed(context, AppRoutes.profile);
      } else {
        setState(() => _navIndex = index);
      }
    }
  }

  List<CaregiverPerson> get _filteredCaregivers {
    final base = _liveCaregivers;
    final selectedCanonical = _selectedCategory == 'All'
        ? 'All'
        : _detectCategory('', _selectedCategory);
    return base.where((c) {
      final selLower = _selectedCategory.toLowerCase().trim();
      final selCanonLower = selectedCanonical.toLowerCase().trim();
      final catLower = c.category.toLowerCase().trim();
      final catCanonLower = _detectCategory('', c.category).toLowerCase().trim();
      final matchesCategory = _selectedCategory == 'All' ||
          catLower == selLower ||
          catLower == selCanonLower ||
          catCanonLower == selCanonLower;
      final matchesSearch = _searchQuery.isEmpty ||
          c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.role.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.location.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final list = _filteredCaregivers;

        return Scaffold(
          backgroundColor: _kBg,
          extendBody: true,
          body: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: RefreshIndicator(
                      color: _kHeaderGreen,
                      onRefresh: _refreshAllData,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                        SliverToBoxAdapter(child: _buildHeroBanner()),
                    SliverToBoxAdapter(child: _buildSearchBar()),
                    SliverToBoxAdapter(child: _buildCategoryFilter()),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Available Service Providers (${list.length})',
                              style: TextStyle(
                                color: _kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Sort: Rating',
                                  style: TextStyle(
                                    color: _kSubtext,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: _kSubtext,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
              if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 54, color: _kSubtext),
                        const SizedBox(height: 12),
                        Text(
                          'No service providers found',
                          style: TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try searching for another specialty or name',
                          style: TextStyle(color: _kSubtext, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final person = list[index];
                        final isReq = _requestedCaregivers.contains(person.name);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _CaregiverCard(
                            caregiver: person,
                            isRequested: isReq,
                            onTap: () async {
                              final res = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CaregiverDetailPage(
                                    caregiver: person,
                                    isRequested: isReq,
                                  ),
                                ),
                              );
                              if (res == true) {
                                setState(() {
                                  _requestedCaregivers.add(person.name);
                                });
                              }
                            },
                          ),
                        );
                      },
                      childCount: list.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
        ),
      ],
    ),
  ),
),
      bottomNavigationBar: widget.showBottomNav
          ? WaterDropNavBar(
              currentIndex: _navIndex,
              onTap: _onNavTap,
            )
          : null,
    );
      },
    );
  }


  // ── Top Header ──────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeaderGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else if (widget.onNavigateTab != null) {
                    widget.onNavigateTab!(0);
                  } else {
                    Navigator.pushReplacementNamed(context, AppRoutes.home);
                  }
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              Text(
                _selectedCategory == 'All'
                    ? 'Service Provider Team'
                    : '$_selectedCategory Providers',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Hero Banner with image.png ─────────────────────────────
  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      height: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'lib/images/header1.jpeg',
            fit: BoxFit.cover,
            alignment: const Alignment(0.35, 0.0),
            errorBuilder: (_, _, _) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0B132B), Color(0xFF1C2541)],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 160, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Connect with Professional\nService Providers',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Find, compare and book trusted experts for your home needs.',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                    color: Color(0xFFD6E6F2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Search Bar Section ─────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ThemeService.instance.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: _kSubtext, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search service provider by name or role...',
                hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: TextStyle(color: _kText, fontSize: 13),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchCtrl.clear();
                setState(() => _searchQuery = '');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.close_rounded, size: 18, color: _kSubtext),
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.tune_rounded, color: _kSubtext, size: 20),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'plumbing':
      case 'plumber':
        return Icons.plumbing_rounded;
      case 'electrical':
      case 'electrician':
        return Icons.bolt_rounded;
      case 'carpentry':
      case 'carpenter':
        return Icons.carpenter_rounded;
      case 'painting':
      case 'painter':
        return Icons.format_paint_rounded;
      case 'cleaning':
      case 'cleaner':
      case 'house cleaner':
        return Icons.auto_awesome_rounded;
      case 'gardening':
      case 'gardener':
        return Icons.eco_rounded;
      case 'ac services':
      case 'ac':
        return Icons.ac_unit_rounded;
      case 'appliance repair':
      case 'appliance':
        return Icons.local_laundry_service_rounded;
      case 'masonry & tiling':
      case 'masonry':
      case 'tiling':
        return Icons.grid_view_rounded;
      case 'caregiving':
      case 'home nurse':
      case 'elderly care':
      case 'baby care':
        return Icons.volunteer_activism_rounded;
      case 'other':
        return Icons.category_rounded;
      default:
        return Icons.handyman_rounded;
    }
  }

  // ── Category filter chips ─────────────────────────────────
  Widget _buildCategoryFilter() {
    final isDark = ThemeService.instance.isDarkMode;
    final unselectedBg = isDark ? const Color(0xFF1C2541) : Colors.white;
    final unselectedBorder = isDark ? const Color(0xFF3A506B) : const Color(0xFFE2E8F0);
    final unselectedIconColor = isDark ? const Color(0xFF5BC0DE) : _kHeaderGreen;
    final unselectedTextColor = isDark ? Colors.white : _kText;

    return Container(
      height: 44,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, s) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = _categories[i];
          final selected = cat == _selectedCategory;
          final isAll = cat == 'All';
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? _kHeaderGreen : unselectedBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? _kHeaderGreen : unselectedBorder,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? _kHeaderGreen.withValues(alpha: 0.25)
                        : Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isAll) ...[
                    Icon(
                      _getCategoryIcon(cat),
                      size: 16,
                      color: selected ? Colors.white : unselectedIconColor,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    cat,
                    style: TextStyle(
                      color: selected ? Colors.white : unselectedTextColor,
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Caregiver Card
// ─────────────────────────────────────────────
class _CaregiverCard extends StatelessWidget {
  final CaregiverPerson caregiver;
  final bool isRequested;
  final VoidCallback onTap;

  const _CaregiverCard({
    required this.caregiver,
    required this.isRequested,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = caregiver;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _kPrimary.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row: Avatar + Info + Available badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar with online status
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
                        color: c.isAvailable ? _kGreenActive : _kSubtext,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),

                // Name, Role & Location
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
                            const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF5BC0DE)),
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
                            style: TextStyle(color: _kSubtext, fontSize: 11),
                          ),
                        ],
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            const Divider(height: 1, color: Color(0xFFE8EEF3)),
            const SizedBox(height: 12),

            // Bottom Action Row: Location + Chat Icon + Dynamic Requested / Book Care Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(
                      c.location,
                      style: TextStyle(
                        color: _kSubtext,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isRequested ? const Color(0xFF1A3C5E) : _kHeaderGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: Icon(
                    isRequested ? Icons.visibility_rounded : Icons.calendar_month_rounded,
                    size: 14,
                  ),
                  label: Text(
                    isRequested ? 'View' : 'Book Care',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
