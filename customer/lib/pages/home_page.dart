import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/bottom_nav_bar.dart';
import '../components/services_section.dart';
import '../components/search_bar.dart';
import '../routes/app_routes.dart';
import '../services/booking_service.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import '../services/inbox_service.dart';
import '../services/sos_service.dart';
import '../services/language_service.dart';
import '../components/sos_safety_sheet.dart';
import '../components/language_selection_dialog.dart';
import '../components/quotations_modal.dart';
import 'peoples_page.dart';
import 'schedule_page.dart';
import 'profile_page.dart';
import 'active_bookings_page.dart';

// ─────────────────────────────────────────────
//  Design tokens (light theme)
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);

// ─────────────────────────────────────────────
//  Service Category Data for All 10 Services
// ─────────────────────────────────────────────
class _ServiceCountItem {
  final String title, subtitle;
  final IconData icon;
  final Color bg, fg;

  const _ServiceCountItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bg,
    required this.fg,
  });
}

const List<_ServiceCountItem> _kServiceCountsList = [
  _ServiceCountItem(
    title: 'Home Cleaning',
    subtitle: 'Dusting & Housekeeping',
    icon: Icons.cleaning_services_rounded,
    bg: Color(0xFFE8F8F8),
    fg: Color(0xFF2BAAAA),
  ),
  _ServiceCountItem(
    title: 'Deep Cleaning',
    subtitle: 'Full House Sanitization',
    icon: Icons.sanitizer_rounded,
    bg: Color(0xFFEEECFF),
    fg: Color(0xFF6C63FF),
  ),
  _ServiceCountItem(
    title: 'Kitchen Cleaning',
    subtitle: 'Stove & Sink Degrease',
    icon: Icons.kitchen_rounded,
    bg: Color(0xFFFFECEF),
    fg: Color(0xFFE85D7A),
  ),
  _ServiceCountItem(
    title: 'Bathroom Cleaning',
    subtitle: 'Tile Scrubbing & Disinfect',
    icon: Icons.bathtub_rounded,
    bg: Color(0xFFFFF4E4),
    fg: Color(0xFFE09000),
  ),
  _ServiceCountItem(
    title: 'Sofa Cleaning',
    subtitle: 'Steam Upholstery Care',
    icon: Icons.chair_rounded,
    bg: Color(0xFFE9F5EC),
    fg: Color(0xFF2E7D45),
  ),
  _ServiceCountItem(
    title: 'Carpet Cleaning',
    subtitle: 'Rug Shampoo & Vacuum',
    icon: Icons.layers_rounded,
    bg: Color(0xFFF3E5F5),
    fg: Color(0xFF8E24AA),
  ),
  _ServiceCountItem(
    title: 'Mattress Cleaning',
    subtitle: 'Dust Mite Extraction',
    icon: Icons.bed_rounded,
    bg: Color(0xFFE0F7FA),
    fg: Color(0xFF00838F),
  ),
  _ServiceCountItem(
    title: 'Window Cleaning',
    subtitle: 'Glass & Frame Wiping',
    icon: Icons.window_rounded,
    bg: Color(0xFFFFF8E1),
    fg: Color(0xFFF57F17),
  ),
  _ServiceCountItem(
    title: 'Office Cleaning',
    subtitle: 'Workstation & Desk Clean',
    icon: Icons.corporate_fare_rounded,
    bg: Color(0xFFE8EAF6),
    fg: Color(0xFF3F51B5),
  ),
  _ServiceCountItem(
    title: 'Move-in / Move-out',
    subtitle: 'Empty Property Handover',
    icon: Icons.local_shipping_rounded,
    bg: Color(0xFFEFEBE9),
    fg: Color(0xFF6D4C41),
  ),
];


// ─────────────────────────────────────────────
//  HomePage Widget
// ─────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _navIndex = 0;
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!UserService.instance.hasProfile && mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.veryFirst);
      }
      // Fetch live customer posts & bookings from FastAPI backend
      PostService.instance.fetchPosts();
      BookingService.instance.fetchBookings();
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      extendBody: true,
      body: IndexedStack(
        index: _navIndex,
        children: [
          _buildHomeBody(),
          PeoplesPage(
            showBottomNav: false,
            onNavigateTab: (i) => setState(() => _navIndex = i),
          ),
          SchedulePage(
            showBottomNav: false,
            onNavigateTab: (i) => setState(() => _navIndex = i),
          ),
          ProfilePage(
            showBottomNav: false,
            onNavigateTab: (i) => setState(() => _navIndex = i),
          ),
        ],
      ),
      bottomNavigationBar: WaterDropNavBar(
        currentIndex: _navIndex,
        onTap: (i) => setState(() => _navIndex = i),
        onPlusTap: _onPlusAction,
      ),
    );
  }

  void _onPlusAction() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF2D6A4F).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.post_add_rounded, color: Color(0xFF2D6A4F)),
              ),
              title: const Text('Add post', style: TextStyle(fontWeight: FontWeight.w600, color: _kText)),
              subtitle: const Text('Create a new care request or update', style: TextStyle(fontSize: 12, color: _kSubtext)),
              trailing: const Icon(Icons.chevron_right_rounded, color: _kSubtext),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, AppRoutes.addPost);
              },
            ),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF2BAAAA).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.flash_on_rounded, color: Color(0xFF2BAAAA)),
              ),
              title: const Text('quick booking', style: TextStyle(fontWeight: FontWeight.w600, color: _kText)),
              subtitle: const Text('Instantly schedule care assistance', style: TextStyle(fontSize: 12, color: _kSubtext)),
              trailing: const Icon(Icons.chevron_right_rounded, color: _kSubtext),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, AppRoutes.quickBooking);
              },
            ),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2B66).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shield_outlined, color: Color(0xFFFF2B66)),
              ),
              title: const Text('In-App SOS Protection', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFD90429))),
              subtitle: const Text('Broadcast live GPS location & alert 119/contacts', style: TextStyle(fontSize: 12, color: _kSubtext)),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFFF2B66)),
              onTap: () {
                Navigator.pop(ctx);
                SosSafetySheet.show(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: ServicesSection(
                        onActionTap: () => setState(() => _navIndex = 1),
                        onServiceTap: (s) => setState(() => _navIndex = 1),
                      ),
                    ),
                    _buildSafetyProtectionBanner(),
                    _buildCountsSection(),
                    _buildRecentPostsSection(),
                    _buildTasksSection(),
                    const SizedBox(height: 110),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Fixed hero header ─────────────────────────────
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.inbox),
                      child: AnimatedBuilder(
                        animation: InboxService.instance,
                        builder: (context, _) {
                          final unread = InboxService.instance.unreadCount;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                              ),
                              if (unread > 0)
                                Positioned(
                                  top: -3,
                                  right: -3,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF2B66),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: _kHeaderGreen, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        unread > 99 ? '99+' : '$unread',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    AnimatedBuilder(
                      animation: BookingService.instance,
                      builder: (context, _) {
                        final activeBooking = SosService.instance.activeBookedProvider;
                        if (activeBooking == null) {
                          return const SizedBox.shrink();
                        }
                        return GestureDetector(
                          onTap: () => SosSafetySheet.show(context, booking: activeBooking),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD90429),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF2B66).withValues(alpha: 0.45),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.shield_rounded, color: Colors.white, size: 15),
                                const SizedBox(width: 4),
                                Text(
                                  'SOS • ${activeBooking.caregiverName.split(' ').first}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    GestureDetector(
                      onTap: () => LanguageSelectionModal.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.language_rounded, color: Colors.white, size: 16),
                            const SizedBox(width: 5),
                            Text(
                              LanguageService.instance.currentLanguage.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _navIndex = 3),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AnimatedBuilder(
                  animation: UserService.instance,
                  builder: (context, _) {
                    final user = UserService.instance.profile;
                    final displayName = user.fullName.trim().isNotEmpty
                        ? 'Hello, ${user.fullName.trim()}!'
                        : 'Hello, Member!';
                    final locationText = (user.city.trim().isNotEmpty || user.hometown.trim().isNotEmpty)
                        ? '${user.city.trim().isNotEmpty ? user.city.trim() : user.hometown.trim()}, Sri Lanka'
                        : 'Colombo, Sri Lanka';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                locationText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 16),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                const CareSearchBar(),
              ],
            ),
          ),
        ),
      );
  }

  // ── In-App Safety & Active Booking Protection Banner ───────────────
  Widget _buildSafetyProtectionBanner() {
    return AnimatedBuilder(
      animation: BookingService.instance,
      builder: (context, _) {
        final activeBookings = BookingService.instance.bookings
            .where((b) => b.status == 'In Progress' || b.status == 'Confirmed')
            .toList();

        if (activeBookings.isEmpty) {
          return const SizedBox.shrink();
        }

        final current = activeBookings.first;

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFCDD2), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.shield_rounded, color: Color(0xFFD90429), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E7D45),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Active Pro: ${current.caregiverName}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _kText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Live HomeEase SOS Protection Active',
                      style: TextStyle(fontSize: 11, color: _kSubtext),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => SosSafetySheet.show(context, booking: current),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD90429),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Horizontally Swipable "Counts" Section ───────────────────────
  Widget _buildCountsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Counts',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _navIndex = 1),
                  child: const Row(
                    children: [
                      Text(
                        'See all (10)',
                        style: TextStyle(
                          color: _kHeaderGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios_rounded, color: _kHeaderGreen, size: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 125,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _kServiceCountsList.length,
              separatorBuilder: (_, s) => const SizedBox(width: 14),
              itemBuilder: (ctx, i) {
                final item = _kServiceCountsList[i];
                return _CountCard(
                  item: item,
                  onTap: () => setState(() => _navIndex = 1),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Recent Care Posts Section ────────────────────────────
  Widget _buildRecentPostsSection() {
    return AnimatedBuilder(
      animation: PostService.instance,
      builder: (context, _) {
        final posts = PostService.instance.posts;

        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                'Care Requests & Posts',
                posts.isEmpty ? 'Add Post' : 'Add Post (${posts.length})',
                onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
              ),
              const SizedBox(height: 14),
              if (posts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _kCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _kHeaderGreen.withValues(alpha: 0.22),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _kHeaderGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.post_add_rounded,
                              color: _kHeaderGreen,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Post a Care Need',
                                  style: TextStyle(
                                    color: _kText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Need a plumber, nurse, or carpenter? Tap to add.',
                                  style: TextStyle(
                                    color: _kSubtext,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _kHeaderGreen.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: _kHeaderGreen,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 175,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: posts.length,
                    separatorBuilder: (_, s) => const SizedBox(width: 14),
                    itemBuilder: (ctx, i) {
                      final post = posts[i];
                      return _PostCard(post: post);
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── Active Service Bookings Section ────────────────────────────
  Widget _buildTasksSection() {
    return AnimatedBuilder(
      animation: BookingService.instance,
      builder: (context, _) {
        final bookings = BookingService.instance.bookings;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Active & Scheduled Bookings',
              'See all (${bookings.length})',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActiveBookingsPage()),
                );
              },
            ),
            const SizedBox(height: 14),
            if (bookings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ActiveBookingsPage()),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.calendar_month_outlined, size: 38, color: _kSubtext.withValues(alpha: 0.7)),
                        const SizedBox(height: 8),
                        const Text(
                          'No Active Bookings',
                          style: TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _kSubtext,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bookings.length,
                separatorBuilder: (_, s) => const SizedBox(height: 10),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ActiveBookingsPage()),
                    );
                  },
                  child: _BookingTile(booking: bookings[i]),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _sectionHeader(String title, String action, {VoidCallback? onTap}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _kText,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            GestureDetector(
              onTap: onTap,
              child: Text(
                action,
                style: const TextStyle(
                  color: _kHeaderGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────
//  Count Card Component (Swipable)
// ─────────────────────────────────────────────
class _CountCard extends StatelessWidget {
  final _ServiceCountItem item;
  final VoidCallback onTap;

  const _CountCard({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: item.bg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(item.icon, color: item.fg, size: 20),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: item.fg, size: 12),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    color: _kSubtext,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Booking Tile Component
// ─────────────────────────────────────────────
class _BookingTile extends StatelessWidget {
  final Booking booking;
  const _BookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    if (booking.status == 'Requested') {
      statusColor = const Color(0xFFE09000);
    } else if (booking.status == 'Confirmed') {
      statusColor = const Color(0xFF2D6A4F);
    } else if (booking.status == 'Cancelled') {
      statusColor = Colors.redAccent;
    } else {
      statusColor = const Color(0xFF2BAAAA);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(booking.icon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.serviceTitle,
                  style: const TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${booking.caregiverName} • ${booking.category}',
                  style: const TextStyle(
                    color: _kSubtext,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                booking.dateTime.split('•').first.trim(),
                style: const TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  booking.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Post Card Component (Swipable)
// ─────────────────────────────────────────────
class _PostCard extends StatelessWidget {
  final CarePost post;

  const _PostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final isAccepted = post.status == 'accepted';

    return GestureDetector(
      onTap: () => showQuotationsModal(context, post),
      child: Container(
        width: 285,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isAccepted ? const Color(0xFF52B788) : const Color(0xFFEAEFF5),
            width: isAccepted ? 1.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Category Chip & Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: post.categoryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(post.icon, size: 14, color: post.categoryColor),
                      const SizedBox(width: 6),
                      Text(
                        post.whoNeed,
                        style: TextStyle(
                          color: post.categoryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isAccepted ? const Color(0xFFE9F5EC) : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isAccepted ? 'Booked' : 'Open',
                    style: TextStyle(
                      color: isAccepted ? const Color(0xFF1B5E20) : const Color(0xFF2E7D45),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            // Title
            Text(
              post.title,
              style: const TextStyle(
                color: _kText,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // Location
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    post.location,
                    style: const TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Date & Time Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_month_outlined, size: 12, color: _kHeaderGreen),
                      const SizedBox(width: 4),
                      Text(
                        post.formattedDate,
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.access_time_rounded, size: 12, color: _kHeaderGreen),
                      const SizedBox(width: 4),
                      Text(
                        post.time,
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Action Pill: View Quotations
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              decoration: BoxDecoration(
                color: _kHeaderGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.request_quote_rounded, size: 14, color: _kHeaderGreen),
                  const SizedBox(width: 6),
                  Text(
                    isAccepted
                        ? 'Confirmed Booking'
                        : post.quotationsCount > 0
                            ? 'Quotations (${post.quotationsCount})'
                            : 'View Quotations',
                    style: const TextStyle(
                      color: _kHeaderGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: _kHeaderGreen),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

