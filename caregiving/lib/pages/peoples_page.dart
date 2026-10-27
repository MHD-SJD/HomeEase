import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/api_client.dart';
import 'caregiver_detail_page.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kPrimary     = Color(0xFF1A3C5E);
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGold        = Color(0xFFE09000);
const _kGreenActive = Color(0xFF2E7D45);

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
  });
}

const kCaregiversList = [
  CaregiverPerson(
    name: 'Sanduni Fernando',
    role: 'Senior Home Cleaning Specialist',
    category: 'Home Cleaning',
    rating: 4.9,
    reviewsCount: 142,
    experience: '7+ yrs exp',
    location: 'Colombo 03',
    rate: 'LKR 3,500/session',
    isAvailable: true,
    tags: ['Verified', 'Dusting & Mopping', 'Housekeeping'],
    avatarIcon: Icons.cleaning_services_rounded,
    avatarGradient: [Color(0xFF2BAAAA), Color(0xFF1A3C5E)],
  ),
  CaregiverPerson(
    name: 'Dr. Anoma Jayasinghe',
    role: 'Deep Cleaning & Sanitization Expert',
    category: 'Deep Cleaning',
    rating: 5.0,
    reviewsCount: 98,
    experience: '12+ yrs exp',
    location: 'Nugegoda',
    rate: 'LKR 7,500/session',
    isAvailable: true,
    tags: ['Stain Removal', 'Sanitization', 'Heavy Duty'],
    avatarIcon: Icons.sanitizer_rounded,
    avatarGradient: [Color(0xFF6C63FF), Color(0xFF3D35CC)],
  ),
  CaregiverPerson(
    name: 'Kamal Perera',
    role: 'Kitchen & Appliance Deep Cleaner',
    category: 'Kitchen Cleaning',
    rating: 4.8,
    reviewsCount: 116,
    experience: '5+ yrs exp',
    location: 'Rajagiriya',
    rate: 'LKR 4,200/session',
    isAvailable: true,
    tags: ['Degreasing', 'Stove & Sink', 'Oven Clean'],
    avatarIcon: Icons.kitchen_rounded,
    avatarGradient: [Color(0xFFE85D7A), Color(0xFFCC2B50)],
  ),
  CaregiverPerson(
    name: 'Dilani Silva',
    role: 'Bathroom & Tile Scrubbing Specialist',
    category: 'Bathroom Cleaning',
    rating: 4.9,
    reviewsCount: 84,
    experience: '4+ yrs exp',
    location: 'Dehiwala',
    rate: 'LKR 3,200/session',
    isAvailable: true,
    tags: ['Tile Scrubbing', 'Disinfection', 'Shower Clean'],
    avatarIcon: Icons.bathtub_rounded,
    avatarGradient: [Color(0xFFE09000), Color(0xFFCC7A00)],
  ),
  CaregiverPerson(
    name: 'Ruwan Rathnayake',
    role: 'Sofa & Upholstery Steam Cleaner',
    category: 'Sofa Cleaning',
    rating: 4.95,
    reviewsCount: 73,
    experience: '8+ yrs exp',
    location: 'Colombo 07',
    rate: 'LKR 4,800/session',
    isAvailable: true,
    tags: ['Steam Clean', 'Leather Care', 'Fabric Rehab'],
    avatarIcon: Icons.chair_rounded,
    avatarGradient: [Color(0xFF2E7D45), Color(0xFF1B4D27)],
  ),
  CaregiverPerson(
    name: 'Nadeesha Wickramasinghe',
    role: 'Carpet & Rug Shampoo Technician',
    category: 'Carpet Cleaning',
    rating: 4.85,
    reviewsCount: 65,
    experience: '6+ yrs exp',
    location: 'Mount Lavinia',
    rate: 'LKR 3,800/session',
    isAvailable: true,
    tags: ['Deep Vacuuming', 'Shampooing', 'Odor Control'],
    avatarIcon: Icons.layers_rounded,
    avatarGradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  ),
  CaregiverPerson(
    name: 'Mahesh Gunawardena',
    role: 'Mattress Extraction & Dust Mite Specialist',
    category: 'Mattress Cleaning',
    rating: 4.9,
    reviewsCount: 52,
    experience: '5+ yrs exp',
    location: 'Battaramulla',
    rate: 'LKR 4,000/session',
    isAvailable: true,
    tags: ['Dust Mite Extraction', 'Sanitization', 'Allergy Care'],
    avatarIcon: Icons.bed_rounded,
    avatarGradient: [Color(0xFF00838F), Color(0xFF004D40)],
  ),
  CaregiverPerson(
    name: 'Priyani Cooray',
    role: 'Glass & Window Cleaning Specialist',
    category: 'Window Cleaning',
    rating: 4.88,
    reviewsCount: 44,
    experience: '4+ yrs exp',
    location: 'Kotte',
    rate: 'LKR 2,800/session',
    isAvailable: true,
    tags: ['Glass Polishing', 'Frame Wiping', 'High Window'],
    avatarIcon: Icons.window_rounded,
    avatarGradient: [Color(0xFFF57F17), Color(0xFFE65100)],
  ),
  CaregiverPerson(
    name: 'Sunil Samarasinghe',
    role: 'Commercial Office & Desk Cleaner',
    category: 'Office Cleaning',
    rating: 4.92,
    reviewsCount: 89,
    experience: '9+ yrs exp',
    location: 'Colombo 02',
    rate: 'LKR 8,500/session',
    isAvailable: true,
    tags: ['Workstation Clean', 'Floor Care', 'Trash Removal'],
    avatarIcon: Icons.corporate_fare_rounded,
    avatarGradient: [Color(0xFF3F51B5), Color(0xFF1A237E)],
  ),
  CaregiverPerson(
    name: 'Chathuri Alwis',
    role: 'Move-in / Move-out Property Specialist',
    category: 'Move-in / Move-out',
    rating: 4.97,
    reviewsCount: 110,
    experience: '10+ yrs exp',
    location: 'Nawala',
    rate: 'LKR 9,800/session',
    isAvailable: true,
    tags: ['Empty Property', 'Handover Clean', 'Full Detail'],
    avatarIcon: Icons.local_shipping_rounded,
    avatarGradient: [Color(0xFF6D4C41), Color(0xFF3E2723)],
  ),
];

const _kCaregivers = kCaregiversList;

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

  final List<String> _categories = [
    'All',
    'Home Cleaning',
    'Deep Cleaning',
    'Kitchen Cleaning',
    'Bathroom Cleaning',
    'Sofa Cleaning',
    'Carpet Cleaning',
    'Mattress Cleaning',
    'Window Cleaning',
    'Office Cleaning',
    'Move-in / Move-out',
  ];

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

    _fetchLiveProviders();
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
            final rating = (item['rating'] as num?)?.toDouble() ?? 5.0;
            final reviewCount = (item['review_count'] as num?)?.toInt() ?? 0;
            final yearsExp = (item['years_of_experience'] as num?)?.toInt() ?? 0;
            final rate = (item['hourly_rate'] as num?)?.toDouble() ?? 3500.0;
            final profileId = item['profile_id']?.toString();

            parsed.add(
              CaregiverPerson(
                profileId: profileId,
                name: name,
                role: headline,
                category: _detectCategory(headline),
                rating: rating,
                reviewsCount: reviewCount,
                experience: '$yearsExp+ yrs exp',
                location: city,
                rate: 'LKR ${rate.toStringAsFixed(0)}/session',
                isAvailable: true,
                tags: const ['Verified', 'Top Rated'],
                avatarIcon: _categoryIcon(headline),
                avatarGradient: _avatarGradient(name),
              ),
            );
          }
        }
        if (parsed.isNotEmpty && mounted) {
          setState(() {
            _liveCaregivers = parsed;
          });
        }
      }
    } catch (_) {}
  }

  static String _detectCategory(String headline) {
    final h = headline.toLowerCase();
    if (h.contains('deep clean')) return 'Deep Cleaning';
    if (h.contains('kitchen')) return 'Kitchen Cleaning';
    if (h.contains('bath')) return 'Bathroom Cleaning';
    if (h.contains('clean')) return 'Home Cleaning';
    if (h.contains('plumb')) return 'Plumbing';
    if (h.contains('nurse')) return 'Home Nurse';
    return 'Home Cleaning';
  }

  static IconData _categoryIcon(String headline) {
    final h = headline.toLowerCase();
    if (h.contains('clean')) return Icons.cleaning_services_rounded;
    if (h.contains('kitchen')) return Icons.kitchen_rounded;
    if (h.contains('bath')) return Icons.bathtub_rounded;
    if (h.contains('plumb')) return Icons.plumbing_rounded;
    if (h.contains('nurse')) return Icons.medical_services_rounded;
    return Icons.handyman_rounded;
  }

  static List<Color> _avatarGradient(String name) {
    final colors = [
      [const Color(0xFF2BAAAA), const Color(0xFF1A3C5E)],
      [const Color(0xFF6C63FF), const Color(0xFF3D35CC)],
      [const Color(0xFFE85D7A), const Color(0xFFCC2B50)],
      [const Color(0xFF2D6A4F), const Color(0xFF1B4332)],
      [const Color(0xFFE09000), const Color(0xFFB26B00)],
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
    final base = _liveCaregivers.isNotEmpty ? _liveCaregivers : _kCaregivers;
    return base.where((c) {
      final matchesCategory =
          _selectedCategory == 'All' || c.category == _selectedCategory;
      final matchesSearch = _searchQuery.isEmpty ||
          c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.role.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.location.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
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
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _buildCategoryFilter()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available Caregivers (${list.length})',
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Text(
                        'Sort: Rating',
                        style: TextStyle(
                          color: _kSubtext,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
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
                      children: const [
                        Icon(Icons.search_off_rounded, size: 54, color: _kSubtext),
                        SizedBox(height: 12),
                        Text(
                          'No caregivers found',
                          style: TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 4),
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
  }


  // ── Top Header ──────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeaderGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              children: [
                // Top row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (widget.onNavigateTab != null) {
                          widget.onNavigateTab!(0);
                        } else {
                          Navigator.pushReplacementNamed(context, AppRoutes.home);
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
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
                    const Text(
                      'Service Provider Team',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                      child: Container(
                        width: 40,
                        height: 40,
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
                const SizedBox(height: 20),

                // Search Bar
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      const Icon(Icons.search_rounded, color: _kSubtext, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          decoration: const InputDecoration(
                            hintText: 'Search caregiver by name or role...',
                            hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: const TextStyle(color: _kText, fontSize: 13),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(Icons.close_rounded, size: 18, color: _kSubtext),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  // ── Category filter chips ─────────────────────────────────
  Widget _buildCategoryFilter() {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(top: 18),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, s) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = _categories[i];
          final selected = cat == _selectedCategory;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? _kHeaderGreen : _kCard,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? _kHeaderGreen.withValues(alpha: 0.3)
                        : _kPrimary.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: selected ? Colors.white : _kText,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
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
                              style: const TextStyle(
                                color: _kText,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF2BAAAA)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        c.role,
                        style: const TextStyle(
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
                            '${c.rating} (${c.reviewsCount})',
                            style: const TextStyle(
                              color: _kText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '• ${c.experience}',
                            style: const TextStyle(color: _kSubtext, fontSize: 11),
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
                    const Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(
                      c.location,
                      style: const TextStyle(
                        color: _kSubtext,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEECFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF6C63FF), size: 18),
                    ),
                    const SizedBox(width: 8),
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
          ],
        ),
      ),
    );
  }
}
