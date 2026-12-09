import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../theme/app_colors.dart';
import 'job_details_page.dart';
import 'warranty_generator_page.dart';

enum DateRangePreset { allTime, today, thisWeek, thisMonth, custom }

enum JobStatusFilter { all, completed, declined }

enum JobSortOption {
  newest,
  oldest,
  highestAmount,
  lowestAmount,
  highestRating,
}

class MyJobsPage extends StatefulWidget {
  final List<CustomerOrder>? orders;
  final bool showAppBar;
  final ValueChanged<CustomerOrder>? onOrderUpdated;

  const MyJobsPage({
    super.key,
    this.orders,
    this.showAppBar = false,
    this.onOrderUpdated,
  });

  @override
  State<MyJobsPage> createState() => _MyJobsPageState();
}

class _MyJobsPageState extends State<MyJobsPage> {
  late List<CustomerOrder> _allOrders;
  JobStatusFilter _statusFilter = JobStatusFilter.all;
  DateRangePreset _datePreset = DateRangePreset.allTime;
  DateTimeRange? _customDateRange;
  String _searchQuery = '';
  JobSortOption _sortOption = JobSortOption.newest;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  @override
  void didUpdateWidget(covariant MyJobsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.orders != null) {
      _loadOrders();
    }
  }

  void _loadOrders() {
    final source = widget.orders ?? CustomerOrder.getInitialOrders();
    _allOrders = List<CustomerOrder>.from(source);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Base list of completed or declined/rejected jobs
  List<CustomerOrder> get _completedAndDeclinedOrders {
    return _allOrders.where((order) {
      return order.status == OrderStatus.completed ||
          order.status == OrderStatus.declined;
    }).toList();
  }

  // Filtered and sorted jobs list
  List<CustomerOrder> get _filteredOrders {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(
      Duration(days: todayStart.weekday - 1),
    );
    final monthStart = DateTime(now.year, now.month, 1);

    return _completedAndDeclinedOrders.where((order) {
      // 1. Status Filter
      if (_statusFilter == JobStatusFilter.completed &&
          order.status != OrderStatus.completed) {
        return false;
      }
      if (_statusFilter == JobStatusFilter.declined &&
          order.status != OrderStatus.declined) {
        return false;
      }

      // 2. Date Range Filter (based on completedAt or createdAt)
      final jobDate = order.completedAt ?? order.createdAt;

      switch (_datePreset) {
        case DateRangePreset.allTime:
          break;
        case DateRangePreset.today:
          if (jobDate.isBefore(todayStart)) return false;
          break;
        case DateRangePreset.thisWeek:
          if (jobDate.isBefore(weekStart)) return false;
          break;
        case DateRangePreset.thisMonth:
          if (jobDate.isBefore(monthStart)) return false;
          break;
        case DateRangePreset.custom:
          if (_customDateRange != null) {
            final start = DateTime(
              _customDateRange!.start.year,
              _customDateRange!.start.month,
              _customDateRange!.start.day,
            );
            final end = DateTime(
              _customDateRange!.end.year,
              _customDateRange!.end.month,
              _customDateRange!.end.day,
              23,
              59,
              59,
            );
            if (jobDate.isBefore(start) || jobDate.isAfter(end)) {
              return false;
            }
          }
          break;
      }

      // 3. Search Query Filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesName = order.clientName.toLowerCase().contains(query);
        final matchesService = order.serviceType.toLowerCase().contains(query);
        final matchesId = order.id.toLowerCase().contains(query);
        final matchesAddress = order.clientAddress.toLowerCase().contains(
          query,
        );
        final matchesReason =
            order.rejectionReason?.toLowerCase().contains(query) ?? false;

        if (!matchesName &&
            !matchesService &&
            !matchesId &&
            !matchesAddress &&
            !matchesReason) {
          return false;
        }
      }

      return true;
    }).toList()..sort((a, b) {
      final dateA = a.completedAt ?? a.createdAt;
      final dateB = b.completedAt ?? b.createdAt;

      switch (_sortOption) {
        case JobSortOption.newest:
          return dateB.compareTo(dateA);
        case JobSortOption.oldest:
          return dateA.compareTo(dateB);
        case JobSortOption.highestAmount:
          return b.numericAmount.compareTo(a.numericAmount);
        case JobSortOption.lowestAmount:
          return a.numericAmount.compareTo(b.numericAmount);
        case JobSortOption.highestRating:
          return (b.rating ?? 0.0).compareTo(a.rating ?? 0.0);
      }
    });
  }

  // Quick statistics
  int get _totalCompletedCount => _completedAndDeclinedOrders
      .where((o) => o.status == OrderStatus.completed)
      .length;

  int get _totalDeclinedCount => _completedAndDeclinedOrders
      .where((o) => o.status == OrderStatus.declined)
      .length;

  double get _totalEarnings => _completedAndDeclinedOrders
      .where((o) => o.status == OrderStatus.completed)
      .fold(0.0, (sum, o) => sum + o.numericAmount);

  double get _totalMissedEarnings => _completedAndDeclinedOrders
      .where((o) => o.status == OrderStatus.declined)
      .fold(0.0, (sum, o) => sum + o.numericAmount);

  int get _completionRate {
    final total = _totalCompletedCount + _totalDeclinedCount;
    if (total == 0) return 0;
    return ((_totalCompletedCount / total) * 100).round();
  }

  Future<void> _selectCustomDateRange() async {
    final now = DateTime.now();
    final firstDate = now.subtract(const Duration(days: 365));
    final lastDate = now.add(const Duration(days: 30));

    final initialDateRange =
        _customDateRange ??
        DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: initialDateRange,
      helpText: 'Select Job Date Range',
      cancelText: 'Cancel',
      confirmText: 'Apply Filter',
      saveText: 'Apply',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryGreen,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.darkForest,
              secondary: AppColors.lightMint,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _datePreset = DateRangePreset.custom;
      });
    }
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    final day = dt.day.toString().padLeft(2, '0');
    final year = dt.year;
    return '$month $day, $year';
  }

  String _formatDateTime(DateTime dt) {
    final date = _formatDate(dt);
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$date • $hour:$minute $ampm';
  }

  void _resetAllFilters() {
    setState(() {
      _statusFilter = JobStatusFilter.all;
      _datePreset = DateRangePreset.allTime;
      _customDateRange = null;
      _searchQuery = '';
      _sortOption = JobSortOption.newest;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredOrders;

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. KPI Summary Cards
          _buildMetricsOverview(),
          const SizedBox(height: 16),

          // 2. Search Bar & Sort Dropdown
          _buildSearchAndSortBar(),
          const SizedBox(height: 12),

          // 3. Status Filter Chips (All, Completed, Declined)
          _buildStatusFilterTabs(),
          const SizedBox(height: 10),

          // 4. Date Range Filter Chips & Selector
          _buildDateRangeFilterSection(),
          const SizedBox(height: 14),

          // 5. Active Filters Summary Bar (if any applied)
          _buildActiveFilterIndicator(),

          // 6. Section Title & Result Count
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jobs Record (${filteredList.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              if (_hasActiveFilters)
                TextButton(
                  onPressed: _resetAllFilters,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: Colors.redAccent,
                  ),
                  child: const Text(
                    'Clear Filters',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // 7. Orders List or Empty State
          if (filteredList.isEmpty)
            _buildEmptyState()
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = filteredList[index];
                return _buildJobCard(order);
              },
            ),

          const SizedBox(height: 40),
        ],
      ),
    );

    if (widget.showAppBar) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Jobs (History)'),
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: content,
      );
    }

    return content;
  }

  bool get _hasActiveFilters {
    return _statusFilter != JobStatusFilter.all ||
        _datePreset != DateRangePreset.allTime ||
        _searchQuery.isNotEmpty ||
        _sortOption != JobSortOption.newest;
  }

  // --- Widget Builders ---

  Widget _buildMetricsOverview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkForest.withValues(alpha: 0.25),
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
              const Row(
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    color: AppColors.lightMint,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Jobs History & Outcomes',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lightMint.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.softSage.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'Success Rate: $_completionRate%',
                  style: const TextStyle(
                    color: AppColors.lightMint,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 20),
          Row(
            children: [
              // Completed KPI
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.check_circle_rounded,
                  iconColor: const Color(0xFFFFD35B),
                  count: '$_totalCompletedCount Jobs',
                  label: 'Completed',
                  value: 'LKR ${_totalEarnings.toStringAsFixed(2)}',
                  valueLabel: 'Total Earned',
                ),
              ),
              Container(
                height: 48,
                width: 1,
                color: Colors.white24,
                margin: const EdgeInsets.symmetric(horizontal: 10),
              ),
              // Declined KPI
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.cancel_rounded,
                  iconColor: const Color(0xFFF87171),
                  count: '$_totalDeclinedCount Jobs',
                  label: 'Rejected',
                  value: 'LKR ${_totalMissedEarnings.toStringAsFixed(2)}',
                  valueLabel: 'Declined Value',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required String count,
    required String label,
    required String value,
    required String valueLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$valueLabel: $value',
          style: TextStyle(
            color: AppColors.lightMint.withValues(alpha: 0.85),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndSortBar() {
    return Row(
      children: [
        // Search textfield
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by client, service, ID...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search,
                  color: Colors.grey.shade500,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Sort menu button
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: PopupMenuButton<JobSortOption>(
            initialValue: _sortOption,
            tooltip: 'Sort Options',
            icon: const Icon(
              Icons.swap_vert_rounded,
              color: AppColors.deepEvergreen,
            ),
            onSelected: (option) {
              setState(() {
                _sortOption = option;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: JobSortOption.newest,
                child: Text('Newest Date First'),
              ),
              const PopupMenuItem(
                value: JobSortOption.oldest,
                child: Text('Oldest Date First'),
              ),
              const PopupMenuItem(
                value: JobSortOption.highestAmount,
                child: Text('Highest Amount (LKR ↑)'),
              ),
              const PopupMenuItem(
                value: JobSortOption.lowestAmount,
                child: Text('Lowest Amount (LKR ↓)'),
              ),
              const PopupMenuItem(
                value: JobSortOption.highestRating,
                child: Text('Highest Rating (★)'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilterTabs() {
    return Row(
      children: [
        _buildStatusTabItem(
          label: 'All Past',
          count: _completedAndDeclinedOrders.length,
          filter: JobStatusFilter.all,
          activeColor: AppColors.primaryGreen,
        ),
        const SizedBox(width: 8),
        _buildStatusTabItem(
          label: 'Completed',
          count: _totalCompletedCount,
          filter: JobStatusFilter.completed,
          activeColor: AppColors.primaryGreen,
        ),
        const SizedBox(width: 8),
        _buildStatusTabItem(
          label: 'Rejected',
          count: _totalDeclinedCount,
          filter: JobStatusFilter.declined,
          activeColor: Colors.red.shade700,
        ),
      ],
    );
  }

  Widget _buildStatusTabItem({
    required String label,
    required int count,
    required JobStatusFilter filter,
    required Color activeColor,
  }) {
    final isSelected = _statusFilter == filter;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _statusFilter = filter;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? activeColor : Colors.grey.shade300,
              width: 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '($count)',
                style: TextStyle(
                  color: isSelected
                      ? AppColors.lightMint
                      : Colors.grey.shade500,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateRangeFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.date_range_rounded,
              size: 16,
              color: AppColors.richForest,
            ),
            const SizedBox(width: 6),
            const Text(
              'Date Filter:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.richForest,
              ),
            ),
            const Spacer(),
            if (_datePreset == DateRangePreset.custom &&
                _customDateRange != null)
              Text(
                '${_formatDate(_customDateRange!.start)} - ${_formatDate(_customDateRange!.end)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryGreen,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildDatePresetChip('All Time', DateRangePreset.allTime),
              const SizedBox(width: 6),
              _buildDatePresetChip('Today', DateRangePreset.today),
              const SizedBox(width: 6),
              _buildDatePresetChip('This Week', DateRangePreset.thisWeek),
              const SizedBox(width: 6),
              _buildDatePresetChip('This Month', DateRangePreset.thisMonth),
              const SizedBox(width: 6),
              _buildCustomDateChip(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDatePresetChip(String label, DateRangePreset preset) {
    final isSelected = _datePreset == preset;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _datePreset = preset;
          if (preset != DateRangePreset.custom) {
            _customDateRange = null;
          }
        });
      },
      selectedColor: AppColors.lightMint,
      checkmarkColor: AppColors.primaryGreen,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? AppColors.deepEvergreen : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppColors.primaryGreen : Colors.grey.shade300,
        ),
      ),
    );
  }

  Widget _buildCustomDateChip() {
    final isSelected = _datePreset == DateRangePreset.custom;

    return ActionChip(
      avatar: Icon(
        Icons.calendar_month_outlined,
        size: 15,
        color: isSelected ? AppColors.primaryGreen : Colors.grey.shade600,
      ),
      label: Text(
        isSelected && _customDateRange != null
            ? '${_formatDate(_customDateRange!.start)}...'
            : 'Custom Range...',
      ),
      onPressed: _selectCustomDateRange,
      backgroundColor: isSelected ? AppColors.lightMint : Colors.white,
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? AppColors.deepEvergreen : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppColors.primaryGreen : Colors.grey.shade300,
        ),
      ),
    );
  }

  Widget _buildActiveFilterIndicator() {
    if (!_hasActiveFilters) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightMint.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.softSage.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.filter_list_rounded,
            size: 16,
            color: AppColors.primaryGreen,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _buildFilterDescription(),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.darkForest,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: _resetAllFilters,
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: AppColors.darkForest,
            ),
          ),
        ],
      ),
    );
  }

  String _buildFilterDescription() {
    final parts = <String>[];
    if (_statusFilter == JobStatusFilter.completed) {
      parts.add('Status: Completed');
    } else if (_statusFilter == JobStatusFilter.declined) {
      parts.add('Status: Rejected');
    }

    if (_datePreset == DateRangePreset.today) {
      parts.add('Date: Today');
    } else if (_datePreset == DateRangePreset.thisWeek) {
      parts.add('Date: This Week');
    } else if (_datePreset == DateRangePreset.thisMonth) {
      parts.add('Date: This Month');
    } else if (_datePreset == DateRangePreset.custom &&
        _customDateRange != null) {
      parts.add(
        'Date: ${_formatDate(_customDateRange!.start)} to ${_formatDate(_customDateRange!.end)}',
      );
    }

    if (_searchQuery.isNotEmpty) {
      parts.add('Query: "$_searchQuery"');
    }

    return parts.join(' • ');
  }

  Widget _buildJobCard(CustomerOrder order) {
    final isCompleted = order.status == OrderStatus.completed;
    final actionDate = order.completedAt ?? order.createdAt;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? AppColors.softSage.withValues(alpha: 0.5)
              : Colors.red.shade200,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showJobSummarySheet(order),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: ID, Status Badge, and Amount
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.id,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildJobStatusBadge(order.status),
                    const Spacer(),
                    Text(
                      order.amount,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? AppColors.primaryGreen
                            : Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Service Name & Timestamp
                Text(
                  order.serviceType,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      size: 13,
                      color: isCompleted
                          ? AppColors.primaryGreen
                          : Colors.red.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isCompleted
                          ? 'Completed on ${_formatDateTime(actionDate)}'
                          : 'Rejected on ${_formatDateTime(actionDate)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),

                // Client Details
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: isCompleted
                          ? AppColors.lightMint
                          : Colors.red.shade50,
                      child: Text(
                        order.clientName.substring(0, 1),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isCompleted
                              ? AppColors.deepEvergreen
                              : Colors.red.shade800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.clientName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            order.clientAddress,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Rating or Call Icon
                    if (isCompleted && order.rating != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              order.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // Rejection Reason Alert if Declined
                if (!isCompleted && order.rejectionReason != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Reason: ${order.rejectionReason}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red.shade900,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Action summary link
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'View Summary & Receipt',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? AppColors.primaryGreen
                            : Colors.red.shade700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: isCompleted
                          ? AppColors.primaryGreen
                          : Colors.red.shade700,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJobStatusBadge(OrderStatus status) {
    final isCompleted = status == OrderStatus.completed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isCompleted ? AppColors.lightMint : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted
              ? AppColors.primaryGreen.withValues(alpha: 0.3)
              : Colors.red.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCompleted ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 12,
            color: isCompleted ? AppColors.primaryGreen : Colors.red.shade800,
          ),
          const SizedBox(width: 4),
          Text(
            isCompleted ? 'Completed' : 'Rejected / Declined',
            style: TextStyle(
              color: isCompleted ? AppColors.primaryGreen : Colors.red.shade800,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 40,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No matching jobs found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.darkForest,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No completed or rejected jobs match the chosen date range or filter criteria.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _resetAllFilters,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Reset All Filters',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // --- Detailed Job Summary BottomSheet ---
  void _showJobSummarySheet(CustomerOrder order) {
    final isCompleted = order.status == OrderStatus.completed;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 14,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Modal pull handle
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Top Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCompleted
                              ? 'Job Receipt & Summary'
                              : 'Declined Job Record',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Order ID: ${order.id}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    _buildJobStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 16),

                // Customer info box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: isCompleted
                                ? AppColors.lightMint
                                : Colors.red.shade50,
                            child: Text(
                              order.clientName.substring(0, 1),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCompleted
                                    ? AppColors.primaryGreen
                                    : Colors.red.shade800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.clientName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  order.clientPhone,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              order.clientAddress,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Service & Work Description
                const Text(
                  'Service Performed / Requested',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.serviceType,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),

                // If completed: show Completion Notes and Review
                if (isCompleted) ...[
                  if (order.completionNotes != null) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Provider Work Notes',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.softSage.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        order.completionNotes!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.darkForest,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],

                  if (order.rating != null || order.review != null) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Customer Feedback & Rating',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (order.rating != null)
                            Row(
                              children: [
                                Row(
                                  children: List.generate(5, (starIdx) {
                                    return Icon(
                                      starIdx < (order.rating ?? 0).floor()
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      size: 16,
                                      color: Colors.amber,
                                    );
                                  }),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${order.rating} / 5.0',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          if (order.review != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '"${order.review}"',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                fontSize: 12,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],

                // If declined: show Rejection reason
                if (!isCompleted && order.rejectionReason != null) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Declination Reason',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      order.rejectionReason!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Financial Breakdown / Amount
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isCompleted
                                ? 'Agreed Service Fee'
                                : 'Estimated Value',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            order.amount,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Platform Commission',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                          const Text(
                            'LKR 0.00 (0% Promo)',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                              color: Color(0xFF1C2541),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isCompleted
                                ? 'Net Payout Received'
                                : 'Declined Total',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            order.amount,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: isCompleted
                                  ? AppColors.primaryGreen
                                  : Colors.red.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Action / Close Button
                Row(
                  children: [
                    if (isCompleted) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreen,
                            side: const BorderSide(
                              color: AppColors.primaryGreen,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.verified_rounded, size: 16),
                          label: const Text('Warranty'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    WarrantyGeneratorPage(order: order),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.deepEvergreen,
                            side: BorderSide(color: Colors.grey.shade400),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.history_rounded, size: 16),
                          label: const Text('Lifecycle'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => JobDetailsPage(order: order),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
