import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import '../components/booking_month_calendar_dialog.dart';
import 'job_details_page.dart';
import 'day_calendar_schedule_page.dart';

enum OrderListViewType {
  todayJobs,
  upcomingBookings,
  completedJobs,
}

class OrderListDetailPage extends StatefulWidget {
  final OrderListViewType viewType;

  const OrderListDetailPage({
    super.key,
    required this.viewType,
  });

  @override
  State<OrderListDetailPage> createState() => _OrderListDetailPageState();
}

class _OrderListDetailPageState extends State<OrderListDetailPage> {
  final OrderService _orderService = OrderService();
  String _searchQuery = '';
  String _selectedTimePeriod = 'All'; // 'All', 'Morning', 'Afternoon', 'Evening', 'Night'
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _orderService.addListener(_onServiceChange);
  }

  @override
  void dispose() {
    _orderService.removeListener(_onServiceChange);
    _searchController.dispose();
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  String get _pageTitle {
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        return "Today's Schedule & Jobs";
      case OrderListViewType.upcomingBookings:
        return 'Upcoming Bookings';
      case OrderListViewType.completedJobs:
        return 'Total Completed Jobs';
    }
  }

  String get _pageSubtitle {
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        return 'Accepted jobs and client visits scheduled for today';
      case OrderListViewType.upcomingBookings:
        return 'Confirmed forward bookings and scheduled customer appointments';
      case OrderListViewType.completedJobs:
        return 'Detailed archive of all successfully finished service orders';
    }
  }

  IconData get _pageIcon {
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        return Icons.today_rounded;
      case OrderListViewType.upcomingBookings:
        return Icons.calendar_month_rounded;
      case OrderListViewType.completedJobs:
        return Icons.task_alt_rounded;
    }
  }

  Color get _headerColor {
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        return AppColors.primaryGreen;
      case OrderListViewType.upcomingBookings:
        return const Color(0xFF0284C7); // Sky blue
      case OrderListViewType.completedJobs:
        return const Color(0xFF16A34A); // Emerald green
    }
  }

  List<CustomerOrder> get _todayBaseOrders {
    return _orderService.orders.where((o) {
      final isToday = o.time.toLowerCase().contains('today');
      return isToday &&
          (o.status == OrderStatus.accepted ||
              o.status == OrderStatus.inProgress);
    }).toList();
  }

  List<CustomerOrder> get _filteredOrders {
    final allOrders = _orderService.orders;

    List<CustomerOrder> baseList;
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        baseList = _todayBaseOrders;
        if (_selectedTimePeriod != 'All') {
          baseList = baseList.where((o) => o.timePeriod == _selectedTimePeriod).toList();
        }
        break;

      case OrderListViewType.upcomingBookings:
        baseList = allOrders.where((o) {
          return o.status == OrderStatus.accepted ||
              o.status == OrderStatus.inProgress;
        }).toList();
        break;

      case OrderListViewType.completedJobs:
        baseList = allOrders.where((o) {
          return o.status == OrderStatus.completed;
        }).toList();
        break;
    }

    if (_searchQuery.trim().isEmpty) return baseList;

    final q = _searchQuery.trim().toLowerCase();
    return baseList.where((o) {
      return o.clientName.toLowerCase().contains(q) ||
          o.serviceType.toLowerCase().contains(q) ||
          o.clientAddress.toLowerCase().contains(q) ||
          o.id.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final orders = _filteredOrders;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: Text(_pageTitle),
        backgroundColor: _headerColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Booking Calendar',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () {
              BookingMonthCalendarDialog.show(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Header Hero Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              color: _headerColor,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    BookingMonthCalendarDialog.show(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(_pageIcon, color: Colors.white, size: 26),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${orders.length} ${orders.length == 1 ? "Job" : "Jobs"} Listed',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _pageSubtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                        ),
                      ),
                      if (widget.viewType == OrderListViewType.todayJobs) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const DayCalendarSchedulePage(),
                                  ),
                                ).then((_) => setState(() {}));
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.calendar_view_day_rounded, size: 14, color: AppColors.primaryGreen),
                                    SizedBox(width: 5),
                                    Text(
                                      'Day Timeline →',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.deepEvergreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                BookingMonthCalendarDialog.show(context);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.calendar_month_rounded, size: 14, color: Colors.white),
                                    SizedBox(width: 5),
                                    Text(
                                      'Month View',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (widget.viewType == OrderListViewType.upcomingBookings) ...[
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            BookingMonthCalendarDialog.show(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.calendar_month_rounded, size: 14, color: Color(0xFF0284C7)),
                                SizedBox(width: 5),
                                Text(
                                  'Monthly Booking Calendar →',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0369A1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search by client, service, location...',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primaryGreen, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),

          // Time Period Filter Chips (specifically for Today's Schedule)
          if (widget.viewType == OrderListViewType.todayJobs)
            _buildTimePeriodFilterChips(),

          // Orders List
          Expanded(
            child: orders.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _buildOrderCard(order);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(CustomerOrder order) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JobDetailsPage(order: order),
          ),
        ).then((_) => setState(() {}));
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Order ID + Status Badge + Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '#${order.id}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(order.status),
                    if (order.isImmediate) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bolt_rounded, size: 10, color: Colors.white),
                            Text(
                              'Immediate',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  order.amount,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Service Type
            Text(
              order.serviceType,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 8),

            // Customer Name & Phone
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.lightMint,
                  child: Text(
                    order.clientName.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepEvergreen,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  order.clientName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '• ${order.clientPhone}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Time Period & Slot Highlight Card
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _getPeriodBgColor(order.timePeriod),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _getPeriodBorderColor(order.timePeriod),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _getPeriodColor(order.timePeriod),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getPeriodIcon(order.timePeriod),
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${order.timePeriod} Slot',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _getPeriodColor(order.timePeriod),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: _getPeriodColor(order.timePeriod).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                order.timeOnly,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _getPeriodColor(order.timePeriod),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.timePeriodRange,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Address & Time
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 15, color: AppColors.primaryGreen),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    order.clientAddress,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  order.time,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const Divider(height: 18),

            // Bottom CTA
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tap for Navigation & Execution',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                const Row(
                  children: [
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primaryGreen),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        text = const Color(0xFFB45309);
        label = 'Pending';
        break;
      case OrderStatus.awaitingCustomer:
        bg = const Color(0xFFEBF3FF);
        text = const Color(0xFF1E56A0);
        label = 'Awaiting Customer';
        break;
      case OrderStatus.accepted:
        bg = AppColors.lightMint;
        text = AppColors.primaryGreen;
        label = 'Accepted';
        break;
      case OrderStatus.inProgress:
        bg = const Color(0xFFEFF6FF);
        text = const Color(0xFF1D4ED8);
        label = 'In-Progress';
        break;
      case OrderStatus.completed:
        bg = const Color(0xFFDCFCE7);
        text = const Color(0xFF15803D);
        label = 'Completed';
        break;
      case OrderStatus.declined:
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFB91C1C);
        label = 'Declined';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: text),
      ),
    );
  }

  Widget _buildTimePeriodFilterChips() {
    final morningCount = _todayBaseOrders.where((o) => o.timePeriod == 'Morning').length;
    final afternoonCount = _todayBaseOrders.where((o) => o.timePeriod == 'Afternoon').length;
    final eveningCount = _todayBaseOrders.where((o) => o.timePeriod == 'Evening').length;
    final allCount = _todayBaseOrders.length;

    final filters = [
      {'key': 'All', 'label': 'All Today', 'count': allCount, 'icon': Icons.all_inclusive_rounded},
      {'key': 'Morning', 'label': 'Morning', 'count': morningCount, 'icon': Icons.wb_sunny_rounded},
      {'key': 'Afternoon', 'label': 'Afternoon', 'count': afternoonCount, 'icon': Icons.light_mode_rounded},
      {'key': 'Evening', 'label': 'Evening', 'count': eveningCount, 'icon': Icons.wb_twilight_rounded},
    ];

    return Container(
      height: 38,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = filters[i];
          final isSelected = _selectedTimePeriod == item['key'];
          final count = item['count'] as int;

          return InkWell(
            onTap: () {
              setState(() {
                _selectedTimePeriod = item['key'] as String;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.deepEvergreen : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.deepEvergreen : Colors.grey.shade300,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.deepEvergreen.withValues(alpha: 0.25),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        )
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item['icon'] as IconData,
                    size: 14,
                    color: isSelected ? Colors.white : AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${item['label']} ($count)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade800,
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

  Color _getPeriodColor(String period) {
    switch (period) {
      case 'Morning':
        return const Color(0xFFD97706); // Amber 600
      case 'Afternoon':
        return const Color(0xFFEA580C); // Orange 600
      case 'Evening':
        return const Color(0xFF0F766E); // Teal 700
      case 'Night':
        return const Color(0xFF6D28D9); // Purple 700
      default:
        return AppColors.primaryGreen;
    }
  }

  Color _getPeriodBgColor(String period) {
    switch (period) {
      case 'Morning':
        return const Color(0xFFFFFBEB); // Amber 50
      case 'Afternoon':
        return const Color(0xFFFFF7ED); // Orange 50
      case 'Evening':
        return const Color(0xFFF0FDFA); // Teal 50
      case 'Night':
        return const Color(0xFFF5F3FF); // Purple 50
      default:
        return const Color(0xFFF0FDF4);
    }
  }

  Color _getPeriodBorderColor(String period) {
    switch (period) {
      case 'Morning':
        return const Color(0xFFFDE68A); // Amber 200
      case 'Afternoon':
        return const Color(0xFFFED7AA); // Orange 200
      case 'Evening':
        return const Color(0xFF99F6E4); // Teal 200
      case 'Night':
        return const Color(0xFFDDD6FE); // Purple 200
      default:
        return const Color(0xFFBBF7D0);
    }
  }

  IconData _getPeriodIcon(String period) {
    switch (period) {
      case 'Morning':
        return Icons.wb_sunny_rounded;
      case 'Afternoon':
        return Icons.light_mode_rounded;
      case 'Evening':
        return Icons.wb_twilight_rounded;
      case 'Night':
        return Icons.nightlight_round;
      default:
        return Icons.schedule_rounded;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.lightMint,
                shape: BoxShape.circle,
              ),
              child: Icon(_pageIcon, size: 42, color: AppColors.deepEvergreen),
            ),
            const SizedBox(height: 16),
            Text(
              'No ${widget.viewType == OrderListViewType.completedJobs ? "completed jobs" : "bookings"} found',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No results matching "$_searchQuery". Try clearing your search.'
                  : 'New customer bookings will appear here automatically when confirmed.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

