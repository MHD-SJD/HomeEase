import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import '../pages/day_calendar_schedule_page.dart';

class BookingMonthCalendarDialog extends StatefulWidget {
  final DateTime? initialDate;
  final Function(DateTime selectedDate)? onDateSelected;

  const BookingMonthCalendarDialog({
    super.key,
    this.initialDate,
    this.onDateSelected,
  });

  static Future<void> show(
    BuildContext context, {
    DateTime? initialDate,
    Function(DateTime selectedDate)? onDateSelected,
  }) async {
    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => BookingMonthCalendarDialog(
        initialDate: initialDate,
        onDateSelected: onDateSelected,
      ),
    );
  }

  @override
  State<BookingMonthCalendarDialog> createState() =>
      _BookingMonthCalendarDialogState();
}

class _BookingMonthCalendarDialogState
    extends State<BookingMonthCalendarDialog> {
  final OrderService _orderService = OrderService();
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = widget.initialDate ?? now;
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<CustomerOrder> _getJobsForDate(DateTime date) {
    final now = DateTime.now();
    final isToday = _isSameDay(date, now);

    return _orderService.orders.where((o) {
      if (o.status == OrderStatus.declined) return false;
      if (isToday && o.time.toLowerCase().contains('today')) return true;
      return o.isScheduledOn(date);
    }).toList();
  }

  String _getMonthName(int month) {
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
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final year = _displayedMonth.year;
    final month = _displayedMonth.month;
    final totalDaysInMonth = DateTime(year, month + 1, 0).day;
    final firstDayWeekday = DateTime(year, month, 1).weekday; // 1 = Mon, 7 = Sun
    final leadingEmptyCount = (firstDayWeekday - 1) % 7;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Month Header with Prev / Next Navigation
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '${_getMonthName(month)} $year',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 24),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _displayedMonth = DateTime(year, month - 1, 1);
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 24),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _displayedMonth = DateTime(year, month + 1, 1);
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Weekday Headers: Mo, Tu, We, Th, Fr, Sa, Su (Matches Image 2)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                _WeekdayLabel('Mo'),
                _WeekdayLabel('Tu'),
                _WeekdayLabel('We'),
                _WeekdayLabel('Th'),
                _WeekdayLabel('Fr'),
                _WeekdayLabel('Sa'),
                _WeekdayLabel('Su'),
              ],
            ),
            const SizedBox(height: 10),

            // Calendar Grid of Days
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 8,
                crossAxisSpacing: 6,
                childAspectRatio: 1.0,
              ),
              itemCount: leadingEmptyCount + totalDaysInMonth,
              itemBuilder: (context, index) {
                if (index < leadingEmptyCount) {
                  return const SizedBox.shrink();
                }

                final dayNumber = index - leadingEmptyCount + 1;
                final date = DateTime(year, month, dayNumber);
                final jobs = _getJobsForDate(date);
                final hasJobs = jobs.isNotEmpty;
                final isSelected = _isSameDay(date, _selectedDate);

                return _DayTile(
                  dayNumber: dayNumber,
                  hasJobs: hasJobs,
                  jobCount: jobs.length,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      _selectedDate = date;
                    });

                    // Close Dialog and open Day Schedule Calendar View
                    Navigator.pop(context);

                    if (widget.onDateSelected != null) {
                      widget.onDateSelected!(date);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DayCalendarSchedulePage(initialDate: date),
                        ),
                      );
                    }
                  },
                );
              },
            ),

            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 14),

            // Bottom Legend matching Image 2: Free | Busy | Selected
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Free Tile
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Free',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 20),

                // Busy Tile (Has Bookings / Jobs)
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFA5D6A7)),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Busy',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1B5E20),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 20),

                // Selected Tile
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B4332),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Selected',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1B4332),
                    fontWeight: FontWeight.bold,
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

class _WeekdayLabel extends StatelessWidget {
  final String text;
  const _WeekdayLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  final int dayNumber;
  final bool hasJobs;
  final int jobCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayTile({
    required this.dayNumber,
    required this.hasJobs,
    required this.jobCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Styling matching Image 2
    Color bgColor;
    Color textColor;
    Border? border;

    if (isSelected) {
      bgColor = const Color(0xFF1B4332); // Dark green selected
      textColor = Colors.white;
      border = null;
    } else if (hasJobs) {
      bgColor = const Color(0xFFE8F5E9); // Light mint green (Busy with bookings)
      textColor = const Color(0xFF1B5E20); // Darker green font
      border = Border.all(color: const Color(0xFFA5D6A7), width: 1.2);
    } else {
      bgColor = const Color(0xFFF8FAFC); // Free day
      textColor = Colors.grey.shade600;
      border = Border.all(color: Colors.grey.shade200, width: 1.0);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: border,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF1B4332).withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$dayNumber',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: (hasJobs || isSelected)
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (hasJobs && !isSelected && jobCount > 1)
                Positioned(
                  top: 2,
                  right: 3,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Color(0xFF16A34A),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

