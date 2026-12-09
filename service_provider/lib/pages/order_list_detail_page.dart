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
  String _selectedTimePeriod = 'All';
  final Set<String> _expandedOrderIds = {};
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
        return "Today's Jobs";
      case OrderListViewType.upcomingBookings:
        return 'My Schedule';
      case OrderListViewType.completedJobs:
        return 'Completed Jobs';
    }
  }

  String get _pageSubtitle {
    switch (widget.viewType) {
      case OrderListViewType.todayJobs:
        return 'Jobs scheduled for today';
      case OrderListViewType.upcomingBookings:
        return 'Upcoming confirmed bookings';
      case OrderListViewType.completedJobs:
        return 'Finished service orders';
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
          baseList = baseList
              .where((o) => o.timePeriod == _selectedTimePeriod)
              .toList();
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
      backgroundColor: const Color(0xFFF6F9F7),
      appBar: AppBar(
        title: Text(
          _pageTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Booking Calendar',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => BookingMonthCalendarDialog.show(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Clean HomeEase Green Summary Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryGreen, AppColors.deepEvergreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_pageIcon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${orders.length} ${orders.length == 1 ? 'Job' : 'Jobs'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _pageSubtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.viewType == OrderListViewType.todayJobs)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DayCalendarSchedulePage(),
                        ),
                      ).then((_) => setState(() {}));
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.deepEvergreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.view_day_rounded, size: 15),
                    label: const Text(
                      'Timeline',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: () => BookingMonthCalendarDialog.show(context),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.deepEvergreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, size: 15),
                    label: const Text(
                      'Calendar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Clean Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE1ECE5)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search client, service, location...',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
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

          // Time Period Filter Chips (only for Today's Jobs)
          if (widget.viewType == OrderListViewType.todayJobs)
            _buildTimePeriodFilterChips(),

          // Orders List with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => _orderService.fetchOrders(),
              child: orders.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        return _buildOrderCard(orders[index]);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(CustomerOrder order) {
    final isExpanded = _expandedOrderIds.contains(order.id);
    final initial = order.clientName.trim().isNotEmpty
        ? order.clientName.trim()[0].toUpperCase()
        : 'C';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? AppColors.primaryGreen.withValues(alpha: 0.35)
              : const Color(0xFFE3EDE7),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepEvergreen.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Status + Immediate Badge + Amount
          Row(
            children: [
              _buildStatusBadge(order.status),
              if (order.isImmediate) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3DD),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 11,
                        color: Color(0xFFD14900),
                      ),
                      SizedBox(width: 2),
                      Text(
                        'IMMEDIATE',
                        style: TextStyle(
                          color: Color(0xFFD14900),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              if (order.amount.trim().isNotEmpty)
                Text(
                  order.amount,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. Customer Avatar + Service Title + Customer Name
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.lightMint,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.serviceType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Clean Date & Time Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F9F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: AppColors.primaryGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.time,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkForest,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Expandable Extra Details (shown only when View More is tapped)
          if (isExpanded) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFDFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE8F0EC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCompactInfoRow(
                    Icons.location_on_outlined,
                    order.clientAddress.trim().isNotEmpty
                        ? order.clientAddress.trim()
                        : 'Address not provided',
                  ),
                  const SizedBox(height: 6),
                  _buildCompactInfoRow(
                    Icons.phone_outlined,
                    order.clientPhone.trim().isNotEmpty
                        ? order.clientPhone.trim()
                        : 'No phone number',
                  ),
                  if (order.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildCompactInfoRow(
                      Icons.notes_rounded,
                      order.description.trim(),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // 5. Simple Bottom Actions: View More + Open Job
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() {
                  if (isExpanded) {
                    _expandedOrderIds.remove(order.id);
                  } else {
                    _expandedOrderIds.add(order.id);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isExpanded ? 'Show Less' : 'View More',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: AppColors.primaryGreen,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JobDetailsPage(order: order),
                    ),
                  ).then((_) => setState(() {}));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                label: Text(
                  order.status == OrderStatus.completed
                      ? 'Summary'
                      : 'Open Job',
                  style: const TextStyle(
                    fontSize: 12,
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

  Widget _buildCompactInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.primaryGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade800,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(OrderStatus status) {
    final (Color bg, Color fg, String label) = switch (status) {
      OrderStatus.pending => (
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
        'Pending',
      ),
      OrderStatus.awaitingCustomer => (
        const Color(0xFFEBF3FF),
        const Color(0xFF1E56A0),
        'Awaiting Customer',
      ),
      OrderStatus.accepted => (
        AppColors.lightMint,
        AppColors.primaryGreen,
        'Accepted',
      ),
      OrderStatus.inProgress => (
        const Color(0xFFEFF6FF),
        const Color(0xFF1D4ED8),
        'In Progress',
      ),
      OrderStatus.completed => (
        const Color(0xFFDCFCE7),
        const Color(0xFF15803D),
        'Completed',
      ),
      OrderStatus.declined => (
        const Color(0xFFFEE2E2),
        const Color(0xFFB91C1C),
        'Declined',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildTimePeriodFilterChips() {
    final morningCount = _todayBaseOrders
        .where((o) => o.timePeriod == 'Morning')
        .length;
    final afternoonCount = _todayBaseOrders
        .where((o) => o.timePeriod == 'Afternoon')
        .length;
    final eveningCount = _todayBaseOrders
        .where((o) => o.timePeriod == 'Evening')
        .length;
    final allCount = _todayBaseOrders.length;

    final filters = [
      {'key': 'All', 'label': 'All', 'count': allCount},
      {'key': 'Morning', 'label': 'Morning', 'count': morningCount},
      {'key': 'Afternoon', 'label': 'Afternoon', 'count': afternoonCount},
      {'key': 'Evening', 'label': 'Evening', 'count': eveningCount},
    ];

    return Container(
      height: 36,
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

          return ChoiceChip(
            showCheckmark: false,
            shape: const StadiumBorder(),
            label: Text('${item['label']} ($count)'),
            selected: isSelected,
            selectedColor: AppColors.primaryGreen,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.darkForest,
            ),
            side: BorderSide(
              color: isSelected
                  ? AppColors.primaryGreen
                  : const Color(0xFFDCE7E0),
            ),
            onSelected: (_) {
              setState(() => _selectedTimePeriod = item['key'] as String);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 40),
        Center(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppColors.lightMint,
              shape: BoxShape.circle,
            ),
            child: Icon(_pageIcon, size: 40, color: AppColors.primaryGreen),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No ${widget.viewType == OrderListViewType.completedJobs ? 'completed jobs' : 'scheduled bookings'} yet',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.darkForest,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _searchQuery.isNotEmpty
              ? 'No results matching "$_searchQuery".'
              : 'Confirmed bookings will appear here automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.grey.shade600,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
