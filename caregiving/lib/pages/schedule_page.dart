import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/booking_service.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kPrimary     = Color(0xFF1A3C5E);
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kAmber       = Color(0xFFE09000);
const _kGreenActive = Color(0xFF2E7D45);

// ─────────────────────────────────────────────
//  Static Schedule Data Model
// ─────────────────────────────────────────────
class ScheduleItem {
  final String title;
  final String time;
  final String person;
  final String type;
  final Color color;
  final IconData icon;
  final bool isCompleted;
  final int day;

  const ScheduleItem({
    required this.title,
    required this.time,
    required this.person,
    required this.type,
    required this.color,
    required this.icon,
    this.isCompleted = false,
    this.day = 3,
  });
}

const List<ScheduleItem> _kScheduleList = [
  ScheduleItem(
    title: 'Morning Medication & Vitals Check',
    time: '08:00 AM - 08:30 AM',
    person: 'Sanduni Fernando (Nurse)',
    type: 'Medication',
    color: Color(0xFF2BAAAA),
    icon: Icons.medication_rounded,
    isCompleted: true,
    day: 3,
  ),
  ScheduleItem(
    title: 'Physiotherapy & Mobility Exercise',
    time: '11:00 AM - 12:00 PM',
    person: 'Kamal Perera (Therapist)',
    type: 'Therapy',
    color: Color(0xFF6C63FF),
    icon: Icons.self_improvement_rounded,
    isCompleted: false,
    day: 3,
  ),
  ScheduleItem(
    title: 'Cardiology Follow-Up Consultation',
    time: '02:30 PM - 03:30 PM',
    person: 'Dr. Anoma Jayasinghe',
    type: 'Doctor Visit',
    color: Color(0xFFE09000),
    icon: Icons.medical_services_rounded,
    isCompleted: false,
    day: 3,
  ),
  ScheduleItem(
    title: 'Evening Health Check & Walk',
    time: '05:30 PM - 06:15 PM',
    person: 'Dilani Silva (Companion)',
    type: 'Wellness',
    color: Color(0xFFE85D7A),
    icon: Icons.directions_walk_rounded,
    isCompleted: false,
    day: 3,
  ),
  ScheduleItem(
    title: 'Full House Sanitization & Cleaning',
    time: '10:00 AM - 12:00 PM',
    person: 'Sanduni Fernando',
    type: 'Deep Clean',
    color: Color(0xFF2D6A4F),
    icon: Icons.cleaning_services_rounded,
    isCompleted: false,
    day: 8,
  ),
  ScheduleItem(
    title: 'Post-Surgery Rehab & Wellness Check',
    time: '03:00 PM - 04:30 PM',
    person: 'Nadeesha Wickramasinghe',
    type: 'Therapy',
    color: Color(0xFF8E24AA),
    icon: Icons.health_and_safety_rounded,
    isCompleted: false,
    day: 15,
  ),
  ScheduleItem(
    title: 'Monthly General Health Checkup',
    time: '09:30 AM - 11:00 AM',
    person: 'Dr. Anoma Jayasinghe',
    type: 'Doctor Visit',
    color: Color(0xFFE09000),
    icon: Icons.local_hospital_rounded,
    isCompleted: false,
    day: 22,
  ),
];

// ─────────────────────────────────────────────
//  SchedulePage
// ─────────────────────────────────────────────
class SchedulePage extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onNavigateTab;

  const SchedulePage({
    super.key,
    this.showBottomNav = true,
    this.onNavigateTab,
  });

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage>
    with SingleTickerProviderStateMixin {
  int _navIndex = 2;

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  final List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400))..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    } else {
      if (index == _navIndex) { return; }
      if (index == 0) { Navigator.pushReplacementNamed(context, AppRoutes.home); }
      else if (index == 1) { Navigator.pushReplacementNamed(context, AppRoutes.peoples); }
      else if (index == 3) { Navigator.pushReplacementNamed(context, AppRoutes.profile); }
      else { setState(() => _navIndex = index); }
    }
  }

  void _previousMonth() => setState(() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
  });

  void _nextMonth() => setState(() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
  });

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Static schedule sessions for selected date
  List<ScheduleItem> _getStaticSessionsForDate(DateTime date) {
    if (date.month != _focusedMonth.month || date.year != _focusedMonth.year) return [];
    return _kScheduleList.where((item) => item.day == date.day).toList();
  }

  /// Get all days in focused month that have data (static + live bookings)
  Set<int> _markedDays(Set<DateTime> liveBookedDates) {
    final set = <int>{};
    // Static schedule days always visible in any month
    for (var item in _kScheduleList) {
      set.add(item.day);
    }
    // Live booking dates only for matching month/year
    for (var d in liveBookedDates) {
      if (d.month == _focusedMonth.month && d.year == _focusedMonth.year) {
        set.add(d.day);
      }
    }
    return set;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: AnimatedBuilder(
            animation: BookingService.instance,
            builder: (context, _) {
              final liveBookedDates = BookingService.instance.bookedDates;
              final markedDays = _markedDays(liveBookedDates);

              // Sessions for selected date
              final staticSessions = _getStaticSessionsForDate(_selectedDate);
              final liveBookings = BookingService.instance.getBookingsForDate(_selectedDate);
              final totalCount = staticSessions.length + liveBookings.length;

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── Header ──
                  _buildHeader(),

                  // ── Monthly Calendar ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                      child: _buildMonthlyCalendar(markedDays),
                    ),
                  ),

                  // ── Selected Date Header ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: _buildDateHeader(totalCount),
                    ),
                  ),

                  // ── Live Booking Cards (from BookingService) ──
                  if (liveBookings.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _LiveBookingCard(booking: liveBookings[i]),
                          ),
                          childCount: liveBookings.length,
                        ),
                      ),
                    ),

                  // ── Static Schedule Session Cards ──
                  if (staticSessions.isNotEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, liveBookings.isEmpty ? 120 : 12),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ScheduleCard(item: staticSessions[i]),
                          ),
                          childCount: staticSessions.length,
                        ),
                      ),
                    ),

                  // ── Empty State ──
                  if (totalCount == 0)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                        child: _buildEmptyCard(),
                      ),
                    ),

                  if (totalCount > 0)
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? WaterDropNavBar(currentIndex: _navIndex, onTap: _onNavTap)
          : null,
    );
  }

  // ── Header Widget ──────────────────────────────────
  Widget _buildHeader() {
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (widget.onNavigateTab != null) {
                          widget.onNavigateTab!(0);
                        } else if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          Navigator.pushReplacementNamed(context, AppRoutes.home);
                        }
                      },
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                    const Text(
                      'Care Schedule',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (widget.onNavigateTab != null) { widget.onNavigateTab!(3); }
                        else { Navigator.pushNamed(context, AppRoutes.profile); }
                      },
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Monthly Calendar',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Monthly Calendar Grid ──────────────────────────
  Widget _buildMonthlyCalendar(Set<int> markedDays) {
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: _kPrimary.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          // Month selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                style: const TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              Row(
                children: [
                  _monthNavBtn(Icons.chevron_left_rounded, _previousMonth),
                  const SizedBox(width: 8),
                  _monthNavBtn(Icons.chevron_right_rounded, _nextMonth),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Weekday labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _weekdays.map((w) => SizedBox(
              width: 36,
              child: Text(
                w,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            )).toList(),
          ),

          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFE8EEF3)),
          const SizedBox(height: 10),

          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: (firstWeekday - 1) + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (ctx, index) {
              if (index < (firstWeekday - 1)) return const SizedBox.shrink();

              final dayNum = index - (firstWeekday - 1) + 1;
              final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final isSelected = _isSameDay(date, _selectedDate);
              final isToday = _isSameDay(date, DateTime.now());
              final isMarked = markedDays.contains(dayNum);

              // Live booking marker (green dot) vs static session (amber dot)
              final hasLiveBooking = BookingService.instance
                  .getBookingsForDate(date).isNotEmpty;
              final hasStaticSession = _kScheduleList.any((s) =>
                  s.day == dayNum &&
                  date.month == _focusedMonth.month &&
                  date.year == _focusedMonth.year);

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _kHeaderGreen
                        : (isToday ? _kHeaderGreen.withValues(alpha: 0.12) : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? _kHeaderGreen
                          : isMarked
                              ? (hasLiveBooking ? _kGreenActive : _kAmber)
                              : Colors.transparent,
                      width: isSelected || isMarked ? 1.5 : 0,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          color: isSelected ? Colors.white : (isToday ? _kHeaderGreen : _kText),
                          fontSize: 12,
                          fontWeight: isSelected || isToday || isMarked
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      // Dot indicator
                      if (isMarked)
                        Positioned(
                          bottom: 4,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasLiveBooking)
                                _dot(isSelected ? Colors.white : _kGreenActive),
                              if (hasLiveBooking && hasStaticSession) const SizedBox(width: 2),
                              if (hasStaticSession)
                                _dot(isSelected ? Colors.white : _kAmber),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _dot(_kGreenActive),
              const SizedBox(width: 6),
              const Text('Booking', style: TextStyle(color: _kSubtext, fontSize: 11)),
              const SizedBox(width: 16),
              _dot(_kAmber),
              const SizedBox(width: 6),
              const Text('Care Session', style: TextStyle(color: _kSubtext, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthNavBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: _kText, size: 20),
    ),
  );

  Widget _dot(Color color) => Container(
    width: 5, height: 5,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  // ── Date Header ──────────────────────────────────
  Widget _buildDateHeader(int count) {
    final isToday = _isSameDay(_selectedDate, DateTime.now());
    final label = isToday
        ? 'Today – ${_monthName(_selectedDate.month)} ${_selectedDate.day}'
        : '${_monthName(_selectedDate.month)} ${_selectedDate.day}, ${_selectedDate.year}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.event_note_rounded, color: _kHeaderGreen, size: 19),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: _kText, fontSize: 15, fontWeight: FontWeight.w800)),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: count > 0 ? _kHeaderGreen.withValues(alpha: 0.1) : _kSubtext.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count ${count == 1 ? 'Session' : 'Sessions'}',
            style: TextStyle(
              color: count > 0 ? _kHeaderGreen : _kSubtext,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ── Empty Card ────────────────────────────────────
  Widget _buildEmptyCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
    decoration: BoxDecoration(
      color: _kCard,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE8EEF3)),
    ),
    child: Column(
      children: [
        Icon(Icons.event_available_rounded, size: 38, color: _kSubtext.withValues(alpha: 0.6)),
        const SizedBox(height: 10),
        Text(
          'No Sessions on ${_monthName(_selectedDate.month)} ${_selectedDate.day}',
          style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tap a highlighted date on the calendar to view care sessions or bookings.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _kSubtext, fontSize: 12, height: 1.3),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────
//  Live Booking Card (from BookingService)
// ─────────────────────────────────────────────
class _LiveBookingCard extends StatelessWidget {
  final Booking booking;
  const _LiveBookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    // Status badge styling
    Color statusBg, statusFg;
    IconData statusIcon;

    switch (booking.status) {
      case 'Confirmed':
        statusBg = const Color(0xFFE9F5EC);
        statusFg = _kGreenActive;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'Cancelled':
        statusBg = const Color(0xFFFFEBEE);
        statusFg = Colors.redAccent;
        statusIcon = Icons.cancel_outlined;
        break;
      case 'In Progress':
        statusBg = const Color(0xFFE8F8F8);
        statusFg = const Color(0xFF2BAAAA);
        statusIcon = Icons.autorenew_rounded;
        break;
      default: // Requested / Pending
        statusBg = const Color(0xFFFFF4E4);
        statusFg = _kAmber;
        statusIcon = Icons.pending_actions_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: booking.status == 'Confirmed'
              ? _kGreenActive.withValues(alpha: 0.3)
              : booking.status == 'Cancelled'
                  ? Colors.redAccent.withValues(alpha: 0.25)
                  : _kAmber.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(color: _kPrimary.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar gradient circle
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: booking.avatarGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(booking.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category + Status badges
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _kHeaderGreen.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        booking.category,
                        style: const TextStyle(color: _kHeaderGreen, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, color: statusFg, size: 11),
                          const SizedBox(width: 4),
                          Text(booking.status, style: TextStyle(color: statusFg, fontSize: 10, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Service Title
                Text(
                  booking.serviceTitle,
                  style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                // Caregiver Name
                Row(
                  children: [
                    const Icon(Icons.person_rounded, size: 13, color: _kHeaderGreen),
                    const SizedBox(width: 4),
                    Text(
                      booking.caregiverName,
                      style: const TextStyle(color: _kHeaderGreen, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Time
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(booking.dateTime, style: const TextStyle(color: _kSubtext, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 3),
                // Location
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(booking.location, style: const TextStyle(color: _kSubtext, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Static Schedule Card
// ─────────────────────────────────────────────
class _ScheduleCard extends StatelessWidget {
  final ScheduleItem item;
  const _ScheduleCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: _kPrimary.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: item.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(item.type, style: TextStyle(color: item.color, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                    if (item.isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFFE9F5EC), borderRadius: BorderRadius.circular(8)),
                        child: const Text('Completed', style: TextStyle(color: _kGreenActive, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(item.title, style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(item.time, style: const TextStyle(color: _kSubtext, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(item.person, style: const TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
