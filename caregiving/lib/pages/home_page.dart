import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';

// ─────────────────────────────────────────────
//  Design tokens  (image-inspired light theme)
// ─────────────────────────────────────────────
const _kBg       = Color(0xFFF4F7FB);
const _kCard     = Colors.white;
const _kPrimary  = Color(0xFF1A3C5E);
const _kAccent   = Color(0xFF3ECFCF);
const _kText     = Color(0xFF1A3C5E);
const _kSubtext  = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F); // dark forest green like the image

// ─────────────────────────────────────────────
//  Service categories data
// ─────────────────────────────────────────────
class _Service {
  final IconData icon;
  final String   label;
  final Color    bg;
  final Color    fg;
  const _Service(this.icon, this.label, this.bg, this.fg);
}

const _kServices = [
  _Service(Icons.medication_rounded,      'Medications',   Color(0xFFE8F8F8), Color(0xFF2BAAAA)),
  _Service(Icons.event_available_rounded, 'Appointments',  Color(0xFFEEECFF), Color(0xFF6C63FF)),
  _Service(Icons.monitor_heart_outlined,  'Health Log',    Color(0xFFFFECEF), Color(0xFFE85D7A)),
  _Service(Icons.groups_rounded,          'Care Team',     Color(0xFFFFF4E4), Color(0xFFE09000)),
  _Service(Icons.local_hospital_outlined, 'Emergency',     Color(0xFFFFE9E9), Color(0xFFD93025)),
  _Service(Icons.self_improvement,        'Wellness',      Color(0xFFE9F5EC), Color(0xFF2E7D45)),
];

// ─────────────────────────────────────────────
//  Upcoming tasks
// ─────────────────────────────────────────────
class _Task {
  final String   title, time, status, subtitle;
  final IconData icon;
  final Color    color;
  const _Task(this.icon, this.title, this.subtitle,
      this.time, this.status, this.color);
}

const _kTasks = [
  _Task(Icons.medication_rounded, 'Morning Medication',
      'Amlodipine 5mg + Vitamin D', '8:00 AM', 'Done',     Color(0xFF2BAAAA)),
  _Task(Icons.medical_services_rounded, "Doctor's Appointment",
      'Dr. Perera – Cardiology',    '2:30 PM', 'Upcoming', Color(0xFF6C63FF)),
  _Task(Icons.directions_walk_rounded, 'Evening Walk',
      '30 min – Neighbourhood park','5:00 PM', 'Pending',  Color(0xFFE09000)),
  _Task(Icons.medication_rounded, 'Night Medication',
      'Metformin 500mg',            '9:00 PM', 'Pending',  Color(0xFFE09000)),
];

// ─────────────────────────────────────────────
//  HomePage widget
// ─────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int    _navIndex = 0;
  late   AnimationController _ctrl;
  late   Animation<double>   _fade;
  late   Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor:            Colors.transparent,
      statusBarIconBrightness:   Brightness.light,
    ));
    _ctrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700))..forward();
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _logout() =>
      Navigator.pushReplacementNamed(context, AppRoutes.login);

  // ── build ────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: CustomScrollView(
            slivers: [
              _buildSliverHeader(),
              SliverToBoxAdapter(child: _buildServicesSection()),
              SliverToBoxAdapter(child: _buildStatsRow()),
              SliverToBoxAdapter(child: _buildTasksSection()),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: WaterDropNavBar(
        currentIndex: _navIndex,
        onTap: (i) => setState(() => _navIndex = i),
      ),
    );
  }


  // ── Sliver hero header (image-style green header) ────────
  Widget _buildSliverHeader() {
    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          color: _kHeaderGreen,
          borderRadius: BorderRadius.only(
            bottomLeft:  Radius.circular(32),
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
                // ── Top row: notification + avatar ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Notification bell
                    GestureDetector(
                      onTap: () {},
                      child: Container(
                        width:  40,
                        height: 40,
                        decoration: BoxDecoration(
                          color:        Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.notifications_outlined,
                            color: Colors.white, size: 20),
                      ),
                    ),
                    // Avatar + logout
                    GestureDetector(
                      onTap: _logout,
                      child: Container(
                        width:  40,
                        height: 40,
                        decoration: BoxDecoration(
                          color:        Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ── Greeting ──
                const Text(
                  'Hello, Caregiver!',
                  style: TextStyle(
                    color:      Colors.white70,
                    fontSize:   14,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.2,
                  ),
                ),

                const SizedBox(height: 6),

                // ── Bold city name ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Colombo, Sri Lanka',
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width:  28,
                      height: 28,
                      decoration: BoxDecoration(
                        color:        Colors.white.withValues(alpha: 0.2),
                        shape:        BoxShape.circle,
                      ),
                      child: const Icon(Icons.location_on_rounded,
                          color: Colors.white, size: 16),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // ── Embedded search bar ──
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color:        Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color:      Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset:     const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      Icon(Icons.search_rounded,
                          color: _kSubtext, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'What service are you looking for?',
                            hintStyle: TextStyle(
                                color: _kSubtext, fontSize: 13),
                            border:         InputBorder.none,
                            isDense:        true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: const TextStyle(
                              color: _kText, fontSize: 13),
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

  // ── Services ─────────────────────────────────
  Widget _buildServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Our Services', 'See all'),
        const SizedBox(height: 14),
        SizedBox(
          height: 96,
          child: ListView.separated(
            padding:     const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount:   _kServices.length,
            separatorBuilder: (_, s) => const SizedBox(width: 16),
            itemBuilder: (_, i) => _ServiceChip(svc: _kServices[i]),
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }



  // ── Stats row ────────────────────────────────
  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Row(
        children: const [
          Expanded(child: _MiniStat('72', 'bpm', 'Heart Rate',
              Icons.favorite_rounded, Color(0xFFFF6584), Color(0xFFFFECEF))),
          SizedBox(width: 12),
          Expanded(child: _MiniStat('98%', '', 'SpO₂',
              Icons.water_drop_rounded, Color(0xFF2BAAAA), Color(0xFFE8F8F8))),
          SizedBox(width: 12),
          Expanded(child: _MiniStat('4,210', '', 'Steps',
              Icons.directions_walk_rounded, Color(0xFF6C63FF), Color(0xFFEEECFF))),
        ],
      ),
    );
  }

  // ── Tasks section ────────────────────────────
  Widget _buildTasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader("Today's Tasks", 'View all'),
        const SizedBox(height: 14),
        ListView.separated(
          shrinkWrap:  true,
          padding:     const EdgeInsets.symmetric(horizontal: 20),
          physics:     const NeverScrollableScrollPhysics(),
          itemCount:   _kTasks.length,
          separatorBuilder: (_, s) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _TaskTile(task: _kTasks[i]),
        ),
      ],
    );
  }



  // ── Helpers ──────────────────────────────────
  Widget _sectionHeader(String title, String action) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                  color:      _kText,
                  fontSize:   17,
                  fontWeight: FontWeight.w700,
                )),
            Text(action,
                style: const TextStyle(
                  color:      _kAccent,
                  fontSize:   13,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      );

}

// ─────────────────────────────────────────────
//  Service chip (horizontal scroll)
// ─────────────────────────────────────────────
class _ServiceChip extends StatefulWidget {
  final _Service svc;
  const _ServiceChip({required this.svc});
  @override
  State<_ServiceChip> createState() => _ServiceChipState();
}

class _ServiceChipState extends State<_ServiceChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 100),
        lowerBound: 0.93, upperBound: 1.0, value: 1.0);
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.svc;
    return GestureDetector(
      onTapDown:   (_) => _c.reverse(),
      onTapUp:     (_) => _c.forward(),
      onTapCancel: ()  => _c.forward(),
      onTap:       ()  {},
      child: ScaleTransition(
        scale: _c,
        child: SizedBox(
          width: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width:  56,
                height: 56,
                decoration: BoxDecoration(
                  color:        s.bg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color:      s.fg.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset:     const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(s.icon, color: s.fg, size: 26),
              ),
              const SizedBox(height: 7),
              Text(
                s.label,
                textAlign: TextAlign.center,
                maxLines:  1,
                overflow:  TextOverflow.ellipsis,
                style: const TextStyle(
                  color:      _kText,
                  fontSize:   10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Mini stat card
// ─────────────────────────────────────────────
class _MiniStat extends StatelessWidget {
  final String   value, unit, label;
  final IconData icon;
  final Color    fg, bg;
  const _MiniStat(this.value, this.unit, this.label,
      this.icon, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color:      _kPrimary.withValues(alpha: 0.06),
            blurRadius: 10,
            offset:     const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width:  32,
            height: 32,
            decoration: BoxDecoration(color: bg,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: fg, size: 17),
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(
                  color: _kText, fontSize: 18, fontWeight: FontWeight.w800),
              children: [
                if (unit.isNotEmpty)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(
                        color: _kSubtext,
                        fontSize: 11,
                        fontWeight: FontWeight.w400),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: _kSubtext, fontSize: 10)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Task tile
// ─────────────────────────────────────────────
class _TaskTile extends StatelessWidget {
  final _Task task;
  const _TaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final done = task.status == 'Done';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color:      _kPrimary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset:     const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon box
          Container(
            width:  46,
            height: 46,
            decoration: BoxDecoration(
              color:        task.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(task.icon, color: task.color, size: 22),
          ),
          const SizedBox(width: 14),
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title,
                    style: TextStyle(
                      color:      done ? _kSubtext : _kText,
                      fontSize:   14,
                      fontWeight: FontWeight.w700,
                      decoration: done
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: _kSubtext,
                    )),
                const SizedBox(height: 3),
                Text(task.subtitle,
                    style: const TextStyle(
                        color: _kSubtext, fontSize: 11)),
              ],
            ),
          ),
          // Time + badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(task.time,
                  style: const TextStyle(
                      color:      _kSubtext,
                      fontSize:   11,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:        task.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(task.status,
                    style: TextStyle(
                      color:      task.color,
                      fontSize:   10,
                      fontWeight: FontWeight.w700,
                    )),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
