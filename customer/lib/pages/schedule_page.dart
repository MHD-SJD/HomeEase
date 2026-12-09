import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/booking_service.dart';
import '../services/post_service.dart';
import '../services/theme_service.dart';
import '../components/quotations_modal.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kPrimary     => ThemeService.instance.text;
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kHeaderGreen = Color(0xFF1C2541);
const _kGreenActive = Color(0xFF3A506B);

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

// No static demo schedule data — all sessions come from live BookingService only
const List<ScheduleItem> _kScheduleList = [];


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

    BookingService.instance.fetchBookings();
    PostService.instance.fetchPosts();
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

  /// Get all days in focused month that have data (static + live bookings + care posts)
  Set<int> _markedDays(Set<DateTime> liveBookedDates, List<CarePost> posts) {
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
    // Care post dates only for matching month/year
    for (var p in posts) {
      if (p.date.month == _focusedMonth.month && p.date.year == _focusedMonth.year) {
        set.add(p.date.day);
      }
    }
    return set;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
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
                  child: AnimatedBuilder(
                    animation: Listenable.merge([BookingService.instance, PostService.instance]),
                    builder: (context, _) {
                      final liveBookedDates = BookingService.instance.bookedDates;
                      final posts = PostService.instance.posts;
                      final markedDays = _markedDays(liveBookedDates, posts);

                      // Sessions for selected date
                      final staticSessions = _getStaticSessionsForDate(_selectedDate);
                      final liveBookings = BookingService.instance.getBookingsForDate(_selectedDate);
                      final postsForDate = posts.where((p) => _isSameDay(p.date, _selectedDate)).toList();
                      final totalCount = staticSessions.length + liveBookings.length + postsForDate.length;

                      return RefreshIndicator(
                        color: _kHeaderGreen,
                        onRefresh: () async {
                          await Future.wait([
                            BookingService.instance.fetchBookings(),
                            PostService.instance.fetchPosts(),
                          ]);
                        },
                        child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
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

                          // ── Care Request Posts (from PostService) ──
                          if (postsForDate.isNotEmpty)
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (ctx, i) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _PostCardTile(post: postsForDate[i]),
                                  ),
                                  childCount: postsForDate.length,
                                ),
                              ),
                            ),

                          // ── Live Booking Cards (from BookingService) ──
                          if (liveBookings.isNotEmpty)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(20, 0, 20, postsForDate.isEmpty ? 12 : 0),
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
                              padding: EdgeInsets.fromLTRB(20, 0, 20, (liveBookings.isEmpty && postsForDate.isEmpty) ? 120 : 12),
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
                      ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: widget.showBottomNav
            ? WaterDropNavBar(currentIndex: _navIndex, onTap: _onNavTap)
            : null,
      ),
    );
  }

  // ── Header Widget ──────────────────────────────────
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
                    'My Schedule',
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
                style: TextStyle(color: _kText, fontSize: 16, fontWeight: FontWeight.w800),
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
                style: TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            )).toList(),
          ),

          const SizedBox(height: 8),
          Divider(height: 1, color: _kBorder),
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

              // Get all bookings & care posts for this date
              final dayBookings = BookingService.instance.getBookingsForDate(date);
              final dayPosts = PostService.instance.posts.where((p) => _isSameDay(p.date, date)).toList();
              final hasAccepted = dayBookings.any(
                (b) =>
                    b.status == 'Confirmed' ||
                    b.status == 'Provider Quoted' ||
                    b.status == 'In Progress' ||
                    b.status == 'Completed',
              );
              final hasPending = dayBookings.any((b) => b.status == 'Requested');
              final hasRejected = dayBookings.any(
                (b) => b.status == 'Rejected' || b.status == 'Cancelled',
              );
              final hasPosts = dayPosts.isNotEmpty;
              final hasLiveBooking = dayBookings.isNotEmpty;
              final isMarked = markedDays.contains(dayNum) || hasLiveBooking || hasPosts;

              // Outer border color: Green (Accepted), Orange (Pending), Red (Rejected)
              Color borderColor;
              if (hasAccepted) {
                borderColor = _kGreenActive;
              } else if (hasPending || hasPosts) {
                borderColor = const Color(0xFFF57C00);
              } else if (hasRejected) {
                borderColor = Colors.redAccent;
              } else {
                borderColor = Colors.transparent;
              }

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isMarked && borderColor != Colors.transparent
                            ? borderColor
                            : _kHeaderGreen)
                        : (isToday ? _kHeaderGreen.withValues(alpha: 0.12) : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isMarked && borderColor != Colors.transparent
                          ? borderColor
                          : (isSelected ? _kHeaderGreen : Colors.transparent),
                      width: isMarked ? 2.0 : (isSelected ? 1.5 : 0),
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
                      // Status dots
                      if (isMarked)
                        Positioned(
                          bottom: 3,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasAccepted)
                                _dot(isSelected ? Colors.white : _kGreenActive),
                              if (hasAccepted && (hasPending || hasPosts)) const SizedBox(width: 2),
                              if (hasPending || hasPosts)
                                _dot(isSelected ? Colors.white : const Color(0xFFF57C00)),
                              if ((hasAccepted || hasPending || hasPosts) && hasRejected) const SizedBox(width: 2),
                              if (hasRejected)
                                _dot(isSelected ? Colors.white : Colors.redAccent),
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
              const SizedBox(width: 4),
              Text('Accepted', style: TextStyle(color: _kSubtext, fontSize: 10)),
              const SizedBox(width: 12),
              _dot(const Color(0xFFF57C00)),
              const SizedBox(width: 4),
              Text('Pending', style: TextStyle(color: _kSubtext, fontSize: 10)),
              const SizedBox(width: 12),
              _dot(Colors.redAccent),
              const SizedBox(width: 4),
              Text('Rejected', style: TextStyle(color: _kSubtext, fontSize: 10)),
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
            Text(label, style: TextStyle(color: _kText, fontSize: 15, fontWeight: FontWeight.w800)),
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
      border: Border.all(color: _kBorder),
    ),
    child: Column(
      children: [
        Icon(Icons.event_available_rounded, size: 38, color: _kSubtext.withValues(alpha: 0.6)),
        const SizedBox(height: 10),
        Text(
          'No Sessions on ${_monthName(_selectedDate.month)} ${_selectedDate.day}',
          style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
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
      case 'Provider Quoted':
        statusBg = const Color(0xFFEAF4FA);
        statusFg = _kGreenActive;
        statusIcon = Icons.request_quote_rounded;
        break;
      case 'Confirmed':
      case 'Completed':
        statusBg = const Color(0xFFEAF4FA);
        statusFg = _kGreenActive;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'Rejected':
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
        statusFg = const Color(0xFFF57C00);
        statusIcon = Icons.pending_actions_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (booking.status == 'Confirmed' ||
                  booking.status == 'Provider Quoted' ||
                  booking.status == 'Completed')
              ? _kGreenActive.withValues(alpha: 0.35)
              : (booking.status == 'Rejected' || booking.status == 'Cancelled')
                  ? Colors.redAccent.withValues(alpha: 0.35)
                  : const Color(0xFFF57C00).withValues(alpha: 0.35),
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
                  style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700),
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
                    Icon(Icons.access_time_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(booking.dateTime, style: TextStyle(color: _kSubtext, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 3),
                // Location
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        booking.location,
                        style: TextStyle(color: _kSubtext, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (booking.notes != null && booking.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notes_rounded, size: 13, color: _kSubtext),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          booking.notes!
                              .replaceFirst(RegExp(r'^\[Quick Booking\]\s*', caseSensitive: false), '')
                              .trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _kSubtext, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
                if (booking.amount != null && booking.amount! > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: booking.status == 'Provider Quoted'
                          ? const Color(0xFFEAF4FA)
                          : const Color(0xFFF3F8F5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: booking.status == 'Provider Quoted'
                            ? _kGreenActive.withValues(alpha: 0.4)
                            : _kBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.payments_outlined, size: 15, color: _kGreenActive),
                            const SizedBox(width: 6),
                            Text(
                              booking.status == 'Provider Quoted'
                                  ? 'Quoted Amount: LKR ${booking.amount!.toStringAsFixed(2)}'
                                  : 'Agreed Amount: LKR ${booking.amount!.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: _kHeaderGreen,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (booking.status == 'Provider Quoted') ...[
                          const SizedBox(height: 3),
                          Text(
                            'Approve to confirm this session or Reject to decline.',
                            style: TextStyle(color: _kSubtext, fontSize: 10.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (booking.status == 'Provider Quoted') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await BookingService.instance.cancelBooking(
                              booking.id,
                              reason: 'Customer rejected quoted amount',
                            );
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Booking rejected.'
                                      : 'Could not reject booking. Please retry.',
                                ),
                                backgroundColor: ok ? Colors.redAccent : Colors.orange,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 15),
                          label: const Text('Reject', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await BookingService.instance.confirmBooking(booking.id);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Booking approved & confirmed!'
                                      : 'Could not approve booking. Please retry.',
                                ),
                                backgroundColor: ok ? _kGreenActive : Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kGreenActive,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 15),
                          label: const Text('Approve', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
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
                        decoration: BoxDecoration(color: const Color(0xFFEAF4FA), borderRadius: BorderRadius.circular(8)),
                        child: const Text('Completed', style: TextStyle(color: _kGreenActive, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(item.title, style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(item.time, style: TextStyle(color: _kSubtext, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 13, color: _kSubtext),
                    const SizedBox(width: 4),
                    Text(item.person, style: TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w500)),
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
//  Care Post Card Component
// ─────────────────────────────────────────────
class _PostCardTile extends StatelessWidget {
  final CarePost post;
  const _PostCardTile({required this.post});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showQuotationsModal(context, post),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: post.categoryColor.withValues(alpha: 0.3), width: 1.2),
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
                color: post.categoryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(post.icon, color: post.categoryColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: post.categoryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          post.whoNeed,
                          style: TextStyle(
                            color: post.categoryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        post.status == 'accepted' ? 'Confirmed' : 'Care Request',
                        style: TextStyle(
                          color: _kSubtext,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post.title,
                    style: TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${post.location} • ${post.time}',
                    style: TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                post.status == 'accepted' ? 'Booked' : 'Quotes',
                style: const TextStyle(
                  color: Color(0xFF3A506B),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
