import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/bottom_nav_bar.dart';
import '../components/services_section.dart';
import 'peoples_page.dart';
import 'schedule_page.dart';
import 'profile_page.dart';

// ─────────────────────────────────────────────
//  Design tokens (light theme)
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);

// ─────────────────────────────────────────────
//  Service Count Data for All 10 Services
// ─────────────────────────────────────────────
class _ServiceCountItem {
  final String title, subtitle, count;
  final IconData icon;
  final Color bg, fg;

  const _ServiceCountItem({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.icon,
    required this.bg,
    required this.fg,
  });
}

const List<_ServiceCountItem> _kServiceCountsList = [
  _ServiceCountItem(
    title: 'Home Cleaning',
    subtitle: 'Dusting & Housekeeping',
    count: '142 Registered',
    icon: Icons.cleaning_services_rounded,
    bg: Color(0xFFE8F8F8),
    fg: Color(0xFF2BAAAA),
  ),
  _ServiceCountItem(
    title: 'Deep Cleaning',
    subtitle: 'Full House Sanitization',
    count: '98 Registered',
    icon: Icons.sanitizer_rounded,
    bg: Color(0xFFEEECFF),
    fg: Color(0xFF6C63FF),
  ),
  _ServiceCountItem(
    title: 'Kitchen Cleaning',
    subtitle: 'Stove & Sink Degrease',
    count: '116 Registered',
    icon: Icons.kitchen_rounded,
    bg: Color(0xFFFFECEF),
    fg: Color(0xFFE85D7A),
  ),
  _ServiceCountItem(
    title: 'Bathroom Cleaning',
    subtitle: 'Tile Scrubbing & Disinfect',
    count: '84 Registered',
    icon: Icons.bathtub_rounded,
    bg: Color(0xFFFFF4E4),
    fg: Color(0xFFE09000),
  ),
  _ServiceCountItem(
    title: 'Sofa Cleaning',
    subtitle: 'Steam Upholstery Care',
    count: '73 Registered',
    icon: Icons.chair_rounded,
    bg: Color(0xFFE9F5EC),
    fg: Color(0xFF2E7D45),
  ),
  _ServiceCountItem(
    title: 'Carpet Cleaning',
    subtitle: 'Rug Shampoo & Vacuum',
    count: '65 Registered',
    icon: Icons.layers_rounded,
    bg: Color(0xFFF3E5F5),
    fg: Color(0xFF8E24AA),
  ),
  _ServiceCountItem(
    title: 'Mattress Cleaning',
    subtitle: 'Dust Mite Extraction',
    count: '52 Registered',
    icon: Icons.bed_rounded,
    bg: Color(0xFFE0F7FA),
    fg: Color(0xFF00838F),
  ),
  _ServiceCountItem(
    title: 'Window Cleaning',
    subtitle: 'Glass & Frame Wiping',
    count: '44 Registered',
    icon: Icons.window_rounded,
    bg: Color(0xFFFFF8E1),
    fg: Color(0xFFF57F17),
  ),
  _ServiceCountItem(
    title: 'Office Cleaning',
    subtitle: 'Workstation & Desk Clean',
    count: '89 Registered',
    icon: Icons.corporate_fare_rounded,
    bg: Color(0xFFE8EAF6),
    fg: Color(0xFF3F51B5),
  ),
  _ServiceCountItem(
    title: 'Move-in / Move-out',
    subtitle: 'Empty Property Handover',
    count: '110 Registered',
    icon: Icons.local_shipping_rounded,
    bg: Color(0xFFEFEBE9),
    fg: Color(0xFF6D4C41),
  ),
];

// ─────────────────────────────────────────────
//  Upcoming service bookings data
// ─────────────────────────────────────────────
class _Task {
  final String title, time, status, subtitle;
  final IconData icon;
  final Color color;
  const _Task(this.icon, this.title, this.subtitle, this.time, this.status, this.color);
}

const _kTasks = [
  _Task(Icons.sanitizer_rounded, 'Deep Cleaning Service', 'Whole House Sanitization & Scrub', '10:00 AM Today', 'Confirmed', Color(0xFF2D6A4F)),
  _Task(Icons.chair_rounded, 'Sofa & Upholstery Steam', 'Living Room 3-Seater Set', '2:30 PM Today', 'In Progress', Color(0xFF2BAAAA)),
  _Task(Icons.local_shipping_rounded, 'Move-in Deep Clean', 'Full Villa Pre-Handover Clean', '9:00 AM Tomorrow', 'Scheduled', Color(0xFF6C63FF)),
  _Task(Icons.kitchen_rounded, 'Kitchen Cleaning', 'Stove, Oven & Sink Degreasing', '4:00 PM Tomorrow', 'Scheduled', Color(0xFFE09000)),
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
      ),
    );
  }

  Widget _buildHomeBody() {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: CustomScrollView(
          slivers: [
            _buildSliverHeader(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: ServicesSection(
                  onActionTap: () => setState(() => _navIndex = 1),
                  onServiceTap: (s) => setState(() => _navIndex = 1),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildCountsSection()),
            SliverToBoxAdapter(child: _buildTasksSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  // ── Sliver hero header ─────────────────────────────
  Widget _buildSliverHeader() {
    return SliverToBoxAdapter(
      child: Container(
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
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
                const Text(
                  'Hello, Member!',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Colombo, Sri Lanka',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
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
                const SizedBox(height: 22),
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      const Icon(Icons.search_rounded, color: _kSubtext, size: 20),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search home cleaning & care services...',
                            hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: TextStyle(color: _kText, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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

  // ── Active Service Bookings Section ────────────────────────────
  Widget _buildTasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Active & Scheduled Bookings', 'View history'),
        const SizedBox(height: 14),
        ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _kTasks.length,
          separatorBuilder: (_, s) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _TaskTile(task: _kTasks[i]),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, String action) => Padding(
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
            Text(
              action,
              style: const TextStyle(
                color: _kHeaderGreen,
                fontSize: 13,
                fontWeight: FontWeight.w600,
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: item.fg.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.count,
                    style: TextStyle(
                      color: item.fg,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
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
//  Task / Booking Tile
// ─────────────────────────────────────────────
class _TaskTile extends StatelessWidget {
  final _Task task;
  const _TaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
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
              color: task.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(task.icon, color: task.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  task.subtitle,
                  style: const TextStyle(
                    color: _kSubtext,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                task.time,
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
                  color: task.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  task.status,
                  style: TextStyle(
                    color: task.color,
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
