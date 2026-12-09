import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'peoples_page.dart';
import '../services/api_client.dart';
import '../services/booking_service.dart';
import '../services/theme_service.dart';
import '../services/language_service.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens
// ─────────────────────────────────────────────
Color get _kBg => ThemeService.instance.bg;
Color get _kCard => ThemeService.instance.card;
Color get _kText => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
const _kHeaderGreen = Color(0xFF1C2541);
const _kGreenActive = Color(0xFF3A506B);

class CaregiverDetailPage extends StatefulWidget {
  final CaregiverPerson caregiver;
  final bool isRequested;
  final DateTime? initialDate;
  final String? initialNote;
  final bool isQuickBooking;

  const CaregiverDetailPage({
    super.key,
    required this.caregiver,
    this.isRequested = false,
    this.initialDate,
    this.initialNote,
    this.isQuickBooking = false,
  });

  @override
  State<CaregiverDetailPage> createState() => _CaregiverDetailPageState();
}

class _CaregiverDetailPageState extends State<CaregiverDetailPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  late bool _isBooked;

  bool _isQualificationsExpanded = false;
  bool _isBioExpanded = false;
  bool _isServicesExpanded = false;
  Set<String> _bookedDateStrings = {};
  Map<String, dynamic>? _liveProvider;
  bool _isLoadingDetails = false;

  Future<void> _fetchProviderDetails() async {
    final pid = widget.caregiver.profileId?.trim() ?? '';
    if (pid.isEmpty) return;
    if (mounted) setState(() => _isLoadingDetails = true);
    try {
      final res = await ApiClient.instance.get(
        '/profiles/providers/$pid',
        authenticated: false,
      );
      if (res.isSuccess && res.data is Map && mounted) {
        setState(() {
          _liveProvider = Map<String, dynamic>.from(res.data as Map);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  List<String> _splitDbList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return raw
        .toString()
        .split(RegExp(r'[,;\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  double _liveRating(CaregiverPerson c) {
    final v = _liveProvider?['rating'];
    if (v is num) return v.toDouble();
    if (v != null) return double.tryParse(v.toString()) ?? c.rating;
    return c.rating;
  }

  int _liveReviewCount(CaregiverPerson c) {
    final v = _liveProvider?['review_count'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v != null) return int.tryParse(v.toString()) ?? c.reviewsCount;
    return c.reviewsCount;
  }

  String _liveExperienceLabel(CaregiverPerson c) {
    final v = _liveProvider?['years_of_experience'];
    if (v != null) {
      final yrs = v is num ? v.toInt() : (int.tryParse(v.toString()) ?? 0);
      return yrs > 0 ? '$yrs ${yrs == 1 ? 'yr' : 'yrs'}' : 'New';
    }
    return c.experience;
  }

  String _liveCategory(CaregiverPerson c) {
    final v = (_liveProvider?['category'] ?? '').toString().trim();
    return v.isNotEmpty ? v : c.category;
  }

  String _liveRole(CaregiverPerson c) {
    final v = (_liveProvider?['headline'] ?? '').toString().trim();
    return v.isNotEmpty ? v : c.role;
  }

  String _liveLocation(CaregiverPerson c) {
    final city = (_liveProvider?['city'] ?? '').toString().trim();
    final district = (_liveProvider?['district'] ?? '').toString().trim();
    if (city.isNotEmpty &&
        district.isNotEmpty &&
        city.toLowerCase() != district.toLowerCase()) {
      return '$city, $district';
    }
    if (city.isNotEmpty) return city;
    if (district.isNotEmpty) return district;
    return c.location;
  }

  String _liveVerificationStatus() =>
      (_liveProvider?['verification_status'] ?? '').toString().trim();

  String _formatYmd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool _isDateBookedInDb(DateTime d) =>
      _bookedDateStrings.contains(_formatYmd(d));

  Future<void> _fetchBookedDates([VoidCallback? onUpdated]) async {
    try {
      final res = await ApiClient.instance.get(
        '/bookings/provider/booked-dates',
        queryParams: {
          if (widget.caregiver.profileId != null &&
              widget.caregiver.profileId!.trim().isNotEmpty)
            'provider_id': widget.caregiver.profileId!.trim(),
          'caregiver_name': widget.caregiver.name.trim(),
        },
        authenticated: false,
      );
      if (res.isSuccess && res.data is Map) {
        final raw = res.data['booked_dates'];
        if (raw is List) {
          final loaded = raw.map((e) => e.toString()).toSet();
          if (mounted) {
            setState(() => _bookedDateStrings = loaded);
            onUpdated?.call();
          }
        }
      }
    } catch (_) {}
  }

  /// Caregiver free dates for a given month derived from live PostgreSQL bookings.
  List<int> _getFreeDays(String name, [DateTime? date]) {
    final target = date ?? DateTime.now();
    final daysInMonth = DateTime(target.year, target.month + 1, 0).day;
    return List.generate(daysInMonth, (i) => i + 1).where((day) {
      final d = DateTime(target.year, target.month, day);
      return !_isDateBookedInDb(d);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _isBooked = widget.caregiver.isRequested || widget.isRequested;
    _fetchBookedDates();
    _fetchProviderDetails();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleBookCare() {
    final now = DateTime.now();
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

    DateTime currentMonth = DateTime(now.year, now.month, 1);

    // Start Times Only (Morning, Afternoon, Evening)
    final timeSlotCategories = <String, List<String>>{
      'Morning': ['08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM'],
      'Afternoon': [
        '12:00 PM',
        '01:00 PM',
        '02:00 PM',
        '03:00 PM',
        '04:00 PM',
        '05:00 PM',
      ],
      'Evening': ['06:00 PM', '07:00 PM', '08:00 PM'],
    };
    final allPredefinedSlots = timeSlotCategories.values
        .expand((list) => list)
        .toList();

    DateTime? selectedDate;
    String? selectedTime;
    String activePeriodFilter = 'All';
    final msgController = TextEditingController(text: widget.initialNote ?? '');

    Future<void> pickCustomTime(
      void Function(void Function()) setSheetState,
    ) async {
      HapticFeedback.lightImpact();
      final startTime = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 9, minute: 0),
        helpText: 'SELECT START TIME',
        confirmText: 'SET TIME',
        builder: (ctx, child) => Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: ColorScheme.light(
              primary: _kHeaderGreen,
              onPrimary: Colors.white,
              onSurface: _kText,
            ),
          ),
          child: child!,
        ),
      );
      if (startTime == null || !mounted) return;

      String fmt(TimeOfDay t) {
        final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
        final m = t.minute.toString().padLeft(2, '0');
        final p = t.period == DayPeriod.am ? 'AM' : 'PM';
        return '$h:$m $p';
      }

      setSheetState(() {
        selectedTime = fmt(startTime);
      });
    }

    final isDark = ThemeService.instance.isDarkMode;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.6,
          maxChildSize: 0.96,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: _kBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                // ── Handle + Header ──
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF3A506B)
                        : const Color(0xFFD0D9E2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _kHeaderGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: _kHeaderGreen,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Book Care Session',
                              style: TextStyle(
                                color: _kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${widget.caregiver.name.split(' ').first} • ${monthNames[currentMonth.month - 1]} ${currentMonth.year}',
                              style: TextStyle(color: _kSubtext, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1C2541)
                                : const Color(0xFFE8EEF3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: _kText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Divider(
                  height: 1,
                  color: isDark
                      ? const Color(0xFF3A506B)
                      : const Color(0xFFE2E8F0),
                ),

                // ── Scrollable body ──
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Step 1 label ──
                        _bookingStepLabel(
                          '1',
                          'Select a Free Date',
                          Icons.event_rounded,
                        ),
                        const SizedBox(height: 12),

                        // ── Calendar Container with Month Navigation ──
                        Builder(
                          builder: (_) {
                            final canGoPrev =
                                currentMonth.year > now.year ||
                                (currentMonth.year == now.year &&
                                    currentMonth.month > now.month);
                            final firstWeekday = DateTime(
                              currentMonth.year,
                              currentMonth.month,
                              1,
                            ).weekday;
                            final daysInMonth = DateTime(
                              currentMonth.year,
                              currentMonth.month + 1,
                              0,
                            ).day;

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _kCard,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF3A506B)
                                      : Colors.transparent,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: isDark ? 0.2 : 0.04,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  // Month Navigation Row
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${monthNames[currentMonth.month - 1]} ${currentMonth.year}',
                                        style: TextStyle(
                                          color: _kText,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          // Prev Month Button (disabled if on current month)
                                          GestureDetector(
                                            onTap: canGoPrev
                                                ? () => setSheetState(() {
                                                    currentMonth = DateTime(
                                                      currentMonth.year,
                                                      currentMonth.month - 1,
                                                      1,
                                                    );
                                                  })
                                                : null,
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: canGoPrev
                                                    ? const Color(0xFFE8EEF3)
                                                    : const Color(0xFFF1F5F9),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                Icons.chevron_left_rounded,
                                                size: 20,
                                                color: canGoPrev
                                                    ? _kText
                                                    : const Color(0xFFCBD5E1),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          // Next Month Button (always enabled for future months)
                                          GestureDetector(
                                            onTap: () => setSheetState(() {
                                              currentMonth = DateTime(
                                                currentMonth.year,
                                                currentMonth.month + 1,
                                                1,
                                              );
                                            }),
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE8EEF3),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                Icons.chevron_right_rounded,
                                                size: 20,
                                                color: _kText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),

                                  // Weekday labels
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: weekdays
                                        .map(
                                          (w) => SizedBox(
                                            width: 38,
                                            child: Text(
                                              w,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: _kSubtext,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  const SizedBox(height: 10),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: (firstWeekday - 1) + daysInMonth,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 7,
                                          mainAxisSpacing: 6,
                                          crossAxisSpacing: 4,
                                          childAspectRatio: 1.0,
                                        ),
                                    itemBuilder: (_, index) {
                                      if (index < firstWeekday - 1) {
                                        return const SizedBox.shrink();
                                      }
                                      final day =
                                          index - (firstWeekday - 1) + 1;
                                      final dayDate = DateTime(
                                        currentMonth.year,
                                        currentMonth.month,
                                        day,
                                      );
                                      final isPast = dayDate.isBefore(
                                        DateTime(now.year, now.month, now.day),
                                      );
                                      final isBookedInDb =
                                          _isDateBookedInDb(dayDate);
                                      final isFree =
                                          !isPast && !isBookedInDb;
                                      final isSelected =
                                          selectedDate != null &&
                                          selectedDate!.year == dayDate.year &&
                                          selectedDate!.month ==
                                              dayDate.month &&
                                          selectedDate!.day == dayDate.day;
                                      final isToday =
                                          dayDate.year == now.year &&
                                          dayDate.month == now.month &&
                                          dayDate.day == now.day;

                                      return GestureDetector(
                                        onTap: isFree
                                            ? () => setSheetState(
                                                () => selectedDate = dayDate,
                                              )
                                            : null,
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? _kHeaderGreen
                                                : isBookedInDb
                                                ? (isDark
                                                      ? const Color(0xFF2B1B1E)
                                                      : const Color(0xFFF3ECEE))
                                                : isFree
                                                ? (isDark
                                                      ? const Color(0xFF163E32)
                                                      : const Color(0xFFEAF4FA))
                                                : (isDark
                                                      ? const Color(0xFF0B132B)
                                                      : const Color(
                                                          0xFFF4F7FB,
                                                        )),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? _kHeaderGreen
                                                  : isFree
                                                  ? (isDark
                                                        ? const Color(
                                                            0xFF5BC0DE,
                                                          )
                                                        : _kGreenActive)
                                                  : isBookedInDb
                                                  ? Colors.grey.withValues(
                                                      alpha: 0.35,
                                                    )
                                                  : Colors.transparent,
                                              width: isFree || isSelected
                                                  ? 1.8
                                                  : 1.0,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '$day',
                                              style: TextStyle(
                                                color: isSelected
                                                    ? Colors.white
                                                    : isBookedInDb
                                                    ? Colors.grey.shade500
                                                    : isToday
                                                    ? (isDark
                                                          ? const Color(
                                                              0xFF5BC0DE,
                                                            )
                                                          : _kHeaderGreen)
                                                    : isFree
                                                    ? (isDark
                                                          ? const Color(
                                                              0xFF5BC0DE,
                                                            )
                                                          : _kGreenActive)
                                                    : (isDark
                                                          ? const Color(
                                                              0xFF4A685D,
                                                            )
                                                          : _kSubtext),
                                                fontSize: 12,
                                                fontWeight: isSelected || isFree
                                                    ? FontWeight.w800
                                                    : FontWeight.w400,
                                                decoration: isBookedInDb
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  // Legend
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _legendDot(
                                        isDark
                                            ? const Color(0xFF163E32)
                                            : const Color(0xFFEAF4FA),
                                        isDark
                                            ? const Color(0xFF5BC0DE)
                                            : _kGreenActive,
                                        'Free',
                                      ),
                                      const SizedBox(width: 16),
                                      _legendDot(
                                        isDark
                                            ? const Color(0xFF0B132B)
                                            : const Color(0xFFF4F7FB),
                                        isDark
                                            ? const Color(0xFF4A685D)
                                            : _kSubtext,
                                        'Busy / Past',
                                      ),
                                      const SizedBox(width: 16),
                                      _legendDot(
                                        _kHeaderGreen,
                                        Colors.white,
                                        'Selected',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),

                        // ── Show selected date label ──
                        if (selectedDate != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: _kHeaderGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _kHeaderGreen.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: _kHeaderGreen,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Selected: ${monthNames[selectedDate!.month - 1]} ${selectedDate!.day}, ${selectedDate!.year}',
                                  style: const TextStyle(
                                    color: _kHeaderGreen,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // ── Step 2: Time slot ──
                        _bookingStepLabel(
                          '2',
                          'Choose Start Time',
                          Icons.access_time_rounded,
                        ),
                        const SizedBox(height: 12),

                        // Period filter pills (All, Morning, Afternoon, Evening)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: ['All', 'Morning', 'Afternoon', 'Evening']
                                .map((period) {
                                  final isPeriodSel =
                                      activePeriodFilter == period;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () => setSheetState(
                                        () => activePeriodFilter = period,
                                      ),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isPeriodSel
                                              ? _kHeaderGreen
                                              : (isDark
                                                    ? const Color(0xFF1C2541)
                                                    : Colors.white),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: isPeriodSel
                                                ? _kHeaderGreen
                                                : (isDark
                                                      ? const Color(0xFF3A506B)
                                                      : const Color(
                                                          0xFFD8E3EC,
                                                        )),
                                            width: 1.2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: isDark ? 0.2 : 0.02,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          period,
                                          style: TextStyle(
                                            color: isPeriodSel
                                                ? Colors.white
                                                : _kText,
                                            fontSize: 12,
                                            fontWeight: isPeriodSel
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Time slots grid + Custom time slot picker
                        Builder(
                          builder: (_) {
                            final displayedSlots = activePeriodFilter == 'All'
                                ? allPredefinedSlots
                                : (timeSlotCategories[activePeriodFilter] ??
                                      []);
                            final isCustomSelected =
                                selectedTime != null &&
                                !allPredefinedSlots.contains(selectedTime);

                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ...displayedSlots.map((t) {
                                  final isSel = selectedTime == t;
                                  return GestureDetector(
                                    onTap: () =>
                                        setSheetState(() => selectedTime = t),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? _kHeaderGreen
                                            : (isDark
                                                  ? const Color(0xFF1C2541)
                                                  : Colors.white),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSel
                                              ? _kHeaderGreen
                                              : (isDark
                                                    ? const Color(0xFF3A506B)
                                                    : const Color(0xFFD8E3EC)),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: isDark ? 0.2 : 0.03,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.schedule_rounded,
                                            size: 13,
                                            color: isSel
                                                ? Colors.white
                                                : _kSubtext,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            t,
                                            style: TextStyle(
                                              color: isSel
                                                  ? Colors.white
                                                  : _kText,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),

                                // Custom Time Slot Button
                                GestureDetector(
                                  onTap: () => pickCustomTime(setSheetState),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCustomSelected
                                          ? _kHeaderGreen
                                          : const Color(0xFFF0FDF4),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isCustomSelected
                                            ? _kHeaderGreen
                                            : _kHeaderGreen.withValues(
                                                alpha: 0.4,
                                              ),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.03,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.more_time_rounded,
                                          size: 14,
                                          color: isCustomSelected
                                              ? Colors.white
                                              : _kHeaderGreen,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isCustomSelected
                                              ? 'Start: $selectedTime'
                                              : 'Custom Start Time',
                                          style: TextStyle(
                                            color: isCustomSelected
                                                ? Colors.white
                                                : _kHeaderGreen,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (isCustomSelected) ...[
                                          const SizedBox(width: 6),
                                          const Icon(
                                            Icons.edit_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        // Selected Time Slot confirmation banner
                        if (selectedTime != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: _kHeaderGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _kHeaderGreen.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: _kHeaderGreen,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Selected Slot: $selectedTime',
                                    style: const TextStyle(
                                      color: _kHeaderGreen,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // ── Step 3: Message ──
                        _bookingStepLabel(
                          '3',
                          'Message to Service Provider',
                          Icons.chat_bubble_outline_rounded,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: _kCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF3A506B)
                                  : const Color(0xFFD8E3EC),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.03,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: msgController,
                            minLines: 3,
                            maxLines: 5,
                            style: TextStyle(color: _kText, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Describe your care needs, any special requirements, or questions for the provider...',
                              hintStyle: TextStyle(
                                color: _kSubtext,
                                fontSize: 12,
                                height: 1.4,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.all(14),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Send Request Button ──
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed:
                                (selectedDate == null || selectedTime == null)
                                ? null
                                : () async {
                                    final rawNote = msgController.text.trim();
                                    final bookingNotes = widget.isQuickBooking
                                        ? (rawNote.isNotEmpty
                                              ? '[Quick Booking] $rawNote'
                                              : '[Quick Booking] Instant service request via HomeEase')
                                        : (rawNote.isNotEmpty
                                              ? rawNote
                                              : 'Personal booking request via HomeEase');
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    final chosenDate = selectedDate!;
                                    final chosenTime = selectedTime!;
                                    Navigator.pop(ctx);
                                    final error = await BookingService.instance
                                        .addBooking(
                                          providerProfileId:
                                              widget.caregiver.profileId,
                                          caregiverName: widget.caregiver.name,
                                          serviceTitle: widget.caregiver.role,
                                          category: widget.caregiver.category,
                                          icon: widget.caregiver.avatarIcon,
                                          avatarGradient:
                                              widget.caregiver.avatarGradient,
                                          bookingDate: chosenDate,
                                          selectedTime: chosenTime,
                                          notes: bookingNotes,
                                        );
                                    if (!mounted) return;
                                    if (error != null) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(error),
                                          backgroundColor: Colors.redAccent,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                      return;
                                    }
                                    setState(() {
                                      _isBooked = true;
                                      _bookedDateStrings.add(
                                        _formatYmd(chosenDate),
                                      );
                                    });
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '✅ Request sent to ${widget.caregiver.name} for ${monthNames[chosenDate.month - 1]} ${chosenDate.day} at $chosenTime',
                                        ),
                                        backgroundColor: _kHeaderGreen,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kHeaderGreen,
                              disabledBackgroundColor: const Color(0xFFD0D9E2),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: _kSubtext,
                              elevation:
                                  selectedDate != null && selectedTime != null
                                  ? 2
                                  : 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  selectedDate != null && selectedTime != null
                                      ? Icons.send_rounded
                                      : Icons.touch_app_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  selectedDate != null && selectedTime != null
                                      ? 'Send Request to ${widget.caregiver.name.split(' ').first}'
                                      : 'Select a date & time slot first',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'The service provider will confirm your booking shortly.',
                            style: TextStyle(color: _kSubtext, fontSize: 11),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bookingStepLabel(String step, String label, IconData icon) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: _kHeaderGreen,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              step,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Icon(icon, color: _kHeaderGreen, size: 17),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: _kText,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ── Caregiver Availability Calendar Bottom Sheet ──
  void _showAvailabilityCalendar() {
    final now = DateTime.now();
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    DateTime currentMonth = DateTime(now.year, now.month, 1);

    bool sheetFetched = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          if (!sheetFetched) {
            sheetFetched = true;
            _fetchBookedDates(() {
              if (ctx.mounted) setSheetState(() {});
            });
          }
          final canGoPrev =
              currentMonth.year > now.year ||
              (currentMonth.year == now.year && currentMonth.month > now.month);
          final firstWeekday = DateTime(
            currentMonth.year,
            currentMonth.month,
            1,
          ).weekday; // 1=Mon
          final daysInMonth = DateTime(
            currentMonth.year,
            currentMonth.month + 1,
            0,
          ).day;
          final freeDays = _getFreeDays(widget.caregiver.name, currentMonth);

          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.5,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF4F7FB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Handle bar
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0D9E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.event_available_rounded,
                            color: _kHeaderGreen,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.caregiver.name.split(' ').first}\'s Availability',
                                style: const TextStyle(
                                  color: Color(0xFF1A3C5E),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${monthNames[currentMonth.month - 1]} ${currentMonth.year}',
                                style: const TextStyle(
                                  color: Color(0xFF8FA3B1),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Month navigation in header
                        GestureDetector(
                          onTap: canGoPrev
                              ? () => setSheetState(() {
                                  currentMonth = DateTime(
                                    currentMonth.year,
                                    currentMonth.month - 1,
                                    1,
                                  );
                                })
                              : null,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: canGoPrev
                                  ? const Color(0xFFE8EEF3)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 18,
                              color: canGoPrev
                                  ? const Color(0xFF1A3C5E)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => setSheetState(() {
                            currentMonth = DateTime(
                              currentMonth.year,
                              currentMonth.month + 1,
                              1,
                            );
                          }),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8EEF3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: Color(0xFF1A3C5E),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8EEF3),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF1A3C5E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 16),

                  // Calendar grid
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          // Weekday labels
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: weekdays
                                .map(
                                  (w) => SizedBox(
                                    width: 40,
                                    child: Text(
                                      w,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFF8FA3B1),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 8),

                          // Day grid
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: (firstWeekday - 1) + daysInMonth,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisSpacing: 8,
                                  crossAxisSpacing: 4,
                                  childAspectRatio: 1.0,
                                ),
                            itemBuilder: (ctx, index) {
                              if (index < firstWeekday - 1)
                                return const SizedBox.shrink();
                              final day = index - (firstWeekday - 1) + 1;
                              final dayDate = DateTime(
                                currentMonth.year,
                                currentMonth.month,
                                day,
                              );
                              final isPast = dayDate.isBefore(
                                DateTime(now.year, now.month, now.day),
                              );
                              final isBookedInDb = _isDateBookedInDb(dayDate);
                              final isFree = !isPast && !isBookedInDb;
                              final isToday =
                                  dayDate.year == now.year &&
                                  dayDate.month == now.month &&
                                  dayDate.day == now.day;

                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: isBookedInDb
                                      ? const Color(0xFFF3ECEE)
                                      : isToday && isFree
                                      ? _kHeaderGreen
                                      : isFree
                                      ? const Color(0xFFEAF4FA)
                                      : const Color(0xFFF4F7FB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isBookedInDb
                                        ? Colors.grey.withValues(alpha: 0.35)
                                        : isToday && isFree
                                        ? _kHeaderGreen
                                        : isFree
                                        ? _kGreenActive
                                        : Colors.transparent,
                                    width: isFree ? 1.8 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$day',
                                      style: TextStyle(
                                        color: isBookedInDb
                                            ? Colors.grey.shade500
                                            : isToday && isFree
                                            ? Colors.white
                                            : isFree
                                            ? _kGreenActive
                                            : Colors.grey.shade400,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        decoration: isBookedInDb
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 20),

                          // Legend
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _legendDot(
                                const Color(0xFFEAF4FA),
                                _kGreenActive,
                                'Free',
                              ),
                              const SizedBox(width: 20),
                              _legendDot(
                                const Color(0xFFFFEBEE),
                                Colors.redAccent,
                                'Busy / Past',
                              ),
                              const SizedBox(width: 20),
                              _legendDot(_kHeaderGreen, Colors.white, 'Today'),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Summary chip
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: _kHeaderGreen,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${freeDays.where((d) => !DateTime(currentMonth.year, currentMonth.month, d).isBefore(DateTime(now.year, now.month, now.day))).length} free dates available in ${monthNames[currentMonth.month - 1]}. Tap "Book Care Now" to send a booking request.',
                                    style: const TextStyle(
                                      color: Color(0xFF1A3C5E),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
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

  Widget _legendDot(Color bg, Color fg, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: fg.withValues(alpha: 0.4), width: 1),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8FA3B1),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.caregiver;

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _isBooked);
        }
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: Stack(
          children: [
            FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Top Hero Header
                      _buildTopHeader(c),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Key Metrics Row (Rating, Exp, Clients, Response)
                            _buildMetricsRow(c),
                            const SizedBox(height: 24),

                            // 1. Qualifications & Certifications (Closed by default)
                            _buildCollapsibleSectionCard(
                              title: 'Qualifications & Certifications',
                              icon: Icons.verified_rounded,
                              isExpanded: _isQualificationsExpanded,
                              onToggle: () => setState(
                                () => _isQualificationsExpanded =
                                    !_isQualificationsExpanded,
                              ),
                              content: _buildQualificationsWrap(c),
                            ),

                            // 2. Experience & About Section (Closed by default)
                            _buildCollapsibleSectionCard(
                              title: 'Professional Experience & Bio',
                              icon: Icons.work_history_rounded,
                              isExpanded: _isBioExpanded,
                              onToggle: () => setState(
                                () => _isBioExpanded = !_isBioExpanded,
                              ),
                              content: _buildBioCard(c),
                            ),

                            // 3. Specialization Checklist (Closed by default)
                            _buildCollapsibleSectionCard(
                              title: 'Services & Specializations',
                              icon: Icons.task_alt_rounded,
                              isExpanded: _isServicesExpanded,
                              onToggle: () => setState(
                                () =>
                                    _isServicesExpanded = !_isServicesExpanded,
                              ),
                              content: _buildServicesList(c),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Fixed Bottom Bar with Book Care Button
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                decoration: BoxDecoration(
                  color: _kCard,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isBooked ? null : _handleBookCare,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isBooked
                                  ? _kGreenActive
                                  : _kHeaderGreen,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _kGreenActive,
                              disabledForegroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isBooked
                                      ? Icons.check_circle_rounded
                                      : Icons.calendar_month_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isBooked ? 'Requested' : 'Book Care Now',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // ── Top Header Widget ──────────────────────────────
  Widget _buildTopHeader(CaregiverPerson c) {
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            children: [
              // Navigation Bar (Back + Title + Share)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context, _isBooked),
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
                  Text(
                    'Service Provider Profile'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  // Calendar availability icon button
                  GestureDetector(
                    onTap: _showAvailabilityCalendar,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Caregiver Profile Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: c.avatarGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          c.avatarIcon,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: c.isAvailable ? _kGreenActive : _kSubtext,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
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
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (_liveVerificationStatus().toLowerCase() ==
                                    'verified' ||
                                (_liveProvider == null &&
                                    c.tags.any(
                                      (t) => t.toLowerCase() == 'verified',
                                    ))) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: Color(0xFF5BC0DE),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _liveRole(c),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _liveLocation(c),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (c.isAvailable
                                            ? const Color(0xFF5BC0DE)
                                            : Colors.white)
                                        .withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                c.isAvailable ? 'Available Now' : 'Busy',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Metrics Row ──────────────────────────────────
  Widget _buildMetricsRow(CaregiverPerson c) {
    final rating = _liveRating(c);
    final reviewCount = _liveReviewCount(c);
    final exp = _liveExperienceLabel(c);
    final category = _liveCategory(c);
    final verStatus = _liveVerificationStatus();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
      child: Row(
        children: [
          _buildMetricItem(
            'Rating',
            '${rating.toStringAsFixed(1)} ⭐',
            '$reviewCount ${reviewCount == 1 ? 'review' : 'reviews'}',
            const Color(0xFFD97706),
          ),
          _buildDivider(),
          _buildMetricItem(
            'Experience',
            exp,
            verStatus.isNotEmpty ? verStatus : 'Service Pro',
            const Color(0xFF1C2541),
          ),
          _buildDivider(),
          _buildMetricItem(
            'Category',
            category,
            'Specialist',
            const Color(0xFF6C63FF),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    String value,
    String sub,
    Color accent,
  ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: _kSubtext,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              color: _kText,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 32, color: const Color(0xFFE2E8F0));
  }

  // ── Collapsible Section Card Helper (Closed by default) ──
  Widget _buildCollapsibleSectionCard({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget content,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded
              ? _kHeaderGreen.withValues(alpha: 0.35)
              : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onToggle();
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _kHeaderGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: _kHeaderGreen, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        title,
                        style: TextStyle(
                          color: _kText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isExpanded
                          ? _kHeaderGreen
                          : const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: isExpanded ? Colors.white : _kText,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Padding(padding: const EdgeInsets.all(16), child: content),
          ],
        ],
      ),
    );
  }

  // ── Qualifications Wrap ──────────────────────────
  Widget _buildQualificationsWrap(CaregiverPerson c) {
    if (_isLoadingDetails && _liveProvider == null) {
      return Text(
        'Loading qualifications...',
        style: TextStyle(color: _kSubtext, fontSize: 13),
      );
    }

    final seen = <String>{};
    final qualifications = <String>[];
    void addUnique(String item) {
      final clean = item.trim();
      if (clean.isEmpty) return;
      if (seen.add(clean.toLowerCase())) {
        qualifications.add(clean);
      }
    }

    for (final q in _splitDbList(_liveProvider?['qualifications'])) {
      addUnique(q);
    }
    if (_liveVerificationStatus().toLowerCase() == 'verified') {
      addUnique('KYC Verified');
    }
    final liveTags = _splitDbList(_liveProvider?['tags']);
    for (final t in liveTags) {
      addUnique(t);
    }

    if (qualifications.isEmpty) {
      return Text(
        'No qualifications or certifications added yet.',
        style: TextStyle(color: _kSubtext, fontSize: 13),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: qualifications.map((q) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _kHeaderGreen.withValues(alpha: 0.2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 14,
                color: _kHeaderGreen,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  q,
                  style: TextStyle(
                    color: _kText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Bio Card ─────────────────────────────────────
  Widget _buildBioCard(CaregiverPerson c) {
    if (_isLoadingDetails && _liveProvider == null) {
      return Text(
        'Loading professional bio...',
        style: TextStyle(color: _kSubtext, fontSize: 13),
      );
    }

    final bio = (_liveProvider?['bio'] ?? '').toString().trim();
    final exp = _liveExperienceLabel(c);
    final location = _liveLocation(c);
    final rating = _liveRating(c);
    final reviewCount = _liveReviewCount(c);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bio.isNotEmpty ? bio : 'No professional bio provided yet.',
            style: TextStyle(
              color: bio.isNotEmpty ? _kText : _kSubtext,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.work_outline_rounded,
                    size: 15,
                    color: _kHeaderGreen,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Experience: $exp',
                    style: const TextStyle(
                      color: _kHeaderGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (location.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: _kHeaderGreen,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      location,
                      style: TextStyle(
                        color: _kText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${rating.toStringAsFixed(1)} ($reviewCount ${reviewCount == 1 ? 'review' : 'reviews'})',
                    style: TextStyle(
                      color: _kText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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

  // ── Services Checklist ───────────────────────────
  Widget _buildServicesList(CaregiverPerson c) {
    if (_isLoadingDetails && _liveProvider == null) {
      return Text(
        'Loading services & specializations...',
        style: TextStyle(color: _kSubtext, fontSize: 13),
      );
    }

    final seen = <String>{};
    final services = <String>[];
    void addUnique(String item) {
      final clean = item.trim();
      if (clean.isEmpty) return;
      if (seen.add(clean.toLowerCase())) {
        services.add(clean);
      }
    }

    for (final s in _splitDbList(_liveProvider?['specializations'])) {
      addUnique(s);
    }
    for (final s in _splitDbList(_liveProvider?['kyc_skills'])) {
      addUnique(s);
    }
    addUnique(_liveCategory(c));

    if (services.isEmpty) {
      return Text(
        'No services or specializations listed yet.',
        style: TextStyle(color: _kSubtext, fontSize: 13),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: services.map((s) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F8F8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: _kHeaderGreen,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s,
                    style: TextStyle(
                      color: _kText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
