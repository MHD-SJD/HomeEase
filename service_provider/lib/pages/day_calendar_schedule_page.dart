import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import '../components/booking_month_calendar_dialog.dart';
import 'job_details_page.dart';

class DayCalendarSchedulePage extends StatefulWidget {
  final DateTime? initialDate;

  const DayCalendarSchedulePage({
    super.key,
    this.initialDate,
  });

  @override
  State<DayCalendarSchedulePage> createState() => _DayCalendarSchedulePageState();
}

class _DayCalendarSchedulePageState extends State<DayCalendarSchedulePage> {
  final OrderService _orderService = OrderService();
  late DateTime _selectedDate;
  final ScrollController _scrollController = ScrollController();
  static const double _hourHeight = 68.0;
  static const double _timeColumnWidth = 60.0;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _orderService.addListener(_onServiceChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToRelevantHour();
    });
  }

  @override
  void dispose() {
    _orderService.removeListener(_onServiceChange);
    _scrollController.dispose();
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  void _scrollToRelevantHour() {
    if (!_scrollController.hasClients) return;

    final todayJobs = _ordersForDate;
    double targetHour = 8.0; // default 8 AM

    if (todayJobs.isNotEmpty) {
      // Find earliest job on this day
      final earliest = todayJobs.map((o) => o.hourFraction).reduce((a, b) => a < b ? a : b);
      targetHour = (earliest - 1.0).clamp(0.0, 23.0);
    } else {
      final now = DateTime.now();
      if (_isSameDay(_selectedDate, now)) {
        targetHour = (now.hour - 1.0).clamp(0.0, 23.0);
      }
    }

    final targetOffset = targetHour * _hourHeight;
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<CustomerOrder> get _ordersForDate {
    final now = DateTime.now();
    final isToday = _isSameDay(_selectedDate, now);

    return _orderService.orders.where((o) {
      if (o.status == OrderStatus.declined) return false;
      if (isToday && o.time.toLowerCase().contains('today')) return true;
      return o.isScheduledOn(_selectedDate);
    }).toList();
  }

  String _formatHourLabel(int hour) {
    if (hour == 0) return '12 AM';
    if (hour < 12) return '$hour AM';
    if (hour == 12) return '12 PM';
    return '${hour - 12} PM';
  }

  String _getDayName(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[date.weekday - 1];
  }

  String _getMonthName(DateTime date) {
    const months = [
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
      'December'
    ];
    return months[date.month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _isSameDay(_selectedDate, DateTime.now());
    final dayJobs = _ordersForDate;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Schedule Calendar'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Month Overview',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () {
              BookingMonthCalendarDialog.show(
                context,
                initialDate: _selectedDate,
                onDateSelected: (newDate) {
                  setState(() {
                    _selectedDate = newDate;
                  });
                  _scrollToRelevantHour();
                },
              );
            },
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.today_rounded, size: 18),
            label: const Text('Today', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              setState(() {
                _selectedDate = DateTime.now();
              });
              _scrollToRelevantHour();
            },
          ),
          IconButton(
            tooltip: 'Close Calendar',
            icon: const Icon(Icons.view_agenda_outlined),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Date Header (Matches the user's uploaded Calendar UI)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300, width: 1.0),
              ),
            ),
            child: Row(
              children: [
                // Day Navigation Buttons
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 24),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                    });
                    _scrollToRelevantHour();
                  },
                ),
                const SizedBox(width: 14),

                // Blue Date Number and Day of Week (Tap to pick month date)
                InkWell(
                  onTap: () {
                    BookingMonthCalendarDialog.show(
                      context,
                      initialDate: _selectedDate,
                      onDateSelected: (newDate) {
                        setState(() {
                          _selectedDate = newDate;
                        });
                        _scrollToRelevantHour();
                      },
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_selectedDate.day}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0284C7), // Blue color from screenshot
                            height: 1.1,
                          ),
                        ),
                        Text(
                          '${_getDayName(_selectedDate)}, ${_getMonthName(_selectedDate)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                if (isToday)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: const Text(
                      'TODAY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                  ),

                const Spacer(),

                // Next Day Button
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 24),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      _selectedDate = _selectedDate.add(const Duration(days: 1));
                    });
                    _scrollToRelevantHour();
                  },
                ),

                const SizedBox(width: 8),

                // Jobs Count Indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: dayJobs.isNotEmpty
                        ? AppColors.lightMint
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: dayJobs.isNotEmpty
                          ? AppColors.primaryGreen.withValues(alpha: 0.3)
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        dayJobs.isNotEmpty ? Icons.event_available_rounded : Icons.event_busy_rounded,
                        size: 14,
                        color: dayJobs.isNotEmpty ? AppColors.deepEvergreen : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${dayJobs.length} ${dayJobs.length == 1 ? "Job Slot" : "Job Slots"}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: dayJobs.isNotEmpty ? AppColors.deepEvergreen : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 24-Hour Timeline Grid with Filled Time Slots
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: SizedBox(
                height: 24 * _hourHeight,
                child: Stack(
                  children: [
                    // Base Grid: Time labels on the left + hourly and half-hourly horizontal grid lines
                    Column(
                      children: List.generate(24, (hour) {
                        return SizedBox(
                          height: _hourHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Time Label Column (Left: 12 AM, 1 AM, ..., 11 PM)
                              Container(
                                width: _timeColumnWidth,
                                padding: const EdgeInsets.only(top: 2, right: 8),
                                alignment: Alignment.topRight,
                                decoration: BoxDecoration(
                                  border: Border(
                                    right: BorderSide(
                                      color: Colors.grey.shade300,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  _formatHourLabel(hour),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),

                              // Grid Lines Area (Right: Solid hour line + dashed half-hour line)
                              Expanded(
                                child: Column(
                                  children: [
                                    // Solid hour divider at the top
                                    Container(
                                      height: 1.0,
                                      color: Colors.grey.shade300,
                                    ),
                                    // First half-hour slot
                                    const Spacer(),
                                    // Dashed half-hour line (:30)
                                    CustomPaint(
                                      size: const Size(double.infinity, 1.0),
                                      painter: _DashedLinePainter(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    // Second half-hour slot
                                    const Spacer(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),

                    // Current Time Indicator (Red line & circle if viewing today)
                    if (isToday) _buildCurrentTimeIndicator(),

                    // Filled Time Slot Job Cards Overlay
                    ...dayJobs.map((order) => _buildFilledTimeSlotCard(order)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTimeIndicator() {
    final now = DateTime.now();
    final hourFrac = now.hour + (now.minute / 60.0);
    final topOffset = hourFrac * _hourHeight;

    return Positioned(
      top: topOffset,
      left: _timeColumnWidth - 4,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444), // Red dot
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              height: 2.0,
              color: const Color(0xFFEF4444), // Red line
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilledTimeSlotCard(CustomerOrder order) {
    final hourFrac = order.hourFraction;
    final topOffset = hourFrac * _hourHeight;
    const durationHours = 1.0; // 1 hour duration per service visit
    final cardHeight = (durationHours * _hourHeight) - 4.0;

    Color cardBg;
    Color borderColor;
    Color accentColor;

    switch (order.status) {
      case OrderStatus.accepted:
        cardBg = const Color(0xFFF0FDF4); // Soft mint/green
        borderColor = const Color(0xFF86EFAC);
        accentColor = AppColors.primaryGreen;
        break;
      case OrderStatus.inProgress:
        cardBg = const Color(0xFFEFF6FF); // Soft blue
        borderColor = const Color(0xFF93C5FD);
        accentColor = const Color(0xFF2563EB);
        break;
      case OrderStatus.completed:
        cardBg = const Color(0xFFF8FAFC);
        borderColor = const Color(0xFFCBD5E1);
        accentColor = const Color(0xFF475569);
        break;
      default:
        cardBg = const Color(0xFFFFFBEB);
        borderColor = const Color(0xFFFDE68A);
        accentColor = const Color(0xFFD97706);
    }

    return Positioned(
      top: topOffset + 2,
      left: _timeColumnWidth + 6,
      right: 12,
      height: cardHeight,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JobDetailsPage(order: order),
              ),
            ).then((_) => setState(() {}));
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Left accent bar
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(7),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Card details
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Row: Service Title + Status Chip + Price
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                order.serviceType,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkForest,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                order.status.label,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              order.amount,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),

                        // Client + Address + Time Slot
                        Row(
                          children: [
                            Icon(Icons.person_outline, size: 12, color: Colors.grey.shade700),
                            const SizedBox(width: 3),
                            Text(
                              order.clientName,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.access_time_rounded, size: 11, color: accentColor),
                            const SizedBox(width: 3),
                            Text(
                              order.timeSlotRange,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '• ${order.clientAddress}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: accentColor.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double startX = 0.0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset(startX + dashWidth, 0),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

