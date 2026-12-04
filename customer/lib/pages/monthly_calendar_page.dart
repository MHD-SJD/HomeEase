import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/booking_service.dart';
import '../services/post_service.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────
//  Dynamic Design Tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGreenActive = Color(0xFF2E7D45);
const _kAmber       = Color(0xFFE09000);
const _kTeal        = Color(0xFF2BAAAA);

class MonthlyCalendarPage extends StatefulWidget {
  const MonthlyCalendarPage({super.key});

  @override
  State<MonthlyCalendarPage> createState() => _MonthlyCalendarPageState();
}

class _MonthlyCalendarPageState extends State<MonthlyCalendarPage>
    with SingleTickerProviderStateMixin {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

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

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
    });
  }

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // Check if a date has any bookings in BookingService
  List<Booking> _getBookingsForDate(DateTime date, List<Booking> allBookings) {
    // For live app, check if date matches or default today bookings
    final isToday = _isSameDay(date, DateTime.now());
    if (isToday) {
      return allBookings.where((b) => b.status != 'Cancelled').toList();
    }
    // Check if dateTime string or mock contains date
    return allBookings.where((b) {
      if (b.status == 'Cancelled') return false;
      final dtLower = b.dateTime.toLowerCase();
      if (isToday && dtLower.contains('today')) return true;
      if (dtLower.contains('${date.day}') && dtLower.contains(_monthName(date.month).toLowerCase())) return true;
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([BookingService.instance, PostService.instance, ThemeService.instance]),
      builder: (context, _) {
        final allBookings = BookingService.instance.bookings;
        final selectedDateBookings = _getBookingsForDate(_selectedDate, allBookings);
        final selectedDatePosts = PostService.instance.posts
            .where((p) => _isSameDay(p.date, _selectedDate))
            .toList();
        final hasItems = selectedDateBookings.isNotEmpty || selectedDatePosts.isNotEmpty;

        return Scaffold(
          backgroundColor: _kBg,
          body: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Column(
                children: [
                  // Top Header
                  _buildHeader(),

                  // Scrollable Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Monthly Calendar Card
                          _buildCalendarCard(allBookings),

                          const SizedBox(height: 24),

                          // Selected Date Header
                          _buildSelectedDateHeader(selectedDateBookings),

                          const SizedBox(height: 14),

                          // Care Request Posts for selected date
                          if (selectedDatePosts.isNotEmpty)
                            ...selectedDatePosts.map((p) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _buildPostDetailCard(p),
                                )),

                          // Booking Details Card or Empty State
                          if (selectedDateBookings.isNotEmpty)
                            ...selectedDateBookings.map((b) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _buildBookingDetailCard(b),
                                ))
                          else if (!hasItems)
                            _buildEmptyDayState(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Top Header ─────────────────────────────────────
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
                    'Booking Schedule',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Monthly Calendar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Select a marked date to view scheduled care bookings',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Monthly Calendar Grid Card ─────────────────────
  Widget _buildCalendarCard(List<Booking> allBookings) {
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday; // 1 = Mon, 7 = Sun

    return Container(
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
        children: [
          // Month Selector Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                style: TextStyle(
                  color: _kText,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: _previousMonth,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.chevron_left_rounded, color: _kText, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _nextMonth,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.chevron_right_rounded, color: _kText, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Weekdays Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _weekdays.map((w) {
              return SizedBox(
                width: 38,
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _kSubtext,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),
          Divider(height: 1, color: _kBorder),
          const SizedBox(height: 10),

          // Month Days Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: (firstWeekday - 1) + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (ctx, index) {
              if (index < (firstWeekday - 1)) {
                return const SizedBox.shrink();
              }

              final dayNum = index - (firstWeekday - 1) + 1;
              final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final isSelected = _isSameDay(date, _selectedDate);
              final isToday = _isSameDay(date, DateTime.now());
              final dateBookings = _getBookingsForDate(date, allBookings);
              final datePosts = PostService.instance.posts.where((p) => _isSameDay(p.date, date)).toList();
              final hasBookings = dateBookings.isNotEmpty || datePosts.isNotEmpty;

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _kHeaderGreen
                        : (isToday ? _kHeaderGreen.withValues(alpha: 0.12) : Colors.transparent),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? _kHeaderGreen
                          : (hasBookings ? _kAmber : Colors.transparent),
                      width: isSelected || hasBookings ? 1.5 : 0,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : (isToday ? _kHeaderGreen : _kText),
                          fontSize: 13,
                          fontWeight: isSelected || isToday || hasBookings
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      // Marked Date Booking Dot Indicator
                      if (hasBookings)
                        Positioned(
                          bottom: 5,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white : _kAmber,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Selected Date Section Header ───────────────────
  Widget _buildSelectedDateHeader(List<Booking> bookings) {
    final formattedDate = '${_monthName(_selectedDate.month)} ${_selectedDate.day}, ${_selectedDate.year}';
    final isToday = _isSameDay(_selectedDate, DateTime.now());

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.event_note_rounded, color: _kHeaderGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              isToday ? 'Today\'s Bookings ($formattedDate)' : formattedDate,
              style: TextStyle(
                color: _kText,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bookings.isNotEmpty
                ? _kHeaderGreen.withValues(alpha: 0.12)
                : _kSubtext.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${bookings.length} Booked',
            style: TextStyle(
              color: bookings.isNotEmpty ? _kHeaderGreen : _kSubtext,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ── Booking Detail Card ────────────────────────────
  Widget _buildBookingDetailCard(Booking booking) {
    Color statusBg;
    Color statusFg;
    IconData statusIcon;

    if (booking.status == 'Requested') {
      statusBg = const Color(0xFFFFF4E4);
      statusFg = _kAmber;
      statusIcon = Icons.pending_actions_rounded;
    } else if (booking.status == 'Confirmed') {
      statusBg = const Color(0xFFE9F5EC);
      statusFg = _kGreenActive;
      statusIcon = Icons.event_available_rounded;
    } else {
      statusBg = const Color(0xFFE8F8F8);
      statusFg = _kTeal;
      statusIcon = Icons.autorenew_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.serviceTitle,
                      style: TextStyle(
                        color: _kText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.person_rounded, size: 14, color: _kHeaderGreen),
                        const SizedBox(width: 4),
                        Text(
                          booking.caregiverName,
                          style: const TextStyle(
                            color: _kHeaderGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusFg, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      booking.status,
                      style: TextStyle(
                        color: statusFg,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: _kBorder),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 14, color: _kSubtext),
                  const SizedBox(width: 5),
                  Text(
                    booking.dateTime,
                    style: TextStyle(
                      color: _kText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
                  const SizedBox(width: 4),
                  Text(
                    booking.location.split(',').first,
                    style: TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Care Post Detail Card ──────────────────────────
  Widget _buildPostDetailCard(CarePost post) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: post.categoryColor.withValues(alpha: 0.3), width: 1.2),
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                  color: const Color(0xFFE9F5EC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Care Post',
                  style: TextStyle(
                    color: Color(0xFF2E7D45),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post.title,
            style: TextStyle(
              color: _kText,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
              const SizedBox(width: 4),
              Text(
                post.location,
                style: TextStyle(
                  color: _kSubtext,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.access_time_rounded, size: 14, color: _kSubtext),
              const SizedBox(width: 4),
              Text(
                post.time,
                style: TextStyle(
                  color: _kSubtext,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Empty Day State ────────────────────────────
  Widget _buildEmptyDayState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_today_rounded, size: 36, color: _kSubtext.withValues(alpha: 0.6)),
          const SizedBox(height: 8),
          Text(
            'No Bookings Scheduled',
            style: TextStyle(
              color: _kText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a date with a marked orange dot on the calendar to view its booking details.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _kSubtext,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
